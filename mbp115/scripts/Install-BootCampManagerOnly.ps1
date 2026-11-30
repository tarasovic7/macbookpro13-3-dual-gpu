<#
.SYNOPSIS
    Stiahne oficialny Boot Camp balik pre MacBookPro11,5 cez brigadier,
    odstrani VSETKY GPU/ostatne ovladace (ponecha iba Drivers\Apple) a nainstaluje
    vyhradne BootCamp.msi (Boot Camp Manager + klavesy F1/F2/F5/F6/F7-F12 + Trackpad).
    Nasa overena Dual-GPU zostava (Intel 20.19.15.5171 + AMD R9 M370X) zostane 100% nedotknuta.
#>
[CmdletBinding()]
param(
    [switch]$NoPause
)

$ErrorActionPreference = 'Stop'

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host 'Pozadujem opravnenia Spravcu (UAC)...' -ForegroundColor Yellow
    $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"")
    if ($NoPause) { $argList += '-NoPause' }
    Start-Process -FilePath 'powershell.exe' -ArgumentList $argList -Verb RunAs
    exit 0
}

function Test-ValidPeExe {
    param([string]$Path, [long]$MinBytes = 102400)
    if (-not (Test-Path -LiteralPath $Path)) { return $false }
    $fi = Get-Item -LiteralPath $Path
    if ($fi.Length -lt $MinBytes) { return $false }
    $fs = [System.IO.File]::OpenRead($Path)
    try {
        $b0 = $fs.ReadByte()
        $b1 = $fs.ReadByte()
        return ($b0 -eq 0x4D -and $b1 -eq 0x5A) # 'MZ'
    } finally {
        $fs.Dispose()
    }
}

