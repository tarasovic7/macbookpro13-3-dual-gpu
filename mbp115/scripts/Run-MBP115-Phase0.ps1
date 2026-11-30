<#
.SYNOPSIS
    Faza 0 diagnostika pre MacBookPro11,5 Dual-GPU Port (Windows PowerShell 5.1 kompatibilne):
    1) Zisti aktualny rezim bootu ('setos' ak je pritomna Intel Iris Pro 5200 VEN_8086&DEV_0D26, inak 'normal')
    2) Ulozi a dekompiluje vsetky ACPI tabulky do mbp115\diag\acpi_<mode>\
    3) Zaznamena systemove info, PCI/PnP/BAR/Resource stav, jas, bateriu, powercfg a disky do mbp115\diag\pci_state_<mode>.txt
    4) Skontroluje a skopiruje najnovsi WATCHDOG-*.dmp a WER report do mbp115\diag\dumps_<mode>\
#>
[CmdletBinding()]
param(
    [switch]$NoPause
)

$ErrorActionPreference = 'Continue'

# 1. Elevacia na Spravcu (potrebne pre acpidump, LiveKernelReports a alokovane prostriedky)
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host 'Pozadujem opravnenia Spravcu (UAC)...' -ForegroundColor Yellow
    $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"")
    if ($NoPause) { $argList += '-NoPause' }
    Start-Process -FilePath 'powershell.exe' -ArgumentList $argList -Verb RunAs
    exit 0
}

$Mbp115Root = Split-Path -Parent $PSScriptRoot
$RepoRoot   = Split-Path -Parent $Mbp115Root
$DiagRoot   = Join-Path $Mbp115Root 'diag'
$AcpicaDir  = Join-Path $RepoRoot 'tools\acpica'
New-Item -ItemType Directory -Force $DiagRoot | Out-Null

# 2. Detekcia aktualneho rezimu bootu (setos = Intel Iris Pro 5200 0D26 pritomny, normal = iba AMD R9 M370X)
$hasIntelIgpu = [bool](Get-PnpDevice -Class Display -PresentOnly -ErrorAction SilentlyContinue | Where-Object {
    $_.InstanceId -like 'PCI\VEN_8086&DEV_0D26*'
})
if (-not $hasIntelIgpu) {
    $hasIntelIgpu = [bool](Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue | Where-Object {
        $_.InstanceId -like 'PCI\VEN_8086&DEV_0D26*'
    })
}
$mode = if ($hasIntelIgpu) { 'setos' } else { 'normal' }

Write-Host '=================================================================' -ForegroundColor Cyan
Write-Host (" MacBookPro11,5 Faza 0 Diagnostika | Aktualny rezim: {0}" -f $mode) -ForegroundColor Cyan
Write-Host '=================================================================' -ForegroundColor Cyan

# 3. ACPI dump + dekompilacia (.dat + .dsl + table_list.txt)
Write-Host ("`n[1/4] Ukladam ACPI tabulky pre rezim '{0}'..." -f $mode) -ForegroundColor Cyan
$acpiOut = Join-Path $DiagRoot ("acpi_{0}" -f $mode)
if (Test-Path -LiteralPath $acpiOut) {
    Remove-Item -LiteralPath $acpiOut -Recurse -Force -ErrorAction SilentlyContinue
}
New-Item -ItemType Directory -Force $acpiOut | Out-Null

