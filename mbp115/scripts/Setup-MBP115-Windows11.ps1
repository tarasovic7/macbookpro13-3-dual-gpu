<#
.SYNOPSIS
    Idempotentny (Ansible-style) provisioning a zamok Windows Update GPU ovladacov
    pre MacBookPro11,5 (Mid-2015, Intel Iris Pro 5200 + AMD Radeon R9 M370X).
.DESCRIPTION
    Podporuje:
      -Check               : Read-only audit aktualneho stavu [OK] / [DRIFT] (predvolene bez prepinacov).
      -ExportDriverBundle  : Exportuje vsetky aktualne nainstalovane OEM ovladace (AMD, Intel, Touchpad,
                             Cirrus Audio, Wi-Fi, Apple BT/Kamera/SD/Klavesnica) do offline balika.
      -LockGpuUpdates      : Zablokuje aktualizaciu Intel 0D26 a AMD 6821 cez Windows Update Group Policy
                             (DenyDeviceIDs = 1, zachova ostatne existujuce pravidla).
      -UnlockGpuUpdates    : Cisto odstrani zamok Windows Update pre Intel 0D26 a AMD 6821.
      -BlockAllWuDrivers   : Volitelne nastavi/odstrani aj ExcludeWUDriversInQualityUpdate.
      -ApplyAll            : Na cistej instalacii Windows 11 automaticky nastavi kompletne prostredie:
                             1) Docasne odomkne zamok GPU, 2) vypne Fast Startup (HiberbootEnabled=0) + zapne hidserv,
                             3) obnovi offline balik ovladacov (alebo stiahne WHQL Intel 20.19.15.5171),
                             4) nainstaluje Boot Camp Manager 6.0.6136 bez zasahu do GPU + zladi klavesnicu,
                             5) volitelne (-InstallInternalEsp) nasadi rEFInd na interny SSD ESP,
                             6) zamkne Intel & AMD ovladace voci Windows Update a spusti zaverecny audit.
#>
[CmdletBinding()]
param(
    [switch]$Check,
    [switch]$ApplyAll,
    [switch]$ExportDriverBundle,
    [string]$BundleDir = '',
    [switch]$LockGpuUpdates,
    [switch]$UnlockGpuUpdates,
    [switch]$BlockAllWuDrivers,
    [switch]$InstallInternalEsp,
    [switch]$ForceLock,
    [switch]$NoPause
)

$ErrorActionPreference = 'Stop'