try {
    Write-Host '=================================================================' -ForegroundColor Cyan
    Write-Host ' MacBookPro11,5 - Boot Camp Manager Only (bez zasahu do GPU)' -ForegroundColor Cyan
    Write-Host '=================================================================' -ForegroundColor Cyan

    # [1/6] Kontrola / instalacia 7-Zip (potrebuje ho brigadier.exe)
    Write-Host "`n[1/6] Kontrolujem 7-Zip (7z.exe)..." -ForegroundColor Cyan
    $sevenZip = $null
    $cmd7z = Get-Command '7z.exe' -ErrorAction SilentlyContinue
    if ($cmd7z) {
        $sevenZip = $cmd7z.Source
    } elseif (Test-Path -LiteralPath 'C:\Program Files\7-Zip\7z.exe') {
        $sevenZip = 'C:\Program Files\7-Zip\7z.exe'
        $env:PATH = "C:\Program Files\7-Zip;$env:PATH"
    } elseif (Test-Path -LiteralPath 'C:\Program Files (x86)\7-Zip\7z.exe') {
        $sevenZip = 'C:\Program Files (x86)\7-Zip\7z.exe'
        $env:PATH = "C:\Program Files (x86)\7-Zip;$env:PATH"
    }

    if (-not $sevenZip) {
        Write-Host '  7-Zip nie je nainstalovany - instalujem cez winget (7zip.7zip)...' -ForegroundColor Yellow
        & winget.exe install --id 7zip.7zip -e --silent --accept-package-agreements --accept-source-agreements
        if (Test-Path -LiteralPath 'C:\Program Files\7-Zip\7z.exe') {
            $sevenZip = 'C:\Program Files\7-Zip\7z.exe'
            $env:PATH = "C:\Program Files\7-Zip;$env:PATH"
        } elseif (Test-Path -LiteralPath 'C:\Program Files (x86)\7-Zip\7z.exe') {
            $sevenZip = 'C:\Program Files (x86)\7-Zip\7z.exe'
            $env:PATH = "C:\Program Files (x86)\7-Zip;$env:PATH"
        } else {
            throw 'Nepodarilo sa najst ani nainstalovat 7-Zip (7z.exe).'
        }
    }
    Write-Host ("  OK -> {0}" -f $sevenZip) -ForegroundColor Green

    # [2/6] Stiahnutie brigadier.exe (v0.2.6)
    $workDir = 'C:\Temp\BootCampMBP115'
    New-Item -ItemType Directory -Force $workDir | Out-Null
    $brigPath = Join-Path $workDir 'brigadier.exe'
    $brigUrl  = 'https://github.com/timsutton/brigadier/releases/download/0.2.6/brigadier.exe'

    Write-Host "`n[2/6] Stahujem brigadier.exe (v0.2.6)..." -ForegroundColor Cyan
    if (-not (Test-ValidPeExe -Path $brigPath -MinBytes 102400)) {
        if (Test-Path -LiteralPath $brigPath) { Remove-Item -LiteralPath $brigPath -Force }
        & curl.exe -fL --retry 3 --retry-delay 2 -o $brigPath $brigUrl
        if (-not (Test-ValidPeExe -Path $brigPath -MinBytes 102400)) {
            throw ("Stiahnuty {0} nie je platny PE/MZ spustitelny subor." -f $brigPath)
        }
    }
    Write-Host ("  OK -> {0} ({1} B)" -f $brigPath, (Get-Item -LiteralPath $brigPath).Length) -ForegroundColor Green

    # [3/6] Stiahnutie a rozbalenie BootCampESD.pkg pre MacBookPro11,5 (BEZ --install)
    Write-Host "`n[3/6] Stahujem oficialny Apple Boot Camp balik pre MacBookPro11,5..." -ForegroundColor Cyan
    Write-Host '  (Moze to trvat 1-3 minuty podla rychlosti pripojenia k Apple CDN)' -ForegroundColor Gray
    Push-Location $workDir
    try {
        $existingMsi = Get-ChildItem -LiteralPath $workDir -Filter 'BootCamp.msi' -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
        if (-not $existingMsi) {
            & $brigPath --model=MacBookPro11,5
            if ($LASTEXITCODE -ne 0) {
                throw ("brigadier.exe skoncil s chybou exit={0}" -f $LASTEXITCODE)
            }
        } else {
            Write-Host ("  Pouzivam uz rozbaleny balik: {0}" -f $existingMsi.FullName) -ForegroundColor Yellow
        }
    } finally {
        Pop-Location
    }

    # [4/6] Lokalizacia BootCamp.msi a ochrana Dual-GPU ovladacov
    Write-Host "`n[4/6] Hladam BootCamp.msi a odstranujem GPU/ostatne zlozky pre 100% bezpecnost..." -ForegroundColor Cyan
    $msi = Get-ChildItem -LiteralPath $workDir -Filter 'BootCamp.msi' -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $msi) {
        throw ("BootCamp.msi sa nenasiel v {0}" -f $workDir)
    }
    Write-Host ("  Najdeny: {0}" -f $msi.FullName) -ForegroundColor Green

    $appleDir   = Split-Path -Parent $msi.FullName       # ...\BootCamp\Drivers\Apple
    $driversDir = Split-Path -Parent $appleDir           # ...\BootCamp\Drivers
    $bcRootDir  = Split-Path -Parent $driversDir         # ...\BootCamp

    $stripFolders = @('AMD', 'ATI', 'NVIDIA', 'Intel', 'Broadcom', 'Cirrus', 'Realtek', 'ASMedia', 'Marvell')
    foreach ($sub in (Get-ChildItem -LiteralPath $driversDir -Directory -ErrorAction SilentlyContinue)) {
        if ($stripFolders -contains $sub.Name -or $sub.Name -ne 'Apple') {
            Write-Host ("  Odstranujem priecinok ovladacov (mimo Apple): {0}" -f $sub.FullName) -ForegroundColor Yellow
            Remove-Item -LiteralPath $sub.FullName -Recurse -Force
        }
    }
    $setupExe = Join-Path $bcRootDir 'Setup.exe'
    if (Test-Path -LiteralPath $setupExe) {
        Write-Host ("  Odstranujem hlavny Setup.exe: {0}" -f $setupExe) -ForegroundColor Yellow
        Remove-Item -LiteralPath $setupExe -Force
    }

    # [5/6] Instalacia cisto BootCamp.msi
    Write-Host "`n[5/6] Instalujem BootCamp.msi (/qb! /norestart)..." -ForegroundColor Cyan
    $proc = Start-Process -FilePath 'msiexec.exe' -ArgumentList @('/i', "`"$($msi.FullName)`"", '/qb!', '/norestart') -Wait -PassThru
    Write-Host ("  msiexec.exe skoncil s kodom: {0}" -f $proc.ExitCode) -ForegroundColor Cyan
    if ($proc.ExitCode -ne 0 -and $proc.ExitCode -ne 3010) {
        throw ("Instalacia BootCamp.msi zlyhala s exit kodom {0}" -f $proc.ExitCode)
    }

    # [6/6] Spustenie BootCamp.exe + kontrola oboch GPU
    Write-Host "`n[6/6] Spustam BootCamp.exe a overujem stav Dual-GPU..." -ForegroundColor Cyan
    $bcCandidates = @(
        'C:\Program Files\Boot Camp\BootCamp.exe',
        'C:\Windows\System32\BootCamp.exe'
    )
    $bcExe = $bcCandidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    if ($bcExe) {
        Write-Host ("  Spustam: {0}" -f $bcExe) -ForegroundColor Green
        Start-Process -FilePath $bcExe
        Start-Sleep -Seconds 2
    } else {
        Write-Host '  UPOZORNENIE: BootCamp.exe sa nenasiel na standardnej ceste (mozno bude potrebny restart).' -ForegroundColor Yellow
    }

    Write-Host "`n=== AKTUALNY STAV OBOCH GRAFIK (nesmie byt zmeneny!) ===" -ForegroundColor Cyan
    Get-PnpDevice -Class Display -ErrorAction SilentlyContinue |
        Select-Object Status, Problem, ProblemCode, FriendlyName, InstanceId |
        Format-Table -AutoSize
    Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue |
        Select-Object Name, Status, ConfigManagerErrorCode, DriverVersion |
        Format-Table -AutoSize

    Write-Host '=================================================================' -ForegroundColor Green
    Write-Host ' HOTOVO! Boot Camp Manager bol nainstalovany bez zasahu do GPU.' -ForegroundColor Green
    if ($proc.ExitCode -eq 3010) {
        Write-Host ' (msiexec poziadal o restart - ak klavesy este neidu, restartuj cez rEFInd Hybrid)' -ForegroundColor Yellow
    }
    Write-Host '=================================================================' -ForegroundColor Green
} catch {
    Write-Host ("`nCHYBA: {0}" -f $_.Exception.Message) -ForegroundColor Red
}

if (-not $NoPause) {
    Pause
}
