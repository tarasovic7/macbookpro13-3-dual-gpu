<#
.SYNOPSIS
    Stiahne a nainstaluje oficialny WHQL ovladac Intel Iris Pro Graphics 5200 (win64_15.40.5171.zip,
    verzia 20.19.15.5171) cez pnputil.exe na MacBookPro11,5 (obide OEM kontrolu Intel Setup.exe).
#>
[CmdletBinding()]
param(
    [string]$ZipPath = '',
    [switch]$NoPause
)

$ErrorActionPreference = 'Stop'

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host 'Pozadujem opravnenia Spravcu (UAC)...' -ForegroundColor Yellow
    $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"")
    if ($ZipPath) { $argList += @('-ZipPath', "`"$ZipPath`"") }
    if ($NoPause) { $argList += '-NoPause' }
    Start-Process -FilePath 'powershell.exe' -ArgumentList $argList -Verb RunAs
    exit 0
}

function Test-ValidZipFile {
    param([Parameter(Mandatory = $true)][string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return $false }
    $item = Get-Item -LiteralPath $Path -ErrorAction SilentlyContinue
    if (-not $item -or $item.Length -lt 50MB) { return $false }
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
    $workDir    = 'C:\Temp\IntelIris5200'
    $extractDir = Join-Path $workDir 'extracted'
    New-Item -ItemType Directory -Force $workDir | Out-Null

    Write-Host '=================================================================' -ForegroundColor Cyan
    Write-Host ' Intel Iris Pro Graphics 5200 (0D26) - WHQL Driver Installer' -ForegroundColor Cyan
    Write-Host '=================================================================' -ForegroundColor Cyan

    if (-not $ZipPath) {
        $ZipPath = Join-Path $workDir 'win64_15.40.5171.zip'
    }

    if (-not (Test-ValidZipFile -Path $ZipPath)) {
        if (Test-Path -LiteralPath $ZipPath) {
            Remove-Item -LiteralPath $ZipPath -Force -ErrorAction SilentlyContinue
        }
        Write-Host "`n[1/4] Stahujem oficialny balik win64_15.40.5171.zip (~220 MB)..." -ForegroundColor Cyan
        $urls = @(
            'https://downloadmirror.intel.com/30196/a08/win64_15.40.5171.zip',
            'https://web.archive.org/web/20241008181203if_/https://downloadmirror.intel.com/30196/a08/win64_15.40.5171.zip'
        )
        $curlExe = Get-Command curl.exe -ErrorAction SilentlyContinue
        $ok = $false
        foreach ($u in $urls) {
            if ($ok) { break }
            Write-Host ("  Skusam: {0}" -f $u) -ForegroundColor DarkGray
            Remove-Item -LiteralPath $ZipPath -Force -ErrorAction SilentlyContinue
            if ($curlExe) {
                & curl.exe -L --fail --retry 2 -o $ZipPath $u
                if ($LASTEXITCODE -eq 0 -and (Test-ValidZipFile -Path $ZipPath)) {
                    $ok = $true
                    break
                }
            }
            try {
                [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
                Invoke-WebRequest -Uri $u -OutFile $ZipPath -UseBasicParsing -MaximumRedirection 10
                if (Test-ValidZipFile -Path $ZipPath) {
                    $ok = $true
                    break
                }
            } catch {
                Write-Warning ("  Zlyhalo: {0}" -f $_.Exception.Message)
            }
        }
        if (-not $ok) {
            throw 'Nepodarilo sa stiahnut platny win64_15.40.5171.zip. Stiahnite ho rucne a spustite s -ZipPath <cesta>.'
        }
    } else {
        Write-Host ("[1/4] Pouzivam existujuci ZIP: {0}" -f $ZipPath) -ForegroundColor Green
    }

    Write-Host "`n[2/4] Rozbalujem balik a hladam igdlh64.inf (DEV_0D26)..." -ForegroundColor Cyan
    if (Test-Path -LiteralPath $extractDir) {
        Remove-Item -LiteralPath $extractDir -Recurse -Force
    }
    Expand-Archive -LiteralPath $ZipPath -DestinationPath $extractDir -Force

    $infFile = Get-ChildItem -LiteralPath $extractDir -Filter 'igdlh64.inf' -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $infFile) {
        throw ("Nepodarilo sa najst igdlh64.inf v {0}" -f $extractDir)
    }
    $has0d26 = Select-String -Path $infFile.FullName -Pattern 'DEV_0D26' -Quiet
    if (-not $has0d26) {
        throw ("INF {0} neobsahuje PCI\VEN_8086&DEV_0D26!" -f $infFile.FullName)
    }
    Write-Host ("  OK -> {0} (DEV_0D26 overene)" -f $infFile.FullName) -ForegroundColor Green

    Write-Host "`n[3/4] Instalujem ovladac cez pnputil.exe /add-driver ... /install..." -ForegroundColor Cyan
    & pnputil.exe /add-driver $infFile.FullName /install
    Write-Host '  Skenujem hardver a kontrolujem stav Intel GPU...' -ForegroundColor Cyan
    & pnputil.exe /scan-devices | Out-Null
    Start-Sleep -Seconds 2

    $intelDevs = @(Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue | Where-Object { $_.InstanceId -like 'PCI\VEN_8086&DEV_0D26*' })
    foreach ($d in $intelDevs) {
        if ($d.Status -ne 'OK') {
            Write-Host ("  Restartujem zariadenie {0}..." -f $d.InstanceId) -ForegroundColor Yellow
            & pnputil.exe /restart-device $d.InstanceId
            Start-Sleep -Seconds 2
        }
    }

    Write-Host "`n[4/4] === AKTUALNY STAV OBOCH GRAFIK ===" -ForegroundColor Green
    Get-PnpDevice -Class Display -ErrorAction SilentlyContinue |
        Select-Object Status, Problem, ProblemCode, FriendlyName, InstanceId |
        Format-Table -AutoSize
    Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue |
        Select-Object Name, Status, ConfigManagerErrorCode, DriverVersion |
        Format-Table -AutoSize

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