# Ak pouzivatel nespusti ziadnu akciu, bezpecne urobime iba read-only audit (-Check)
$ShowUsageAfter = $false
if (-not ($Check -or $ApplyAll -or $ExportDriverBundle -or $LockGpuUpdates -or $UnlockGpuUpdates -or $BlockAllWuDrivers)) {
    $Check = $true
    $ShowUsageAfter = $true
}

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host 'Pozadujem opravnenia Spravcu (UAC)...' -ForegroundColor Yellow
    $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"")
    if ($Check)              { $argList += '-Check' }
    if ($ApplyAll)           { $argList += '-ApplyAll' }
    if ($ExportDriverBundle) { $argList += '-ExportDriverBundle' }
    if (-not [string]::IsNullOrWhiteSpace($BundleDir)) { $argList += @('-BundleDir', "`"$BundleDir`"") }
    if ($LockGpuUpdates)     { $argList += '-LockGpuUpdates' }
    if ($UnlockGpuUpdates)   { $argList += '-UnlockGpuUpdates' }
    if ($BlockAllWuDrivers)  { $argList += '-BlockAllWuDrivers' }
    if ($InstallInternalEsp) { $argList += '-InstallInternalEsp' }
    if ($ForceLock)          { $argList += '-ForceLock' }
    if ($NoPause)            { $argList += '-NoPause' }
    Start-Process -FilePath 'powershell.exe' -ArgumentList $argList -Verb RunAs
    exit 0
}

$ScriptRoot = $PSScriptRoot
$MbpRoot    = Split-Path -Parent $ScriptRoot

$GpuHwIds = @(
    # Intel Iris Pro Graphics 5200 (00:02.0)
    'PCI\VEN_8086&DEV_0D26&SUBSYS_0148106B&REV_08',
    'PCI\VEN_8086&DEV_0D26&SUBSYS_0148106B',
    'PCI\VEN_8086&DEV_0D26&CC_030000',
    'PCI\VEN_8086&DEV_0D26&CC_0300',
    'PCI\VEN_8086&DEV_0D26',
    # AMD Radeon R9 M370X (01:00.0)
    'PCI\VEN_1002&DEV_6821&SUBSYS_0149106B&REV_83',
    'PCI\VEN_1002&DEV_6821&SUBSYS_0149106B',
    'PCI\VEN_1002&DEV_6821&CC_030000',
    'PCI\VEN_1002&DEV_6821&CC_0300',
    'PCI\VEN_1002&DEV_6821'
)

$RestrictionsPath = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeviceInstall\Restrictions'
$DenySubkeyPath   = Join-Path $RestrictionsPath 'DenyDeviceIDs'
$WuPolicyPath     = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'

$Stats = @{ Ok = 0; Changed = 0; Warn = 0; Drift = 0 }

function Write-TaskStatus {
    param(
        [ValidateSet('OK', 'CHANGED', 'WARN', 'DRIFT')]
        [string]$Status,
        [string]$TaskName,
        [string]$Detail = ''
    )
    $color = 'Gray'
    switch ($Status) {
        'OK'      { $color = 'Green';  $Stats.Ok++ }
        'CHANGED' { $color = 'Cyan';   $Stats.Changed++ }
        'WARN'    { $color = 'Yellow'; $Stats.Warn++ }
        'DRIFT'   { $color = 'Red';    $Stats.Drift++ }
    }
    $msg = if ([string]::IsNullOrEmpty($Detail)) {
        "[{0,-7}] {1}" -f $Status, $TaskName
    } else {
        "[{0,-7}] {1} -> {2}" -f $Status, $TaskName, $Detail
    }
    Write-Host $msg -ForegroundColor $color
}

function Resolve-BundlePath {
    param([string]$Requested)
    if (-not [string]::IsNullOrWhiteSpace($Requested)) {
        return $Requested
    }
    $usb = Get-Volume -ErrorAction SilentlyContinue | Where-Object { $_.FileSystemLabel -eq 'REFIND_USB' -and $_.DriveLetter } | Select-Object -First 1
    if ($usb) {
        return ("{0}:\MBP115_DRIVER_BUNDLE" -f $usb.DriveLetter)
    }
    return 'C:\Temp\MBP115_DRIVER_BUNDLE'
}

function Get-GpuDisplayState {
    $allDisplay = @(Get-PnpDevice -Class Display -ErrorAction SilentlyContinue)
    $intel = $allDisplay | Where-Object { $_.InstanceId -match 'VEN_8086&DEV_0D26' } | Select-Object -First 1
    $amd   = $allDisplay | Where-Object { $_.InstanceId -match 'VEN_1002&DEV_6821' } | Select-Object -First 1
    $clsDrivers = @()
    $clsRoot = 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}'
    foreach ($k in (Get-ChildItem -LiteralPath $clsRoot -ErrorAction SilentlyContinue | Where-Object { $_.PSChildName -match '^\d{4}$' })) {
        $p = Get-ItemProperty -LiteralPath $k.PSPath -ErrorAction SilentlyContinue
        $clsDrivers += [PSCustomObject]@{
            Desc     = $p.DriverDesc
            Ver      = $p.DriverVersion
            Provider = $p.ProviderName
            Inf      = $p.InfPath
            MatchId  = $p.MatchingDeviceId
        }
    }
    return [PSCustomObject]@{
        IntelPnp     = $intel
        AmdPnp       = $amd
        ClassDrivers = $clsDrivers
    }
}

function Get-ExistingDenyEntries {
    $list = New-Object System.Collections.Generic.List[string]
    if (-not (Test-Path -LiteralPath $DenySubkeyPath)) { return $list }
    $props = Get-ItemProperty -LiteralPath $DenySubkeyPath -ErrorAction SilentlyContinue
    if (-not $props) { return $list }
    $names = $props.PSObject.Properties |
        Where-Object { $_.Name -match '^\d+$' } |
        Sort-Object { [int]$_.Name }
    foreach ($n in $names) {
        $val = [string]$n.Value
        if (-not [string]::IsNullOrWhiteSpace($val)) {
            $list.Add($val)
        }
    }
    return $list
}

function Set-DenyEntries {
    param([System.Collections.Generic.List[string]]$Entries, [bool]$EnableRestriction)
    New-Item -ItemType Directory -Force $RestrictionsPath | Out-Null
    $regPath = $RestrictionsPath
    if (-not (Test-Path -LiteralPath $regPath)) { New-Item -Path $regPath -Force | Out-Null }

    if ($EnableRestriction -or $Entries.Count -gt 0) {
        Set-ItemProperty -LiteralPath $regPath -Name 'DenyDeviceIDs' -Value 1 -Type DWord
        $retro = Get-ItemProperty -LiteralPath $regPath -Name 'DenyDeviceIDsRetroactive' -ErrorAction SilentlyContinue
        if (-not $retro) {
            Set-ItemProperty -LiteralPath $regPath -Name 'DenyDeviceIDsRetroactive' -Value 0 -Type DWord
        }
        if (Test-Path -LiteralPath $DenySubkeyPath) {
            Remove-Item -LiteralPath $DenySubkeyPath -Recurse -Force
        }
        New-Item -Path $DenySubkeyPath -Force | Out-Null
        for ($i = 0; $i -lt $Entries.Count; $i++) {
            Set-ItemProperty -LiteralPath $DenySubkeyPath -Name ([string]($i + 1)) -Value $Entries[$i] -Type String
        }
    } else {
        Set-ItemProperty -LiteralPath $regPath -Name 'DenyDeviceIDs' -Value 0 -Type DWord
        if (Test-Path -LiteralPath $DenySubkeyPath) {
            Remove-Item -LiteralPath $DenySubkeyPath -Recurse -Force
        }
    }
}

function Get-LockCompliance {
    $rest = Get-ItemProperty -LiteralPath $RestrictionsPath -ErrorAction SilentlyContinue
    $enabled = ($rest -and $rest.DenyDeviceIDs -eq 1)
    $existing = Get-ExistingDenyEntries
    $existingLower = @{}
    foreach ($e in $existing) { $existingLower[$e.ToLowerInvariant()] = $true }
    $missing = New-Object System.Collections.Generic.List[string]
    foreach ($id in $GpuHwIds) {
        if (-not $existingLower.ContainsKey($id.ToLowerInvariant())) {
            $missing.Add($id)
        }
    }
    $wu = Get-ItemProperty -LiteralPath $WuPolicyPath -ErrorAction SilentlyContinue
    $wuBlocked = ($wu -and $wu.ExcludeWUDriversInQualityUpdate -eq 1)
    return [PSCustomObject]@{
        Enabled        = $enabled
        MissingIds     = $missing
        LockedCount    = ($GpuHwIds.Count - $missing.Count)
        TotalGpuIds    = $GpuHwIds.Count
        AllGpuLocked   = ($enabled -and $missing.Count -eq 0)
        WuDriversBlock = $wuBlocked
    }
}

function Invoke-LockGpuUpdates {
    $gpu = Get-GpuDisplayState
    if (-not $ForceLock) {
        if ($gpu.IntelPnp -and $gpu.IntelPnp.Status -eq 'OK') {
            $intelDriver = $gpu.ClassDrivers | Where-Object { $_.MatchId -match '8086&dev_0d26' } | Select-Object -First 1
            if ($intelDriver -and $intelDriver.Provider -match 'Microsoft') {
                throw 'Intel 0D26 stale pouziva Microsoft Basic Display! Pouzi -ForceLock alebo najprv doinstaluj Intel ovladac.'
            }
        }
        if ($gpu.AmdPnp -and $gpu.AmdPnp.Status -eq 'OK') {
            $amdDriver = $gpu.ClassDrivers | Where-Object { $_.MatchId -match '1002&dev_6821' } | Select-Object -First 1
            if ($amdDriver -and $amdDriver.Provider -match 'Microsoft') {
                throw 'AMD 6821 stale pouziva Microsoft Basic Display! Pouzi -ForceLock alebo najprv oprav AMD ovladac.'
            }
        }
    }

    $comp = Get-LockCompliance
    if ($comp.AllGpuLocked) {
        Write-TaskStatus 'OK' 'Zamok Windows Update pre GPU (Intel 0D26 + AMD 6821)' ("uz aktivny ({0}/{0} HWID)" -f $GpuHwIds.Count)
        return
    }

    $existing = Get-ExistingDenyEntries
    $seen = @{}
    foreach ($e in $existing) { $seen[$e.ToLowerInvariant()] = $true }
    foreach ($id in $GpuHwIds) {
        if (-not $seen.ContainsKey($id.ToLowerInvariant())) {
            $existing.Add($id)
            $seen[$id.ToLowerInvariant()] = $true
        }
    }
    Set-DenyEntries -Entries $existing -EnableRestriction $true
    Write-TaskStatus 'CHANGED' 'Zamok Windows Update pre GPU (Intel 0D26 + AMD 6821)' ("zablokovanych {0} HWID v DeviceInstall\Restrictions\DenyDeviceIDs" -f $GpuHwIds.Count)
}

function Invoke-UnlockGpuUpdates {
    param([bool]$QuietIfAlreadyUnlocked = $false)
    $existing = Get-ExistingDenyEntries
    $gpuSet = @{}
    foreach ($id in $GpuHwIds) { $gpuSet[$id.ToLowerInvariant()] = $true }
    $kept = New-Object System.Collections.Generic.List[string]
    $removedCount = 0
    foreach ($e in $existing) {
        if ($gpuSet.ContainsKey($e.ToLowerInvariant())) {
            $removedCount++
        } else {
            $kept.Add($e)
        }
    }
    $rest = Get-ItemProperty -LiteralPath $RestrictionsPath -ErrorAction SilentlyContinue
    $wasEnabled = ($rest -and $rest.DenyDeviceIDs -eq 1)
    if ($removedCount -eq 0 -and -not ($wasEnabled -and $kept.Count -eq 0)) {
        if (-not $QuietIfAlreadyUnlocked) {
            Write-TaskStatus 'OK' 'Zamok Windows Update pre GPU' 'uz odomknuty'
        }
        return $false
    }
    Set-DenyEntries -Entries $kept -EnableRestriction ($kept.Count -gt 0)
    Write-TaskStatus 'CHANGED' 'Zamok Windows Update pre GPU' ("odstranenych {0} GPU HWID" -f $removedCount)
    return $true
}

function Invoke-SetWuDriverPolicy {
    param([bool]$Block)
    $cur = Get-ItemProperty -LiteralPath $WuPolicyPath -ErrorAction SilentlyContinue
    $isBlocked = ($cur -and $cur.ExcludeWUDriversInQualityUpdate -eq 1)
    if ($Block) {
        if ($isBlocked) {
            Write-TaskStatus 'OK' 'WindowsUpdate\ExcludeWUDriversInQualityUpdate' 'uz nastavene (=1)'
        } else {
            if (-not (Test-Path -LiteralPath $WuPolicyPath)) { New-Item -Path $WuPolicyPath -Force | Out-Null }
            Set-ItemProperty -LiteralPath $WuPolicyPath -Name 'ExcludeWUDriversInQualityUpdate' -Value 1 -Type DWord
            Write-TaskStatus 'CHANGED' 'WindowsUpdate\ExcludeWUDriversInQualityUpdate' 'nastavene na 1 (vsetky WU driver aktualizacie vypnute)'
        }
    } else {
        if ($isBlocked) {
            Set-ItemProperty -LiteralPath $WuPolicyPath -Name 'ExcludeWUDriversInQualityUpdate' -Value 0 -Type DWord
            Write-TaskStatus 'CHANGED' 'WindowsUpdate\ExcludeWUDriversInQualityUpdate' 'vypnute (=0)'
        } else {
            Write-TaskStatus 'OK' 'WindowsUpdate\ExcludeWUDriversInQualityUpdate' 'nie je aktivne'
        }
    }
}

function Invoke-ExportBundle {
    param([string]$TargetDir)
    Write-Host "`n--- Export offline balika OEM ovladacov ---" -ForegroundColor Cyan
    if (Test-Path -LiteralPath $TargetDir) {
        Write-Host ("  Cistim stary balik v {0} ..." -f $TargetDir) -ForegroundColor Gray
        Remove-Item -LiteralPath $TargetDir -Recurse -Force
    }
    New-Item -ItemType Directory -Force $TargetDir | Out-Null

    Write-Host ("  Spustam pnputil /export-driver * `"{0}`" ..." -f $TargetDir) -ForegroundColor Cyan
    $pnpOut = & pnputil.exe /export-driver * "$TargetDir" 2>&1
    if ($LASTEXITCODE -ne 0) {
        throw ("pnputil /export-driver zlyhal (exit={0}): {1}" -f $LASTEXITCODE, ($pnpOut | Out-String))
    }

    $infs = @(Get-ChildItem -LiteralPath $TargetDir -Filter '*.inf' -Recurse -ErrorAction SilentlyContinue)
    $manifest = New-Object System.Text.StringBuilder
    [void]$manifest.AppendLine(("MacBookPro11,5 Offline Driver Bundle | {0}" -f (Get-Date -Format o)))
    [void]$manifest.AppendLine(("Total INF packages: {0}" -f $infs.Count))
    [void]$manifest.AppendLine("")
    [void]$manifest.AppendLine("=== DISPLAY CLASS DRIVERS AT EXPORT TIME ===")
    $gpu = Get-GpuDisplayState
    foreach ($d in $gpu.ClassDrivers) {
        [void]$manifest.AppendLine(("  {0} | Ver={1} | Provider={2} | Inf={3}" -f $d.Desc, $d.Ver, $d.Provider, $d.Inf))
    }
    [void]$manifest.AppendLine("")
    [void]$manifest.AppendLine("=== EXPORTED INFS ===")
    foreach ($inf in $infs) {
        [void]$manifest.AppendLine("  $($inf.FullName.Substring($TargetDir.Length).TrimStart('\'))")
    }
    $manifestPath = Join-Path $TargetDir 'manifest.txt'
    [System.IO.File]::WriteAllText($manifestPath, $manifest.ToString(), [System.Text.Encoding]::UTF8)
    Write-TaskStatus 'CHANGED' 'Offline driver bundle export' ("{0} balikov -> {1}" -f $infs.Count, $TargetDir)
}

function Invoke-ComplianceAudit {
    param([string]$TargetBundleDir)
    Write-Host "`n=== AUDIT STAVU MacBookPro11,5 (Ansible-style Check) ===" -ForegroundColor Cyan

    # 1. GPU ovladace
    $gpu = Get-GpuDisplayState
    $intelCls = $gpu.ClassDrivers | Where-Object { $_.MatchId -match '8086&dev_0d26' } | Select-Object -First 1
    if ($gpu.IntelPnp -and $gpu.IntelPnp.Status -eq 'OK' -and $intelCls -and $intelCls.Ver -eq '20.19.15.5171') {
        Write-TaskStatus 'OK' 'Intel Iris Pro 5200 (0D26)' ("OK, ovladac {0}" -f $intelCls.Ver)
    } elseif ($gpu.IntelPnp -and $gpu.IntelPnp.Status -eq 'OK' -and $intelCls) {
        Write-TaskStatus 'WARN' 'Intel Iris Pro 5200 (0D26)' ("OK, ina verzia ovladaca: {0} (overena je 20.19.15.5171)" -f $intelCls.Ver)
    } else {
        $st = if ($gpu.IntelPnp) { "$($gpu.IntelPnp.Status)/$($gpu.IntelPnp.Problem)" } else { 'nedetekovana (skryta bez AppleSetOs / Hybrid bootu)' }
        Write-TaskStatus 'DRIFT' 'Intel Iris Pro 5200 (0D26)' $st
    }

    $amdCls = $gpu.ClassDrivers | Where-Object { $_.MatchId -match '1002&dev_6821' } | Select-Object -First 1
    if ($gpu.AmdPnp -and $gpu.AmdPnp.Status -eq 'OK' -and $amdCls -and $amdCls.Provider -notmatch 'Microsoft') {
        Write-TaskStatus 'OK' 'AMD Radeon R9 M370X (6821)' ("OK, ovladac {0} ({1})" -f $amdCls.Ver, $amdCls.Provider)
    } elseif ($gpu.AmdPnp -and $gpu.AmdPnp.Status -eq 'Unknown' -and $amdCls) {
        Write-TaskStatus 'WARN' 'AMD Radeon R9 M370X (6821)' ("Mode 2 Intel-Only (dGPU vypnuta cez GMUX), nainstalovany ovladac {0}" -f $amdCls.Ver)
    } else {
        $st = if ($gpu.AmdPnp) { "$($gpu.AmdPnp.Status)/$($gpu.AmdPnp.Problem)" } else { 'nedetekovana' }
        Write-TaskStatus 'DRIFT' 'AMD Radeon R9 M370X (6821)' $st
    }

    # 2. Boot Camp 6.0.6136 & klavesnica
    $bcReg = Get-ItemProperty 'HKLM:\SOFTWARE\Apple Inc.\Boot Camp' -ErrorAction SilentlyContinue
    if ($bcReg -and [string]$bcReg.'Build Version' -eq '6136') {
        Write-TaskStatus 'OK' 'Boot Camp Manager' 'Build 6136 nainstalovany'
    } else {
        Write-TaskStatus 'DRIFT' 'Boot Camp Manager' 'Build 6136 chyba'
    }

    $keyMgr = Get-Service KeyManager -ErrorAction SilentlyContinue
    $keyMagicSys = 'C:\Windows\System32\drivers\KeyMagic.sys'
    $kmVer = if (Test-Path -LiteralPath $keyMagicSys) { (Get-Item -LiteralPath $keyMagicSys).VersionInfo.ProductVersion } else { 'chyba' }
    if (-not $keyMgr -and $kmVer -like '6.0.*') {
        Write-TaskStatus 'OK' 'Klavesnica Boot Camp (KeyMagic/KeyAgent)' ("zhodna verzia {0}, ziadny KeyManager konflikt" -f $kmVer)
    } else {
        Write-TaskStatus 'DRIFT' 'Klavesnica Boot Camp (KeyMagic/KeyAgent)' ("KeyMagic={0}, KeyManager={1}" -f $kmVer, $(if ($keyMgr) { 'prítomny' } else { 'nie' }))
    }

    # 3. Fast Startup & hidserv
    $pwr = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' -ErrorAction SilentlyContinue
    if ($pwr -and $pwr.HiberbootEnabled -eq 0) {
        Write-TaskStatus 'OK' 'Fast Startup (HiberbootEnabled)' 'vypnuty (=0)'
    } else {
        Write-TaskStatus 'DRIFT' 'Fast Startup (HiberbootEnabled)' ("zapnuty (={0})" -f $(if ($pwr) { $pwr.HiberbootEnabled } else { 'nezname' }))
    }

    $hidSvc = Get-Service hidserv -ErrorAction SilentlyContinue
    if ($hidSvc -and $hidSvc.Status -eq 'Running' -and $hidSvc.StartType -eq 'Automatic') {
        Write-TaskStatus 'OK' 'HID Audio/Media sluzba (hidserv)' 'Running + Automatic'
    } else {
        Write-TaskStatus 'DRIFT' 'HID Audio/Media sluzba (hidserv)' ("Status={0}, StartType={1}" -f $hidSvc.Status, $hidSvc.StartType)
    }

    # 4. Zamok GPU proti Windows Update
    $comp = Get-LockCompliance
    if ($comp.AllGpuLocked) {
        Write-TaskStatus 'OK' 'Zamok Windows Update (Intel 0D26 + AMD 6821)' ("aktivny ({0}/{0} HWID zamknutych)" -f $comp.TotalGpuIds)
    } else {
        Write-TaskStatus 'DRIFT' 'Zamok Windows Update (Intel 0D26 + AMD 6821)' ("nekompletny ({0}/{1} HWID, Enabled={2})" -f $comp.LockedCount, $comp.TotalGpuIds, $comp.Enabled)
    }
    if ($comp.WuDriversBlock) {
        Write-TaskStatus 'OK' 'Globalny blok WU driverov (ExcludeWUDriversInQualityUpdate)' 'aktivny (=1)'
    } else {
        Write-TaskStatus 'OK' 'Globalny blok WU driverov (ExcludeWUDriversInQualityUpdate)' 'neaktivny (blokovane su cisto GPU)'
    }

    # 5. Offline driver bundle
    if (Test-Path -LiteralPath $TargetBundleDir) {
        $cnt = @(Get-ChildItem -LiteralPath $TargetBundleDir -Filter '*.inf' -Recurse -ErrorAction SilentlyContinue).Count
        if ($cnt -gt 0) {
            Write-TaskStatus 'OK' 'Offline Driver Bundle' ("{0} INF balikov v {1}" -f $cnt, $TargetBundleDir)
        } else {
            Write-TaskStatus 'WARN' 'Offline Driver Bundle' ("priecinok existuje bez INF: {0}" -f $TargetBundleDir)
        }
    } else {
        Write-TaskStatus 'WARN' 'Offline Driver Bundle' ("nenajdeny v {0} (spusti -ExportDriverBundle)" -f $TargetBundleDir)
    }
}

function Invoke-ApplyAll {
    param([string]$TargetBundleDir)
    Write-Host "`n=== PROVISIONING MacBookPro11,5 Windows 11 (Idempotentny Runbook) ===" -ForegroundColor Cyan

    # [1] Docasne odomknutie zamku GPU pred instalaciou/obnovou ovladacov
    [void](Invoke-UnlockGpuUpdates -QuietIfAlreadyUnlocked $true)

    # [2] Fast Startup OFF (aby sa neprenasal rozbity stav GPU po vypnuti) + hidserv Automatic
    $pwrPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power'
    $pwr = Get-ItemProperty -LiteralPath $pwrPath -ErrorAction SilentlyContinue
    if ($pwr -and $pwr.HiberbootEnabled -eq 0) {
        Write-TaskStatus 'OK' 'Fast Startup (HiberbootEnabled=0)' 'uz vypnuty'
    } else {
        Set-ItemProperty -LiteralPath $pwrPath -Name 'HiberbootEnabled' -Value 0 -Type DWord
        Write-TaskStatus 'CHANGED' 'Fast Startup (HiberbootEnabled=0)' 'vypnuty'
    }

    $hidSvc = Get-Service hidserv -ErrorAction SilentlyContinue
    if ($hidSvc) {
        if ($hidSvc.StartType -ne 'Automatic' -or $hidSvc.Status -ne 'Running') {
            Set-Service -Name hidserv -StartupType Automatic
            Start-Service -Name hidserv -ErrorAction SilentlyContinue
            Write-TaskStatus 'CHANGED' 'Sluzba hidserv' 'nastavena na Automatic + Running'
        } else {
            Write-TaskStatus 'OK' 'Sluzba hidserv' 'uz bezi (Automatic)'
        }
    }

    # [3] Obnova offline OEM driver bundle (ak existuje) alebo kontrola/instalacia Intel 0D26
    if (Test-Path -LiteralPath $TargetBundleDir) {
        $infs = @(Get-ChildItem -LiteralPath $TargetBundleDir -Filter '*.inf' -Recurse -ErrorAction SilentlyContinue)
        if ($infs.Count -gt 0) {
            Write-Host ("  Obnovujem {0} INF balikov z offline zalohy ({1})..." -f $infs.Count, $TargetBundleDir) -ForegroundColor Cyan
            $installed = 0
            $skipped = 0
            foreach ($inf in $infs) {
                $isBadKbd = Select-String -LiteralPath $inf.FullName -Pattern 'KeyManager\.sys|6\.1\.8086' -Quiet -ErrorAction SilentlyContinue
                if ($isBadKbd) {
                    $skipped++
                    continue
                }
                & pnputil.exe /add-driver "$($inf.FullName)" /install | Out-Null
                $installed++
            }
            Write-TaskStatus 'CHANGED' 'Offline Driver Bundle' ("spracovanych {0} INF (preskocenych {1} KeyManager/6.1)" -f $installed, $skipped)
        }
    }

    $gpu = Get-GpuDisplayState
    $intelCls = $gpu.ClassDrivers | Where-Object { $_.MatchId -match '8086&dev_0d26' } | Select-Object -First 1
    $needIntel = (-not $gpu.IntelPnp) -or ($gpu.IntelPnp.Status -ne 'OK') -or (-not $intelCls) -or ($intelCls.Provider -match 'Microsoft')
    if ($needIntel) {
        $intelInstaller = Join-Path $ScriptRoot 'Install-IntelIrisPro5200.ps1'
        Write-Host '  Spustam Install-IntelIrisPro5200.ps1 -NoPause ...' -ForegroundColor Cyan
        & $intelInstaller -NoPause
        Write-TaskStatus 'CHANGED' 'Intel Iris Pro 5200 WHQL 20.19.15.5171' 'nainstalovany'
    } else {
        Write-TaskStatus 'OK' 'Intel Iris Pro 5200' ("uz nainstalovany ({0})" -f $intelCls.Ver)
    }

    # [4] Boot Camp Manager 6.0.6136 (bez GPU ovladacov) + oprava prip. KeyMagic 6.1 konfliktu
    $bcReg = Get-ItemProperty 'HKLM:\SOFTWARE\Apple Inc.\Boot Camp' -ErrorAction SilentlyContinue
    if (-not $bcReg -or [string]$bcReg.'Build Version' -ne '6136') {
        $bcInstaller = Join-Path $ScriptRoot 'Install-BootCampManagerOnly.ps1'
        Write-Host '  Spustam Install-BootCampManagerOnly.ps1 -NoPause ...' -ForegroundColor Cyan
        & $bcInstaller -NoPause
        Write-TaskStatus 'CHANGED' 'Boot Camp Manager 6.0.6136' 'nainstalovany bez zasahu do GPU'
    } else {
        Write-TaskStatus 'OK' 'Boot Camp Manager 6.0.6136' 'uz nainstalovany'
    }

    $keyMgr = Get-Service KeyManager -ErrorAction SilentlyContinue
    $keyMagicSvc = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Services\KeyMagic' -ErrorAction SilentlyContinue
    $keyMagicSys = 'C:\Windows\System32\drivers\KeyMagic.sys'
    $kmVer = if (Test-Path -LiteralPath $keyMagicSys) { (Get-Item -LiteralPath $keyMagicSys).VersionInfo.ProductVersion } else { '' }
    if ($keyMgr -or ($kmVer -and $kmVer -notlike '6.0.*')) {
        $badOwners = @()
        if ($keyMagicSvc -and $keyMagicSvc.Owners) { $badOwners += @($keyMagicSvc.Owners) }
        if ($keyMgr) {
            $kmgrReg = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Services\KeyManager' -ErrorAction SilentlyContinue
            if ($kmgrReg -and $kmgrReg.Owners) { $badOwners += @($kmgrReg.Owners) }
        }
        foreach ($oemInf in ($badOwners | Sort-Object -Unique)) {
            if ($oemInf -match '^oem\d+\.inf$') {
                Write-Host ("  Odstranujem nesurody Boot Camp ovladac {0} ..." -f $oemInf) -ForegroundColor Yellow
                & pnputil.exe /delete-driver $oemInf /uninstall /force | Out-Null
            }
        }
        $kbdExe = Get-ChildItem 'C:\Temp\BootCampMBP115' -Filter 'AppleKeyboardInstaller64.exe' -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($kbdExe) {
            Start-Process -FilePath $kbdExe.FullName -Wait
            Write-TaskStatus 'CHANGED' 'Klavesnica Boot Camp 6.0.6136' 'zladeny AppleKeyboardInstaller64.exe'
        } else {
            Write-TaskStatus 'WARN' 'Klavesnica Boot Camp 6.0.6136' 'odstraneny stary driver, preinstaluj cez Install-BootCampManagerOnly.ps1'
        }
    } else {
        Write-TaskStatus 'OK' 'Klavesnica Boot Camp 6.0.6136' ("zhodna ({0})" -f $kmVer)
    }

    # [5] Volitelne nasadenie rEFInd na interny SSD ESP
    if ($InstallInternalEsp) {
        $espInstaller = Join-Path $ScriptRoot 'Install-MBP115-InternalESP.ps1'
        Write-Host '  Spustam Install-MBP115-InternalESP.ps1 -SetDefault -NoPause ...' -ForegroundColor Cyan
        & $espInstaller -SetDefault -NoPause
        Write-TaskStatus 'CHANGED' 'Interny SSD rEFInd + loader' 'nainstalovane na ESP'
    }

    # [6] Zamknut GPU ovladace voci Windows Update
    Invoke-LockGpuUpdates
    if ($BlockAllWuDrivers) {
        Invoke-SetWuDriverPolicy -Block $true
    }
}

try {
    Write-Host '=================================================================' -ForegroundColor Cyan
    Write-Host ' MacBookPro11,5 - Provisioning & GPU Windows Update Guard' -ForegroundColor Cyan
    Write-Host '=================================================================' -ForegroundColor Cyan

    $resolvedBundle = Resolve-BundlePath -Requested $BundleDir

    if ($ExportDriverBundle) {
        Invoke-ExportBundle -TargetDir $resolvedBundle
    }
    if ($UnlockGpuUpdates -and -not $ApplyAll) {
        [void](Invoke-UnlockGpuUpdates)
        if ($BlockAllWuDrivers) {
            Invoke-SetWuDriverPolicy -Block $false
        }
    }
    if ($LockGpuUpdates -and -not $ApplyAll) {
        Invoke-LockGpuUpdates
        if ($BlockAllWuDrivers) {
            Invoke-SetWuDriverPolicy -Block $true
        }
    }
    if ($BlockAllWuDrivers -and -not ($LockGpuUpdates -or $UnlockGpuUpdates -or $ApplyAll)) {
        Invoke-SetWuDriverPolicy -Block $true
    }
    if ($ApplyAll) {
        Invoke-ApplyAll -TargetBundleDir $resolvedBundle
    }

    Invoke-ComplianceAudit -TargetBundleDir $resolvedBundle

    Write-Host "`n-----------------------------------------------------------------" -ForegroundColor Gray
    Write-Host (" SUMAR: OK={0} | CHANGED={1} | WARN={2} | DRIFT={3}" -f $Stats.Ok, $Stats.Changed, $Stats.Warn, $Stats.Drift) -ForegroundColor Cyan
    if ($ShowUsageAfter) {
        Write-Host "`nRychle prikazy:" -ForegroundColor Yellow
        Write-Host '  1) Exportovat vsetky aktualne funkcne ovladace na USB (teraz):' -ForegroundColor Gray
        Write-Host '     powershell -ExecutionPolicy Bypass -File .\mbp115\scripts\Setup-MBP115-Windows11.ps1 -ExportDriverBundle' -ForegroundColor White
        Write-Host '  2) Zamknut Intel & AMD ovladace proti Windows Update (teraz):' -ForegroundColor Gray
        Write-Host '     powershell -ExecutionPolicy Bypass -File .\mbp115\scripts\Setup-MBP115-Windows11.ps1 -LockGpuUpdates' -ForegroundColor White
        Write-Host '  3) Na cistom Windows 11 v buducnosti obnovit vsetko naraz:' -ForegroundColor Gray
        Write-Host '     powershell -ExecutionPolicy Bypass -File .\mbp115\scripts\Setup-MBP115-Windows11.ps1 -ApplyAll' -ForegroundColor White
        Write-Host '  4) Docasne odomknut GPU aktualizacie:' -ForegroundColor Gray
        Write-Host '     powershell -ExecutionPolicy Bypass -File .\mbp115\scripts\Setup-MBP115-Windows11.ps1 -UnlockGpuUpdates' -ForegroundColor White
    }
    Write-Host '=================================================================' -ForegroundColor Green
} catch {
    Write-Host ("`nCHYBA: {0}" -f $_.Exception.Message) -ForegroundColor Red
}

if (-not $NoPause) {
    Pause
}
