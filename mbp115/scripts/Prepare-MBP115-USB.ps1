<#
.SYNOPSIS
    Pripravi bootovaci FAT32 USB kluc (REFIND_USB) pre MacBookPro11,5 Dual-GPU port
    (Windows PowerShell 5.1 kompatibilne).
.PARAMETER Mode
    'setos' (predvolene): aktivuje spoof_osx_version 10.15 v rEFInd pre prvy test iGPU+dGPU.
    'normal'            : cisty rEFInd bez spoof_osx_version.
.PARAMETER RefindVersion
    Verzia binarneho balika rEFInd na stiahnutie zo SourceForge (predvolene 0.14.2).
.PARAMETER SkipFormat
    Preskoci cistenie a formatovanie USB kluca (ak uz je REFIND_USB FAT32 naformatovany) a iba aktualizuje subory.
.PARAMETER InstallToolchain
    Volitelne nainstaluje Python 3.12 (cez winget) a WSL Ubuntu (wsl --install -d Ubuntu --no-launch)
    pre naslednu kompilaciu UEFI sond.
#>
[CmdletBinding()]
param(
    [ValidateSet('setos', 'normal')]
    [string]$Mode = 'setos',
    [string]$RefindVersion = '0.14.2',
    [switch]$SkipFormat,
    [switch]$InstallToolchain,
    [switch]$NoPause
)

$ErrorActionPreference = 'Stop'

# 1. Elevacia na Spravcu (potrebne pre Clear-Disk / Format-Volume / WSL)
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host 'Pozadujem opravnenia Spravcu (UAC)...' -ForegroundColor Yellow
    $argList = @(
        '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"",
        '-Mode', $Mode,
        '-RefindVersion', $RefindVersion
    )
    if ($SkipFormat) { $argList += '-SkipFormat' }
    if ($InstallToolchain) { $argList += '-InstallToolchain' }
    if ($NoPause) { $argList += '-NoPause' }
    Start-Process -FilePath 'powershell.exe' -ArgumentList $argList -Verb RunAs
    exit 0
}

