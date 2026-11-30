<#
.SYNOPSIS
    Bezpecne nainstaluje rEFInd a 3 overene produkcne subory pre MacBookPro11,5 na interny SSD EFI oddiel (ESP).
.DESCRIPTION
    Skopiruje rEFInd do S:\EFI\refind\ a 3 overene subory (mbp115_m2_hybrid.efi, SSDT_HYBRID_MBP115.aml,
    SSDT_IGPU_MBP115.aml) do S:\EFI\tools\ BEZ akehokolvek zasahu do S:\EFI\Microsoft\Boot\bootmgfw.efi
    alebo S:\EFI\APPLE\. Overi SHA-256 hash bootmgfw.efi pred a po instalacii.
    USB kluc (REFIND_USB) ponechava nedotknuty ako zachranny boot stick.
.PARAMETER SourceRefindDrive
    Pismeno USB disku s overenym rEFInd (predvolene automaticky deteguje REFIND_USB alebo D:).
.PARAMETER EspLetter
    Docasne pismeno pre pripojenie interneho ESP cez mountvol (predvolene 'S:').
.PARAMETER SetDefault
    Nastavi cestu Windows {bootmgr} na \EFI\refind\refind_x64.efi (po zalohe BCD do mbp115\diag\esp_backup\).
.PARAMETER Uninstall
    Vrati {bootmgr} spat na \EFI\Microsoft\Boot\bootmgfw.efi a odstrani S:\EFI\refind\, S:\M2_LOGS\ a MBP11,5 subory z S:\EFI\tools\.
#>
[CmdletBinding()]
param(
    [string]$SourceRefindDrive = '',
    [string]$EspLetter = 'S:',
    [switch]$SetDefault,
    [switch]$Uninstall,
    [switch]$NoPause
)