$acpidumpExe = Join-Path $AcpicaDir 'acpidump.exe'
$iaslExe     = Join-Path $AcpicaDir 'iasl.exe'
if (-not (Test-Path -LiteralPath $acpidumpExe) -or -not (Test-Path -LiteralPath $iaslExe)) {
    Write-Warning ("Chyba ACPICA nastroj v {0}" -f $AcpicaDir)
} else {
    Push-Location $acpiOut
    try {
        & $acpidumpExe -b 2>&1 | Out-File -FilePath (Join-Path $acpiOut 'acpidump_log.txt') -Encoding UTF8
        $datFiles = @(Get-ChildItem -LiteralPath $acpiOut -Filter '*.dat' | Sort-Object Name)
        $amlTables = @($datFiles | Where-Object { $_.Name -match '^(dsdt|ssdt|dmar)' })
        foreach ($t in $amlTables) {
            & $iaslExe -d $t.Name 2>&1 | Out-Null
        }
    } finally {
        Pop-Location
    }

    $datFiles = @(Get-ChildItem -LiteralPath $acpiOut -Filter '*.dat' | Sort-Object Name)
    $dslFiles = @(Get-ChildItem -LiteralPath $acpiOut -Filter '*.dsl' | Sort-Object Name)
    $invSb = New-Object System.Text.StringBuilder
    [void]$invSb.AppendLine(("=== ACPI TABLE INVENTORY ({0}) | {1} ===" -f $mode, (Get-Date -Format o)))
    [void]$invSb.AppendLine(("VFCT present : {0}" -f (Test-Path -LiteralPath (Join-Path $acpiOut 'vfct.dat'))))
    [void]$invSb.AppendLine(("DMAR present : {0}" -f (Test-Path -LiteralPath (Join-Path $acpiOut 'dmar.dat'))))
    [void]$invSb.AppendLine(("MCFG present : {0}" -f (Test-Path -LiteralPath (Join-Path $acpiOut 'mcfg.dat'))))
    [void]$invSb.AppendLine('')
    foreach ($df in $datFiles) {
        [void]$invSb.AppendLine(("{0,-24} {1,10} bytes" -f $df.Name, $df.Length))
    }
    [System.IO.File]::WriteAllText((Join-Path $acpiOut 'table_list.txt'), $invSb.ToString(), [System.Text.Encoding]::UTF8)
    Write-Host ("  OK -> {0} ({1} .dat, {2} .dsl)" -f $acpiOut, $datFiles.Count, $dslFiles.Count) -ForegroundColor Green
}

# 4. PCI / PnP / Display / Monitor / Resources / Disky / Power stav
Write-Host ("`n[2/4] Zbieram hardware, PCI/BAR, PnP, jas a disky pre rezim '{0}'..." -f $mode) -ForegroundColor Cyan
$pciOut = Join-Path $DiagRoot ("pci_state_{0}.txt" -f $mode)
$sb = New-Object System.Text.StringBuilder
[void]$sb.AppendLine(("=== MacBookPro11,5 BOOT MODE: {0} | {1} ===" -f $mode, (Get-Date -Format o)))

[void]$sb.AppendLine("`n=== SYSTEM / BIOS / CPU / OS SECURITY ===")
try {
    [void]$sb.AppendLine((Get-CimInstance Win32_ComputerSystem | Select-Object Manufacturer, Model, SystemSKUNumber, TotalPhysicalMemory | Format-List | Out-String).TrimEnd())
    [void]$sb.AppendLine((Get-CimInstance Win32_BIOS | Select-Object Manufacturer, SMBIOSBIOSVersion, ReleaseDate | Format-List | Out-String).TrimEnd())
    [void]$sb.AppendLine((Get-CimInstance Win32_Processor | Select-Object Name, NumberOfCores, NumberOfLogicalProcessors | Format-List | Out-String).TrimEnd())
} catch {
    [void]$sb.AppendLine(("CIM error: {0}" -f $_.Exception.Message))
}
$osVer = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction SilentlyContinue |
    Select-Object ProductName, DisplayVersion, CurrentBuild, UBR
[void]$sb.AppendLine(($osVer | Format-List | Out-String).TrimEnd())
$sbState = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot\State' -ErrorAction SilentlyContinue
$hvciState = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity' -ErrorAction SilentlyContinue
[void]$sb.AppendLine(("SecureBootEnabled = {0}" -f $sbState.UEFISecureBootEnabled))
[void]$sb.AppendLine(("HVCI Enabled      = {0}" -f $hvciState.Enabled))

[void]$sb.AppendLine("`n=== WIN32_VIDEOCONTROLLER ===")
try {
    [void]$sb.AppendLine((Get-CimInstance Win32_VideoController | Select-Object Name, PNPDeviceID, Status, ConfigManagerErrorCode, DriverVersion, AdapterRAM, VideoModeDescription | Format-List | Out-String).TrimEnd())
} catch {
    [void]$sb.AppendLine(("Win32_VideoController error: {0}" -f $_.Exception.Message))
}