function Test-ValidZipFile {
    param([Parameter(Mandatory = $true)][string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return $false }
    $item = Get-Item -LiteralPath $Path -ErrorAction SilentlyContinue
    if (-not $item -or $item.Length -lt 1MB) { return $false }
    $fs = [System.IO.File]::OpenRead($Path)
    try {
        $hdr = New-Object byte[] 4
        $read = $fs.Read($hdr, 0, 4)
        if ($read -lt 4) { return $false }
        return ($hdr[0] -eq 0x50 -and $hdr[1] -eq 0x4B -and $hdr[2] -eq 0x03 -and $hdr[3] -eq 0x04)
    } finally {
        $fs.Dispose()
    }
}

try {
    $Mbp115Root   = Split-Path -Parent $PSScriptRoot
    $UsbRefindDir = Join-Path $PSScriptRoot 'usb_refind'
    $PayloadDir   = Join-Path $UsbRefindDir 'usb_payload'
    $ConfSrc      = Join-Path $UsbRefindDir ("refind_{0}.conf" -f $Mode)
    $Phase0Src    = Join-Path $PSScriptRoot 'Run-MBP115-Phase0.ps1'

    if (-not (Test-Path -LiteralPath $ConfSrc)) {
        throw ("Chyba konfiguracny subor rEFInd: {0}" -f $ConfSrc)
    }

    Write-Host '=================================================================' -ForegroundColor Cyan
    Write-Host (" MacBookPro11,5 USB rEFInd Priprava | Rezim: {0}" -f $Mode) -ForegroundColor Cyan
    Write-Host '=================================================================' -ForegroundColor Cyan

    # 2. Prisny vyber USB disku (NIKDY Disk 0, systemovy disk alebo Apple SD citacka)
    $usbCandidates = @(Get-Disk | Where-Object {
        $_.BusType -eq 'USB' -and
        -not $_.IsSystem -and
        -not $_.IsBoot -and
        $_.Number -ne 0 -and
        $_.FriendlyName -notmatch 'SD_Card|Card_Reader|APPLE' -and
        $_.Size -gt 0
    } | Sort-Object Number)

    if ($usbCandidates.Count -eq 0) {
        throw 'Nenasiel sa ziadny bezpecny USB kluc (Disk != 0, BusType=USB, mimo Apple SD citacky). Skontrolujte pripojenie USB kluca.'
    }

    Write-Host "`nNajdene USB kluce:" -ForegroundColor Yellow
    $usbCandidates | Select-Object Number, FriendlyName, PartitionStyle, @{N='SizeGB';E={[math]::Round($_.Size/1GB,2)}}, UniqueId | Format-Table -AutoSize

    $selectedUsb = $null
    if ($usbCandidates.Count -eq 1) {
        $selectedUsb = $usbCandidates[0]
    } else {
        $chosenNum = Read-Host 'Zadajte cislo (Number) USB disku, ktory chcete pouzit'
        $selectedUsb = $usbCandidates | Where-Object { "$($_.Number)" -eq $chosenNum.Trim() } | Select-Object -First 1
        if (-not $selectedUsb) {
            throw ("Neplatny vyber disku: {0}" -f $chosenNum)
        }
    }

    $diskNum = $selectedUsb.Number
    if ($diskNum -eq 0 -or $selectedUsb.IsSystem -or $selectedUsb.IsBoot) {
        throw 'BEZPECNOSTNA ZASTAVKA: Odmietam zasiahnut do systemoveho disku!'
    }

    # 3. Formatovanie (ak nie je -SkipFormat)
    $dl = $null
    if (-not $SkipFormat) {
        Write-Host ("`nPOZOR: Vsetky data na Disk {0} ({1}, {2:N2} GB) budu VYMAZANE!" -f $diskNum, $selectedUsb.FriendlyName, ($selectedUsb.Size / 1GB)) -ForegroundColor Red
        $confirm = Read-Host 'Napiste presne YES pre pokracovanie (cokolvek ine akciu zrusi)'
        if ($confirm -cne 'YES') {
            Write-Host 'Akcia zrusena pouzivatelom.' -ForegroundColor Yellow
            if (-not $NoPause) { Pause }
            exit 1
        }

        Write-Host ("Cistim Disk {0} a vytvaram GPT..." -f $diskNum) -ForegroundColor Cyan
        Clear-Disk -Number $diskNum -RemoveData -RemoveOEM -Confirm:$false -ErrorAction SilentlyContinue
        $diskNow = Get-Disk -Number $diskNum
        if ($diskNow.PartitionStyle -eq 'RAW') {
            Initialize-Disk -Number $diskNum -PartitionStyle GPT
        } elseif ($diskNow.PartitionStyle -ne 'GPT') {
            Set-Disk -Number $diskNum -PartitionStyle GPT
        }

        # FAT32 vo Windows podporuje do 32 GB particiu; ak je kluc <= 32 GB, pouzijeme celu velkost
        if ($selectedUsb.Size -le 32GB) {
            $part = New-Partition -DiskNumber $diskNum -UseMaximumSize -AssignDriveLetter
        } else {
            $part = New-Partition -DiskNumber $diskNum -Size 31GB -AssignDriveLetter
        }
        Start-Sleep -Seconds 2

        if (-not $part.DriveLetter) {
            $part | Add-PartitionAccessPath -AssignDriveLetter
            Start-Sleep -Seconds 1
            $part = Get-Partition -DiskNumber $diskNum -PartitionNumber $part.PartitionNumber
        }

        Write-Host ("Formatujem particiu {0}: na FAT32 (REFIND_USB)..." -f $part.DriveLetter) -ForegroundColor Cyan
        $vol = Format-Volume -Partition $part -FileSystem FAT32 -NewFileSystemLabel 'REFIND_USB' -Confirm:$false
        Start-Sleep -Seconds 1
        $dl = $vol.DriveLetter
        if (-not $dl) {
            $dl = (Get-Partition -DiskNumber $diskNum -PartitionNumber $part.PartitionNumber).DriveLetter
        }
    } else {
        $part = Get-Partition -DiskNumber $diskNum -ErrorAction SilentlyContinue | Where-Object { $_.DriveLetter } | Select-Object -First 1
        if (-not $part) {
            throw ("Disk {0} nema priradene pismeno particie. Spustite bez -SkipFormat." -f $diskNum)
        }
        $dl = $part.DriveLetter
        $vol = Get-Volume -DriveLetter $dl
        if ($vol.FileSystemType -ne 'FAT32') {
            throw ("Particia {0}: ma suborovy system '{1}', nie FAT32. Spustite bez -SkipFormat." -f $dl, $vol.FileSystemType)
        }
    }

    if (-not $dl) {
        throw 'Nepodarilo sa ziskat pismeno USB particie.'
    }
    $targetRoot = "${dl}:\"

    # 4. Stiahnutie a rozbalenie oficialneho rEFInd
    New-Item -ItemType Directory -Force $PayloadDir | Out-Null
    $zipPath    = Join-Path $PayloadDir ("refind-bin-{0}.zip" -f $RefindVersion)
    $extractDir = Join-Path $PayloadDir ("refind-bin-{0}" -f $RefindVersion)
    $sfDirect   = ("https://downloads.sourceforge.net/project/refind/{0}/refind-bin-{0}.zip" -f $RefindVersion)
    $sfFiles    = ("https://sourceforge.net/projects/refind/files/{0}/refind-bin-{0}.zip/download" -f $RefindVersion)

    $refindEfi = $null
    if (Test-Path -LiteralPath $extractDir) {
        $refindEfi = Get-ChildItem -LiteralPath $extractDir -Filter 'refind_x64.efi' -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
    }

    if (-not $refindEfi) {
        if ((Test-Path -LiteralPath $zipPath) -and -not (Test-ValidZipFile -Path $zipPath)) {
            Write-Host ("Odstranujem poskodeny/HTML archiv {0}..." -f $zipPath) -ForegroundColor Yellow
            Remove-Item -LiteralPath $zipPath -Force -ErrorAction SilentlyContinue
        }

        if (-not (Test-ValidZipFile -Path $zipPath)) {
            Write-Host ("Stahujem rEFInd {0} zo SourceForge..." -f $RefindVersion) -ForegroundColor Cyan
            $curlExe = Get-Command curl.exe -ErrorAction SilentlyContinue
            $downloaded = $false

            if ($curlExe) {
                $attempts = @(
                    @{ Url = $sfDirect; UA = 'Wget/1.21' },
                    @{ Url = $sfFiles;  UA = 'curl/8.0' }
                )
                foreach ($a in $attempts) {
                    if ($downloaded) { break }
                    Remove-Item -LiteralPath $zipPath -Force -ErrorAction SilentlyContinue
                    & curl.exe -L --fail -A $a.UA -o $zipPath $a.Url
                    if ($LASTEXITCODE -eq 0 -and (Test-ValidZipFile -Path $zipPath)) {
                        $downloaded = $true
                    }
                }
            }

            if (-not $downloaded) {
                Remove-Item -LiteralPath $zipPath -Force -ErrorAction SilentlyContinue
                [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
                Invoke-WebRequest -Uri $sfDirect -UserAgent 'Wget/1.21' -OutFile $zipPath -UseBasicParsing -MaximumRedirection 10
                if (Test-ValidZipFile -Path $zipPath) {
                    $downloaded = $true
                }
            }

            if (-not $downloaded) {
                throw ("Nepodarilo sa stiahnut platny ZIP archiv rEFInd {0} (SourceForge vratil HTML alebo neplatny subor)." -f $RefindVersion)
            }
        }

        if (Test-Path -LiteralPath $extractDir) {
            Remove-Item -LiteralPath $extractDir -Recurse -Force
        }
        Write-Host ("Rozbalujem {0}..." -f $zipPath) -ForegroundColor Cyan
        Expand-Archive -LiteralPath $zipPath -DestinationPath $extractDir -Force
        $refindEfi = Get-ChildItem -LiteralPath $extractDir -Filter 'refind_x64.efi' -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
    }

    if (-not $refindEfi) {
        throw ("Nepodarilo sa najst refind_x64.efi v rozbalenom archive {0}" -f $extractDir)
    }

    $refindSrcDir = $refindEfi.DirectoryName
    $iconsSrcDir  = Join-Path $refindSrcDir 'icons'

    # 5. Kopirovanie rEFInd a konfiguracie na USB kluc
    $efiBootDir  = Join-Path $targetRoot 'EFI\BOOT'
    $efiToolsDir = Join-Path $targetRoot 'EFI\tools'
    $scriptsDir  = Join-Path $targetRoot 'SCRIPTS'
    New-Item -ItemType Directory -Force $efiBootDir  | Out-Null
    New-Item -ItemType Directory -Force $efiToolsDir | Out-Null
    New-Item -ItemType Directory -Force $scriptsDir  | Out-Null

    $bootEfiDst = Join-Path $efiBootDir 'BOOTX64.EFI'
    Write-Host ("Kopirujem rEFInd na {0}..." -f $efiBootDir) -ForegroundColor Cyan
    Copy-Item -LiteralPath $refindEfi.FullName -Destination $bootEfiDst -Force
    if (Test-Path -LiteralPath $iconsSrcDir) {
        Copy-Item -LiteralPath $iconsSrcDir -Destination $efiBootDir -Recurse -Force
    }
    Copy-Item -LiteralPath $ConfSrc -Destination (Join-Path $efiBootDir 'refind.conf') -Force
    if (Test-Path -LiteralPath $Phase0Src) {
        Copy-Item -LiteralPath $Phase0Src -Destination (Join-Path $scriptsDir 'Run-MBP115-Phase0.ps1') -Force
    }

    # Overenie PE hlavicky (MZ) a velkosti BOOTX64.EFI
    $bootItem = Get-Item -LiteralPath $bootEfiDst -ErrorAction Stop
    if ($bootItem.Length -le 100KB) {
        throw ("BOOTX64.EFI je prilis maly ({0} B)." -f $bootItem.Length)
    }
    $mzBuf = New-Object byte[] 2
    $bfs = [System.IO.File]::OpenRead($bootEfiDst)
    try {
        [void]$bfs.Read($mzBuf, 0, 2)
    } finally {
        $bfs.Dispose()
    }
    if ($mzBuf[0] -ne 0x4D -or $mzBuf[1] -ne 0x5A) {
        throw 'BOOTX64.EFI nema platnu PE hlavicku (MZ).'
    }

    # 6. Volitelna instalacia Python + WSL Ubuntu pre buducu GNU-EFI kompilaciu
    if ($InstallToolchain) {
        Write-Host "`nPripravujem vyvojarsky toolchain (Python 3.12 + WSL Ubuntu)..." -ForegroundColor Cyan
        $pyCmd = Get-Command python.exe -ErrorAction SilentlyContinue
        $hasPy = $false
        if ($pyCmd) {
            try {
                $pyVer = & python.exe --version 2>&1
                if ($LASTEXITCODE -eq 0 -and "$pyVer" -match 'Python 3') { $hasPy = $true }
            } catch { }
        }
        if (-not $hasPy) {
            $wingetCmd = Get-Command winget.exe -ErrorAction SilentlyContinue
            if ($wingetCmd) {
                Write-Host '  Instalujem Python 3.12 cez winget...' -ForegroundColor Yellow
                & winget.exe install --id Python.Python.3.12 -e --source winget --accept-package-agreements --accept-source-agreements
            } else {
                Write-Warning 'winget.exe sa nenasiel, Python 3.12 nainstalujte rucne.'
            }
        } else {
            Write-Host ("  Python je uz dostupny: {0}" -f $pyVer) -ForegroundColor Green
        }

        $wslOut = (& wsl.exe --list --quiet 2>&1 | Out-String)
        if ($LASTEXITCODE -ne 0 -or $wslOut -notmatch 'Ubuntu') {
            Write-Host '  Spustam wsl --install -d Ubuntu --no-launch (moze vyzadovat restart)...' -ForegroundColor Yellow
            & wsl.exe --install -d Ubuntu --no-launch
        } else {
            Write-Host '  WSL Ubuntu je uz nainstalovany.' -ForegroundColor Green
        }
    }

    # 7. Overenie vysledku
    Write-Host ("`n=== OVERENIE USB KLUCA {0} ===" -f $targetRoot) -ForegroundColor Green
    Get-Disk -Number $diskNum | Select-Object Number, FriendlyName, PartitionStyle, @{N='SizeGB';E={[math]::Round($_.Size/1GB,2)}} | Format-Table -AutoSize
    Get-Volume -DriveLetter $dl | Select-Object DriveLetter, FileSystemLabel, FileSystemType, @{N='SizeGB';E={[math]::Round($_.Size/1GB,2)}} | Format-Table -AutoSize
    Get-ChildItem -LiteralPath $efiBootDir | Select-Object Mode, Name, Length | Format-Table -AutoSize
    $spoof = Select-String -Path (Join-Path $efiBootDir 'refind.conf') -Pattern '^\s*spoof_osx_version' -ErrorAction SilentlyContinue
    if ($spoof) {
        Write-Host ("Aktivny spoof riadok v refind.conf: {0}" -f $spoof.Line) -ForegroundColor Green
    } else {
        Write-Host 'spoof_osx_version je v refind.conf zakomentovany (normalny rezim).' -ForegroundColor Yellow
    }

    Write-Host "`nDALSI KROK:" -ForegroundColor Cyan
    Write-Host '  1. Restartujte MacBook a drzte klaves Option (Alt), vyberte "EFI Boot" (oranzova ikona USB).'
    Write-Host '  2. V ponuke rEFInd spustite Windows a po prihlaseni znovu spustite .\mbp115\scripts\Run-MBP115-Phase0.ps1'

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
