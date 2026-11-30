<#
.SYNOPSIS
    Kompiluje MacBookPro11,5 Milestone 2 UEFI binarky (mbp115_m2_hybrid.efi + mbp115_ebs_xray.efi)
    cez nativne LLVM (clang + lld-link) a ACPI tabulky (SSDT_HYBRID_MBP115.aml + SSDT_IGPU_MBP115.aml)
    cez iasl.exe, nasledne ich overene nasadi na USB kluc REFIND_USB spolu s refind_m2.conf.
#>
[CmdletBinding()]
param(
    [string]$UsbDrive = '',
    [switch]$NoDeploy,
    [switch]$NoPause
)

$ErrorActionPreference = 'Stop'

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host 'Pozadujem opravnenia Spravcu (UAC)...' -ForegroundColor Yellow
    $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"")
    if ($UsbDrive) { $argList += @('-UsbDrive', $UsbDrive) }
    if ($NoDeploy) { $argList += '-NoDeploy' }
    if ($NoPause)  { $argList += '-NoPause' }
    Start-Process -FilePath 'powershell.exe' -ArgumentList $argList -Verb RunAs
    exit 0
}

function Find-LlvmTools {
    $candidates = @(
        (Join-Path $env:ProgramFiles 'LLVM\bin'),
        (Join-Path ${env:ProgramFiles(x86)} 'LLVM\bin')
    )
    $clang = Get-Command clang.exe -ErrorAction SilentlyContinue
    $lld   = Get-Command lld-link.exe -ErrorAction SilentlyContinue
    if ($clang -and $lld) {
        return @{ Clang = $clang.Source; LldLink = $lld.Source }
    }
    foreach ($dir in $candidates) {
        if ($dir -and (Test-Path -LiteralPath (Join-Path $dir 'clang.exe')) -and (Test-Path -LiteralPath (Join-Path $dir 'lld-link.exe'))) {
            return @{ Clang = (Join-Path $dir 'clang.exe'); LldLink = (Join-Path $dir 'lld-link.exe') }
        }
    }
    return $null
}

function Build-EfiBinary {
    param(
        [hashtable]$Llvm,
        [string]$SrcPath,
        [string]$ObjPath,
        [string]$EfiPath
    )
    & $Llvm.Clang -target x86_64-unknown-windows -ffreestanding -fno-builtin -fno-stack-protector -mno-red-zone -mno-sse -mno-stack-arg-probe -O2 -Wall -Wextra -Werror -c $SrcPath -o $ObjPath
    if ($LASTEXITCODE -ne 0) {
        throw ("Kompilacia clang zlyhala pre {0} s kodom {1}" -f $SrcPath, $LASTEXITCODE)
    }
    & $Llvm.LldLink /subsystem:efi_application /entry:efi_main /nodefaultlib /opt:ref "/out:$EfiPath" $ObjPath
    if ($LASTEXITCODE -ne 0) {
        throw ("Linkovanie lld-link zlyhalo pre {0} s kodom {1}" -f $EfiPath, $LASTEXITCODE)
    }
    $bytes = [System.IO.File]::ReadAllBytes($EfiPath)
    if ($bytes.Length -lt 512 -or $bytes[0] -ne 0x4D -or $bytes[1] -ne 0x5A) {
        throw ("Vystupny subor {0} nema platnu MZ hlavicku." -f $EfiPath)
    }
    $peOff = [BitConverter]::ToUInt32($bytes, 0x3C)
    if ($bytes[$peOff] -ne 0x50 -or $bytes[$peOff+1] -ne 0x45 -or $bytes[$peOff+2] -ne 0 -or $bytes[$peOff+3] -ne 0) {
        throw ("Vystupny subor {0} nema platnu PE\0\0 hlavicku." -f $EfiPath)
    }
    $machine   = [BitConverter]::ToUInt16($bytes, $peOff + 4)
    $optMagic  = [BitConverter]::ToUInt16($bytes, $peOff + 24)
    $subsystem = [BitConverter]::ToUInt16($bytes, $peOff + 24 + 68)
    if ($machine -ne 0x8664 -or $optMagic -ne 0x020B -or $subsystem -ne 10) {
        throw ("Neplatna PE32+ EFI hlavicka pre {0}: Machine=0x{1:X4} Magic=0x{2:X4} Subsystem={3}" -f $EfiPath, $machine, $optMagic, $subsystem)
    }
    Write-Host ("  OK -> {0} ({1} B, PE32+ x86_64 EFI Subsystem=10)" -f (Split-Path -Leaf $EfiPath), $bytes.Length) -ForegroundColor Green
}