[void]$sb.AppendLine("`n=== PNP DISPLAY & MONITOR ===")
[void]$sb.AppendLine((Get-PnpDevice -Class Display -ErrorAction SilentlyContinue | Select-Object Status, Problem, ProblemCode, FriendlyName, InstanceId | Format-Table -AutoSize | Out-String).TrimEnd())
[void]$sb.AppendLine((Get-PnpDevice -Class Monitor -ErrorAction SilentlyContinue | Select-Object Status, Problem, ProblemCode, FriendlyName, InstanceId | Format-Table -AutoSize | Out-String).TrimEnd())

[void]$sb.AppendLine("`n=== WMI MONITOR BRIGHTNESS (root\wmi) ===")
try {
    $brt = Get-CimInstance -Namespace root\wmi -ClassName WmiMonitorBrightness -ErrorAction Stop
    [void]$sb.AppendLine(($brt | Select-Object InstanceName, Active, CurrentBrightness, Levels | Format-List | Out-String).TrimEnd())
} catch {
    [void]$sb.AppendLine(("WmiMonitorBrightness unavailable: {0}" -f $_.Exception.Message))
}

[void]$sb.AppendLine("`n=== DETAILED GPU / BRIDGE / APPLE ACPI PNP PROPERTIES ===")
$pattern = 'VEN_1002|VEN_8086&DEV_0D01|VEN_8086&DEV_0D04|VEN_8086&DEV_0D05|VEN_8086&DEV_0D09|VEN_8086&DEV_0D26|APP0001|APP0002|APP000B'
$devs = @(Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue | Where-Object { $_.InstanceId -match $pattern } | Sort-Object InstanceId)
foreach ($d in $devs) {
    [void]$sb.AppendLine(("`n--- {0} [{1}] ---" -f $d.FriendlyName, $d.InstanceId))
    [void]$sb.AppendLine(("Status={0} Problem={1} ProblemCode={2}" -f $d.Status, $d.Problem, $d.ProblemCode))
    $props = Get-PnpDeviceProperty -InstanceId $d.InstanceId -ErrorAction SilentlyContinue | Where-Object {
        $_.KeyName -match 'LocationInfo|BiosDeviceName|PowerData|Service|Driver|Stack|Problem|HardwareIds|BusNumber|Address|MatchingDeviceId'
    }
    foreach ($p in $props) {
        $val = if ($p.Data -is [byte[]]) {
            ($p.Data | ForEach-Object { '{0:X2}' -f $_ }) -join ' '
        } elseif ($p.Data -is [Array]) {
            $p.Data -join ', '
        } else {
            "$($p.Data)"
        }
        [void]$sb.AppendLine(("  {0} = {1}" -f $p.KeyName, $val))
    }
}

[void]$sb.AppendLine("`n=== ALLOCATED RESOURCES (MEMORY / IO / IRQ) ===")
try {
    Get-CimInstance Win32_AllocatedResource -ErrorAction Stop | Where-Object {
        $_.Dependent.DeviceID -match $pattern
    } | ForEach-Object {
        [void]$sb.AppendLine(("  {0} -> {1}" -f $_.Dependent.DeviceID, $_.Antecedent))
    }
} catch {
    [void]$sb.AppendLine(("Win32_AllocatedResource error: {0}" -f $_.Exception.Message))
}

[void]$sb.AppendLine("`n=== POWERCFG /A & BATTERY ===")
[void]$sb.AppendLine(((& powercfg.exe /a 2>&1) | Out-String).TrimEnd())
try {
    [void]$sb.AppendLine((Get-CimInstance Win32_Battery -ErrorAction SilentlyContinue | Select-Object Name, BatteryStatus, EstimatedChargeRemaining, DesignCapacity | Format-List | Out-String).TrimEnd())
} catch {
    [void]$sb.AppendLine(("Win32_Battery error: {0}" -f $_.Exception.Message))
}

[void]$sb.AppendLine("`n=== PHYSICAL DISKS & VOLUMES ===")
[void]$sb.AppendLine((Get-Disk | Select-Object Number, FriendlyName, BusType, PartitionStyle, @{N='SizeGB';E={[math]::Round($_.Size/1GB,2)}}, IsSystem, IsBoot, UniqueId | Format-Table -AutoSize | Out-String).TrimEnd())
[void]$sb.AppendLine((Get-Partition | Select-Object DiskNumber, PartitionNumber, DriveLetter, Type, @{N='SizeGB';E={[math]::Round($_.Size/1GB,2)}} | Format-Table -AutoSize | Out-String).TrimEnd())
[void]$sb.AppendLine((Get-Volume | Select-Object DriveLetter, FileSystemLabel, FileSystemType, DriveType, @{N='SizeGB';E={[math]::Round($_.Size/1GB,2)}} | Format-Table -AutoSize | Out-String).TrimEnd())