$ErrorActionPreference = 'Stop'

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host 'Pozadujem opravnenia Spravcu (UAC)...' -ForegroundColor Yellow
    $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"")
    if (-not [string]::IsNullOrWhiteSpace($SourceRefindDrive)) { $argList += @('-SourceRefindDrive', "`"$SourceRefindDrive`"") }
    if (-not [string]::IsNullOrWhiteSpace($EspLetter))         { $argList += @('-EspLetter', "`"$EspLetter`"") }
    if ($SetDefault) { $argList += '-SetDefault' }
    if ($Uninstall)  { $argList += '-Uninstall' }
    if ($NoPause)    { $argList += '-NoPause' }
    Start-Process -FilePath 'powershell.exe' -ArgumentList $argList -Verb RunAs
    exit 0
}

$mounted = $false
try {
    if ($EspLetter -notmatch '^[A-Za-z]:$') {
        throw "Neplatne pismeno EspLetter '$EspLetter'. Ocakovany format napr. 'S:'."
    }
    $DriveChar = $EspLetter.Substring(0, 1)
    if (Get-PSDrive -Name $DriveChar -ErrorAction SilentlyContinue) {
        throw "Pismeno $EspLetter sa uz pouziva. Zadajte volne pismeno cez -EspLetter."
    }

    $MbpRoot = Split-Path -Parent $PSScriptRoot
    $ProdFiles = @(
        @{ Src = Join-Path $MbpRoot 'uefi\build\mbp115_m2_hybrid.efi';   Name = 'mbp115_m2_hybrid.efi' },
        @{ Src = Join-Path $MbpRoot 'uefi\build\SSDT_HYBRID_MBP115.aml'; Name = 'SSDT_HYBRID_MBP115.aml' },
        @{ Src = Join-Path $MbpRoot 'uefi\build\SSDT_IGPU_MBP115.aml';   Name = 'SSDT_IGPU_MBP115.aml' }
    )
    $ConfSrc  = Join-Path $MbpRoot 'scripts\usb_refind\refind_internal_mbp115.conf'
    $BlessSrc = Join-Path $MbpRoot 'scripts\bless_refind.sh'

    if ([string]::IsNullOrWhiteSpace($SourceRefindDrive)) {
        $vol = Get-Volume -ErrorAction SilentlyContinue | Where-Object { $_.FileSystemLabel -eq 'REFIND_USB' -and $_.DriveLetter } | Select-Object -First 1
        if ($vol) {
            $SourceRefindDrive = "$($vol.DriveLetter):"
        } else {
            $SourceRefindDrive = 'D:'
        }
    }
    if ($SourceRefindDrive -notmatch '^[A-Za-z]:$') {
        throw "Neplatne pismeno SourceRefindDrive '$SourceRefindDrive'. Ocakovany format napr. 'D:'."
    }

    $RefindSrc = Join-Path $SourceRefindDrive 'EFI\BOOT\BOOTX64.EFI'
    $IconsSrc  = Join-Path $SourceRefindDrive 'EFI\BOOT\icons'

    if (-not $Uninstall) {
        foreach ($f in $ProdFiles) {
            if (-not (Test-Path -LiteralPath $f.Src)) { throw "Chyba skompilovany subor: $($f.Src)" }
        }
        if (-not (Test-Path -LiteralPath $ConfSrc))   { throw "Chyba konfiguracia: $ConfSrc" }
        if (-not (Test-Path -LiteralPath $RefindSrc)) { throw "Chyba binarka rEFInd: $RefindSrc (pripojte USB REFIND_USB)" }
        if (-not (Test-Path -LiteralPath $IconsSrc))  { throw "Chyba priecinok ikon rEFInd: $IconsSrc" }
    }

    Write-Host "Pripajam interny SSD ESP na $EspLetter ..." -ForegroundColor Cyan
    & mountvol $EspLetter /S
    if ($LASTEXITCODE -ne 0) { throw "mountvol $EspLetter /S zlyhal s kodom $LASTEXITCODE" }
    $mounted = $true

    $BootmgfwPath = Join-Path $EspLetter 'EFI\Microsoft\Boot\bootmgfw.efi'
    if (-not (Test-Path -LiteralPath $BootmgfwPath)) {
        throw "Bezpecnostna kontrola zlyhala: '$BootmgfwPath' sa na $EspLetter nenasiel."
    }
    $BootmgfwHashBefore = (Get-FileHash -LiteralPath $BootmgfwPath -Algorithm SHA256).Hash
    Write-Host ("Overeny vychodzi bootmgfw.efi (SHA256={0})" -f $BootmgfwHashBefore) -ForegroundColor Green

    $BackupDir = Join-Path $MbpRoot 'diag\esp_backup'
    New-Item -ItemType Directory -Force $BackupDir | Out-Null
    $Ts = Get-Date -Format 'yyyyMMdd-HHmmss'
    & bcdedit /enum all      | Out-File -FilePath (Join-Path $BackupDir "bcd_all_$Ts.txt") -Encoding utf8
    & bcdedit /enum firmware | Out-File -FilePath (Join-Path $BackupDir "bcd_firmware_$Ts.txt") -Encoding utf8
    Write-Host ("Zaloha BCD ulozena do: {0}\bcd_*_{1}.txt" -f $BackupDir, $Ts) -ForegroundColor Cyan

    $RefindDir = Join-Path $EspLetter 'EFI\refind'
    $ToolsDir  = Join-Path $EspLetter 'EFI\tools'

    if ($Uninstall) {
        Write-Host 'Obnovujem Windows {bootmgr} -> \EFI\Microsoft\Boot\bootmgfw.efi ...' -ForegroundColor Yellow
        & bcdedit /set '{bootmgr}' path '\EFI\Microsoft\Boot\bootmgfw.efi'
        if (Test-Path -LiteralPath $RefindDir) {
            Remove-Item -LiteralPath $RefindDir -Recurse -Force
            Write-Host ("Odstranene: {0}" -f $RefindDir) -ForegroundColor Yellow
        }
        foreach ($f in $ProdFiles) {
            $p = Join-Path $ToolsDir $f.Name
            if (Test-Path -LiteralPath $p) {
                Remove-Item -LiteralPath $p -Force
                Write-Host ("Odstranene: {0}" -f $p) -ForegroundColor Yellow
            }
        }
        $M2LogsDir = Join-Path $EspLetter 'M2_LOGS'
        if (Test-Path -LiteralPath $M2LogsDir) {
            Remove-Item -LiteralPath $M2LogsDir -Recurse -Force
            Write-Host ("Odstranene: {0}" -f $M2LogsDir) -ForegroundColor Yellow
        }
    } else {
        New-Item -ItemType Directory -Force $RefindDir | Out-Null
        New-Item -ItemType Directory -Force $ToolsDir  | Out-Null

        $RefindDst = Join-Path $RefindDir 'refind_x64.efi'
        $IconsDst  = Join-Path $RefindDir 'icons'
        $ConfDst   = Join-Path $RefindDir 'refind.conf'

        Copy-Item -LiteralPath $RefindSrc $RefindDst -Force
        if (Test-Path -LiteralPath $IconsDst) { Remove-Item -LiteralPath $IconsDst -Recurse -Force }
        Copy-Item -LiteralPath $IconsSrc  $IconsDst  -Recurse -Force
        Copy-Item -LiteralPath $ConfSrc   $ConfDst   -Force

        foreach ($p in @(@($RefindSrc, $RefindDst), @($ConfSrc, $ConfDst))) {
            $sh = (Get-FileHash -LiteralPath $p[0] -Algorithm SHA256).Hash
            $dh = (Get-FileHash -LiteralPath $p[1] -Algorithm SHA256).Hash
            if ($sh -ne $dh) { throw "SHA-256 nesuhlasi pre $($p[1])" }
            Write-Host ("  Overene {0} (SHA256={1})" -f $p[1], $dh) -ForegroundColor Green
        }

        foreach ($f in $ProdFiles) {
            $dst = Join-Path $ToolsDir $f.Name
            Copy-Item -LiteralPath $f.Src $dst -Force
            $sh = (Get-FileHash -LiteralPath $f.Src -Algorithm SHA256).Hash
            $dh = (Get-FileHash -LiteralPath $dst   -Algorithm SHA256).Hash
            if ($sh -ne $dh) { throw "SHA-256 nesuhlasi pre $dst" }
            Write-Host ("  Overene {0} (SHA256={1})" -f $dst, $dh) -ForegroundColor Green
        }

        if (Test-Path -LiteralPath $BlessSrc) {
            $usbBless = Join-Path $SourceRefindDrive 'bless_refind.sh'
            Copy-Item -LiteralPath $BlessSrc $usbBless -Force
            Write-Host ("  Skopirovane na USB pre volitelny Recovery bless: {0}" -f $usbBless) -ForegroundColor Cyan
        }

        if ($SetDefault) {
            Write-Host 'Nastavujem Windows {bootmgr} -> \EFI\refind\refind_x64.efi ...' -ForegroundColor Cyan
            & bcdedit /set '{bootmgr}' path '\EFI\refind\refind_x64.efi'
            if ($LASTEXITCODE -ne 0) {
                Write-Warning "bcdedit skoncil s kodom $LASTEXITCODE (Apple EFI moze vyzadovat jednorazovy bless v Recovery)."
            }
        }
    }

    $BootmgfwHashAfter = (Get-FileHash -LiteralPath $BootmgfwPath -Algorithm SHA256).Hash
    if ($BootmgfwHashBefore -ne $BootmgfwHashAfter) {
        throw 'KRITICKA BEZPECNOSTNA CHYBA: SHA-256 bootmgfw.efi sa zmenil!'
    }
    Write-Host 'Bezpecnostna kontrola OK: bootmgfw.efi SHA-256 je 100% nezmeneny.' -ForegroundColor Green

    if (-not $Uninstall) {
        Write-Host "`n=================================================================" -ForegroundColor Green
        Write-Host ' HOTOVO! Interny SSD je pripraveny.' -ForegroundColor Green
        Write-Host ' Odpoj USB kluc (ponechaj si ho ako zachranny stick) a restartuj Mac.' -ForegroundColor Cyan
        Write-Host ' Ak Apple EFI spusti priamo Windows namiesto rEFInd menu:' -ForegroundColor Yellow
        Write-Host '   1. Pripoj USB a podrz Cmd + Option + R (Internet Recovery -> Terminal)' -ForegroundColor Yellow
        Write-Host '   2. Spusti:  sh /Volumes/REFIND_USB/bless_refind.sh  a potom reboot' -ForegroundColor White
        Write-Host '=================================================================' -ForegroundColor Green
    }
} catch {
    Write-Host ("`nCHYBA: {0}" -f $_.Exception.Message) -ForegroundColor Red
} finally {
    if ($mounted) {
        Write-Host "Odpajam $EspLetter ..." -ForegroundColor Gray
        & mountvol $EspLetter /D | Out-Null
    }
}

if (-not $NoPause) {
    Pause
}