function Build-AcpiSsdt {
    param(
        [string]$IaslPath,
        [string]$AslPath,
        [string]$OutPrefix,
        [string]$ExpectedAmlPath
    )
    & $IaslPath -p $OutPrefix $AslPath
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $ExpectedAmlPath)) {
        throw ("Kompilacia iasl.exe zlyhala pre {0}" -f $AslPath)
    }
    $b = [System.IO.File]::ReadAllBytes($ExpectedAmlPath)
    $sum = 0
    foreach ($x in $b) { $sum = ($sum + $x) -band 0xFF }
    if ($sum -ne 0) {
        throw ("Neplatny kontrolny sucet (sum8={0}) pre {1}" -f $sum, $ExpectedAmlPath)
    }
    Write-Host ("  OK -> {0} ({1} B, sum8=0)" -f (Split-Path -Leaf $ExpectedAmlPath), $b.Length) -ForegroundColor Green
}

try {
    $Mbp115Root = Split-Path -Parent $PSScriptRoot
    $RepoRoot   = Split-Path -Parent $Mbp115Root
    $UefiDir    = Join-Path $Mbp115Root 'uefi'
    $BuildDir   = Join-Path $UefiDir 'build'
    $IaslExe    = Join-Path $RepoRoot 'tools\acpica\iasl.exe'
    $ConfSrc    = Join-Path $PSScriptRoot 'usb_refind\refind_m2.conf'

    if (-not (Test-Path -LiteralPath $IaslExe)) {
        throw ("Chyba ACPICA kompilator: {0}" -f $IaslExe)
    }
    if (-not (Test-Path -LiteralPath $ConfSrc)) {
        throw ("Chyba rEFInd konfiguracia: {0}" -f $ConfSrc)
    }

    Write-Host '=================================================================' -ForegroundColor Cyan
    Write-Host ' MacBookPro11,5 Milestone 2 Build (LLVM + ACPICA) & USB Deploy' -ForegroundColor Cyan
    Write-Host '=================================================================' -ForegroundColor Cyan

    # 1. LLVM
    $llvm = Find-LlvmTools
    if (-not $llvm) {
        $winget = Get-Command winget.exe -ErrorAction SilentlyContinue
        if (-not $winget) {
            throw 'LLVM (clang/lld-link) nie je nainstalovany a winget.exe sa nenasiel.'
        }
        Write-Host '[1/4] Instalujem LLVM (clang + lld-link) cez winget...' -ForegroundColor Yellow
        & winget.exe install --id LLVM.LLVM -e --source winget --accept-package-agreements --accept-source-agreements
        $llvm = Find-LlvmTools
        if (-not $llvm) {
            throw 'Po instalacii LLVM sa nepodarilo najst clang.exe a lld-link.exe.'
        }
    } else {
        Write-Host ("[1/4] LLVM najdeny: {0}" -f $llvm.Clang) -ForegroundColor Green
    }

    # 2. UEFI Binarky
    Write-Host "`n[2/4] Kompilujem UEFI binarky..." -ForegroundColor Cyan
    New-Item -ItemType Directory -Force $BuildDir | Out-Null

    $m2Efi   = Join-Path $BuildDir 'mbp115_m2_hybrid.efi'
    $xrayEfi = Join-Path $BuildDir 'mbp115_ebs_xray.efi'
    Build-EfiBinary -Llvm $llvm -SrcPath (Join-Path $UefiDir 'mbp115_m2_hybrid.c') -ObjPath (Join-Path $BuildDir 'mbp115_m2_hybrid.obj') -EfiPath $m2Efi
    Build-EfiBinary -Llvm $llvm -SrcPath (Join-Path $UefiDir 'mbp115_ebs_xray.c')  -ObjPath (Join-Path $BuildDir 'mbp115_ebs_xray.obj')  -EfiPath $xrayEfi

    # 3. ACPI SSDT Tabulky
    Write-Host "`n[3/4] Kompilujem ACPI SSDT tabulky (iasl.exe)..." -ForegroundColor Cyan
    $hybridAml = Join-Path $BuildDir 'SSDT_HYBRID_MBP115.aml'
    $igpuAml   = Join-Path $BuildDir 'SSDT_IGPU_MBP115.aml'
    Build-AcpiSsdt -IaslPath $IaslExe -AslPath (Join-Path $UefiDir 'SSDT_HYBRID_MBP115.asl') -OutPrefix (Join-Path $BuildDir 'SSDT_HYBRID_MBP115') -ExpectedAmlPath $hybridAml
    Build-AcpiSsdt -IaslPath $IaslExe -AslPath (Join-Path $UefiDir 'SSDT_IGPU_MBP115.asl')   -OutPrefix (Join-Path $BuildDir 'SSDT_IGPU_MBP115')   -ExpectedAmlPath $igpuAml

    # 4. Nasadenie na REFIND_USB
    if (-not $NoDeploy) {
        Write-Host "`n[4/4] Nasadzujem na USB kluc REFIND_USB..." -ForegroundColor Cyan
        if (-not $UsbDrive) {
            $v = Get-Volume -ErrorAction SilentlyContinue | Where-Object { $_.FileSystemLabel -eq 'REFIND_USB' -and $_.DriveLetter } | Select-Object -First 1
            if (-not $v) {
                throw 'Nenasiel sa pripojeny USB kluc s nazvom REFIND_USB. Zadajte -UsbDrive D: rucne.'
            }
            $UsbDrive = ("{0}:" -f $v.DriveLetter)
        }
        $bootX64 = Join-Path $UsbDrive 'EFI\BOOT\BOOTX64.EFI'
        if (-not (Test-Path -LiteralPath $bootX64)) {
            throw ("Na {0} chyba {1}. Pripravte USB najprv cez Prepare-MBP115-USB.ps1." -f $UsbDrive, $bootX64)
        }

        $toolsDir = Join-Path $UsbDrive 'EFI\tools'
        New-Item -ItemType Directory -Force $toolsDir | Out-Null

        $copies = @(
            @{ Src = $m2Efi;     Dst = (Join-Path $toolsDir 'mbp115_m2_hybrid.efi') },
            @{ Src = $xrayEfi;   Dst = (Join-Path $toolsDir 'mbp115_ebs_xray.efi') },
            @{ Src = $hybridAml; Dst = (Join-Path $toolsDir 'SSDT_HYBRID_MBP115.aml') },
            @{ Src = $igpuAml;   Dst = (Join-Path $toolsDir 'SSDT_IGPU_MBP115.aml') },
            @{ Src = $ConfSrc;   Dst = (Join-Path $UsbDrive 'EFI\BOOT\refind.conf') }
        )
        foreach ($c in $copies) {
            Copy-Item -LiteralPath $c.Src -Destination $c.Dst -Force
            $h1 = (Get-FileHash -LiteralPath $c.Src -Algorithm SHA256).Hash
            $h2 = (Get-FileHash -LiteralPath $c.Dst -Algorithm SHA256).Hash
            if ($h1 -ne $h2) {
                throw ("SHA-256 overenie zlyhalo pre {0}" -f $c.Dst)
            }
            Write-Host ("  Verified {0} (SHA256={1})" -f $c.Dst, $h2) -ForegroundColor Green
        }

        $confDst = Join-Path $UsbDrive 'EFI\BOOT\refind.conf'
        $activeSpoof = Select-String -Path $confDst -Pattern '^\s*spoof_osx_version' -ErrorAction SilentlyContinue
        if ($activeSpoof) {
            throw ("CHYBA BEZPECNOSTI: refind.conf ma aktivny spoof_osx_version: {0}" -f $activeSpoof.Line)
        }
    }

    Write-Host "`n=== HOTOVO ===" -ForegroundColor Green
    Write-Host 'Odporucane poradie testov z USB (Option/Alt -> EFI Boot):'
    Write-Host '  1. Test: "Windows 11: Intel Only" (overi iGPU na displeji, jas, AMD OFF, bez zmeny NVRAM)'
    Write-Host '  2. Test: "Windows 11: Hybrid [Recommended]" (nastavi gpu-power-prefs=iGPU, raz restartuje, potom spusti Hybrid!)'
    Write-Host '  Overenie vo Windows: python .\scripts\Read-M2-Hybrid.py'

    if (-not $NoPause) {
        Pause
    }
} catch {
    Write-Host ("`nCHYBA: {0}" -f $_.Exception.Message) -ForegroundColor Red
    if (-not $NoPause) {
        Pause
    }
    exit 1
}