[System.IO.File]::WriteAllText($pciOut, ($sb.ToString() -replace "`0", ''), [System.Text.Encoding]::UTF8)
Write-Host ("  OK -> {0}" -f $pciOut) -ForegroundColor Green

# 5. Kontrola WATCHDOG dumpov a WER reportov + WinDbg dostupnost
Write-Host ("`n[3/4] Kontrolujem WATCHDOG dumpy a WER reporty...") -ForegroundColor Cyan
$dumpsDir = Join-Path $DiagRoot ("dumps_{0}" -f $mode)
$dmp = Get-ChildItem -LiteralPath 'C:\Windows\LiveKernelReports\WATCHDOG' -Filter 'WATCHDOG-*.dmp' -ErrorAction SilentlyContinue |
    Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($dmp) {
    New-Item -ItemType Directory -Force $dumpsDir | Out-Null
    $localDmp = Join-Path $dumpsDir $dmp.Name
    Copy-Item -LiteralPath $dmp.FullName -Destination $localDmp -Force
    Write-Host ("  OK -> Najnovsi dump skopirovany: {0} ({1:N2} MB)" -f $localDmp, ($dmp.Length / 1MB)) -ForegroundColor Green
} else {
    Write-Host '  Ziadny WATCHDOG-*.dmp v C:\Windows\LiveKernelReports\WATCHDOG\' -ForegroundColor DarkGray
}

$wer = Get-ChildItem -LiteralPath 'C:\ProgramData\Microsoft\Windows\WER\ReportQueue' -Filter 'Kernel_1b0*' -ErrorAction SilentlyContinue |
    Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($wer -and (Test-Path -LiteralPath (Join-Path $wer.FullName 'Report.wer'))) {
    New-Item -ItemType Directory -Force $dumpsDir | Out-Null
    $localWer = Join-Path $dumpsDir ("Report_1b0_{0}.wer" -f $mode)
    Copy-Item -LiteralPath (Join-Path $wer.FullName 'Report.wer') -Destination $localWer -Force
    Write-Host ("  OK -> WER report skopirovany: {0}" -f $localWer) -ForegroundColor Green
}

Write-Host "`n[4/4] Kontrolujem dostupnost WinDbg (kd.exe)..." -ForegroundColor Cyan
$kd = $null
$pkg = Get-AppxPackage -Name 'Microsoft.WinDbg' -AllUsers -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $pkg) { $pkg = Get-AppxPackage -Name 'Microsoft.WinDbg' -ErrorAction SilentlyContinue | Select-Object -First 1 }
if ($pkg) {
    $cand = Join-Path $pkg.InstallLocation 'amd64\kd.exe'
    if (Test-Path -LiteralPath $cand) { $kd = $cand }
}
if (-not $kd) {
    $kd = Get-ChildItem 'C:\Program Files\WindowsApps\Microsoft.WinDbg_*\amd64\kd.exe' -ErrorAction SilentlyContinue |
        Select-Object -First 1 -ExpandProperty FullName
}
if (-not $kd) {
    $kd = @('C:\Program Files (x86)\Windows Kits\10\Debuggers\x64\kd.exe') |
        Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
}
if ($kd) {
    Write-Host ("  OK -> kd.exe najdeny: {0}" -f $kd) -ForegroundColor Green
} else {
    Write-Host '  kd.exe zatial nie je nainstalovany (potrebne len ak bude dGPU padat na Code 43).' -ForegroundColor DarkGray
}

Write-Host "`n=================================================================" -ForegroundColor Green
Write-Host (" HOTOVO pre rezim '{0}'!" -f $mode) -ForegroundColor Green
Write-Host (" Vystupy su ulozene v: {0}" -f $DiagRoot) -ForegroundColor Green
Write-Host '=================================================================' -ForegroundColor Green

if (-not $NoPause) {
    Pause
}
