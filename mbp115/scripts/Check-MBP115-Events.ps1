<#
.SYNOPSIS
    Read-only diagnostika nedavnych udalosti Windows (System Event Log, WATCHDOG/Minidump/WER,
    stav GPU, WSL/Python a REFIND_USB) pre MacBookPro11,5. Nic nemeni a nerestartuje.
#>
[CmdletBinding()]
param(
    [switch]$NoPause
)

$ErrorActionPreference = 'Continue'

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host 'Pozadujem opravnenia Spravcu (UAC)...' -ForegroundColor Yellow
    $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"")
    if ($NoPause) { $argList += '-NoPause' }
    Start-Process -FilePath 'powershell.exe' -ArgumentList $argList -Verb RunAs
    exit 0
}

$Mbp115Root = Split-Path -Parent $PSScriptRoot
$DiagRoot   = Join-Path $Mbp115Root 'diag'
$OutFile    = Join-Path $DiagRoot 'recent_events.txt'
New-Item -ItemType Directory -Force $DiagRoot | Out-Null

$sb = New-Object System.Text.StringBuilder
[void]$sb.AppendLine(("=== MacBookPro11,5 RECENT EVENTS & STATUS | {0} ===" -f (Get-Date -Format o)))

[void]$sb.AppendLine("`n=== DISPLAY PNP & WIN32_VIDEOCONTROLLER ===")
[void]$sb.AppendLine((Get-PnpDevice -Class Display -ErrorAction SilentlyContinue | Select-Object Status, Problem, ProblemCode, FriendlyName, InstanceId | Format-Table -AutoSize | Out-String).TrimEnd())
try {
    [void]$sb.AppendLine((Get-CimInstance Win32_VideoController | Select-Object Name, PNPDeviceID, Status, ConfigManagerErrorCode, DriverVersion, VideoModeDescription | Format-List | Out-String).TrimEnd())
} catch {
    [void]$sb.AppendLine(("Win32_VideoController error: {0}" -f $_.Exception.Message))
}

[void]$sb.AppendLine("`n=== FAST STARTUP & DISPLAY TOPOLOGY ===")
try {
    $pwrReg = Get-ItemProperty -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' -ErrorAction Stop
    [void]$sb.AppendLine(("HiberbootEnabled = {0}" -f $pwrReg.HiberbootEnabled))
} catch {
    [void]$sb.AppendLine(("HiberbootEnabled error: {0}" -f $_.Exception.Message))
}
[void]$sb.AppendLine((Get-PnpDevice -Class Monitor -ErrorAction SilentlyContinue | Select-Object Status, Problem, ProblemCode, FriendlyName, InstanceId | Format-Table -AutoSize | Out-String).TrimEnd())

[void]$sb.AppendLine("`n=== UEFI NVRAM PROBE (SeSystemEnvironmentPrivilege) ===")
try {
    $nvramCs = @'
using System;
using System.Runtime.InteropServices;

public static class UefiNvramProbe {
    [StructLayout(LayoutKind.Sequential, Pack = 1)]
    private struct LUID {
        public uint LowPart;
        public int HighPart;
    }

    [StructLayout(LayoutKind.Sequential, Pack = 1)]
    private struct LUID_AND_ATTRIBUTES {
        public LUID Luid;
        public uint Attributes;
    }

    [StructLayout(LayoutKind.Sequential, Pack = 1)]
    private struct TOKEN_PRIVILEGES {
        public uint PrivilegeCount;
        public LUID_AND_ATTRIBUTES Privileges;
    }

    [DllImport("advapi32.dll", SetLastError = true)]
    private static extern bool OpenProcessToken(IntPtr ProcessHandle, uint DesiredAccess, out IntPtr TokenHandle);

    [DllImport("advapi32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    private static extern bool LookupPrivilegeValue(string lpSystemName, string lpName, out LUID lpLuid);

    [DllImport("advapi32.dll", SetLastError = true)]
    private static extern bool AdjustTokenPrivileges(IntPtr TokenHandle, bool DisableAllPrivileges,
        ref TOKEN_PRIVILEGES NewState, uint BufferLength, IntPtr PreviousState, IntPtr ReturnLength);

    [DllImport("kernel32.dll", SetLastError = true)]
    private static extern IntPtr GetCurrentProcess();

    [DllImport("kernel32.dll", SetLastError = true)]
    private static extern bool CloseHandle(IntPtr hObject);

    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    private static extern uint GetFirmwareEnvironmentVariableExW(string lpName, string lpGuid,
        byte[] pBuffer, uint nSize, out uint pdwAttributes);

    public static int EnablePrivilege() {
        IntPtr hToken;
        if (!OpenProcessToken(GetCurrentProcess(), 0x0028u, out hToken)) {
            return Marshal.GetLastWin32Error();
        }
        try {
            LUID luid;
            if (!LookupPrivilegeValue(null, "SeSystemEnvironmentPrivilege", out luid)) {
                return Marshal.GetLastWin32Error();
            }
            TOKEN_PRIVILEGES tp = new TOKEN_PRIVILEGES();
            tp.PrivilegeCount = 1u;
            tp.Privileges.Luid = luid;
            tp.Privileges.Attributes = 0x00000002u;
            AdjustTokenPrivileges(hToken, false, ref tp, 0u, IntPtr.Zero, IntPtr.Zero);
            return Marshal.GetLastWin32Error();
        } finally {
            CloseHandle(hToken);
        }
    }

    public static string ReadVar(string name, string guid) {
        byte[] buf = new byte[256];
        uint attr = 0u;
        uint len = GetFirmwareEnvironmentVariableExW(name, guid, buf, (uint)buf.Length, out attr);
        int err = Marshal.GetLastWin32Error();
        if (len == 0u) {
            return string.Format("ERR win32={0} (0x{0:X}) attr=0x{1:X8}", err, attr);
        }
        byte[] slice = new byte[len];
        Array.Copy(buf, slice, len);
        return string.Format("OK len={0} attr=0x{1:X8} hex={2}", len, attr, BitConverter.ToString(slice));
    }
}
'@
    if (-not ([System.Management.Automation.PSTypeName]'UefiNvramProbe').Type) {
        Add-Type -TypeDefinition $nvramCs -Language CSharp
    }
    $privErr = [UefiNvramProbe]::EnablePrivilege()
    [void]$sb.AppendLine(("Enable SeSystemEnvironmentPrivilege: err={0} (0 = ERROR_SUCCESS)" -f $privErr))
    $probes = @(
        @{ Name = 'BootCurrent';       Guid = '{8be4df61-93ca-11d2-aa0d-00e098032b8c}' },
        @{ Name = 'csr-active-config'; Guid = '{7c436110-ab2a-4bbb-a880-fe41995c9f82}' },
        @{ Name = 'prev-lang:kbd';     Guid = '{7c436110-ab2a-4bbb-a880-fe41995c9f82}' },
        @{ Name = 'gpu-power-prefs';   Guid = '{fa4ce28d-b62f-4c99-9cc3-6815686e30f9}' },
        @{ Name = 'gpu-active';        Guid = '{fa4ce28d-b62f-4c99-9cc3-6815686e30f9}' }
    )
    foreach ($pr in $probes) {
        $res = [UefiNvramProbe]::ReadVar($pr.Name, $pr.Guid)
        [void]$sb.AppendLine(("  {0,-18} {1} -> {2}" -f $pr.Name, $pr.Guid, $res))
    }
} catch {
    [void]$sb.AppendLine(("NVRAM probe error: {0}" -f $_.Exception.Message))
}

[void]$sb.AppendLine("`n=== SYSTEM EVENT LOG (LAST 2 HOURS: GPU / POWER / ERRORS / UPDATE) ===")
$since = (Get-Date).AddHours(-2)
$provPattern = 'Display|dxgkrnl|amdkmdag|amduw|igfx|igdkmd|BasicDisplay|Kernel-Power|BugCheck|WER|WindowsUpdate|Servicing|TPM|PCI|EventLog|Kernel-PnP|Kernel-Boot|UserModeDriver|DriverFrameworks|Monitor|Power-Troubleshooter'
try {
    $evts = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; StartTime = $since } -ErrorAction Stop | Where-Object {
        $_.Level -le 2 -or $_.ProviderName -match $provPattern
    } | Select-Object -First 200)
    foreach ($e in $evts) {
        $msg = ($e.Message -replace "`r|`n", ' ') -replace '\s+', ' '
        if ($msg.Length -gt 240) { $msg = $msg.Substring(0, 240) + '...' }
        [void]$sb.AppendLine(("{0} | ID={1,-5} | Lvl={2} | {3,-32} | {4}" -f $e.TimeCreated.ToString('HH:mm:ss'), $e.Id, $e.LevelDisplayName, $e.ProviderName, $msg))
    }
} catch {
    [void]$sb.AppendLine(("Get-WinEvent error: {0}" -f $_.Exception.Message))
}

[void]$sb.AppendLine("`n=== CRASH DUMPS & WER REPORTS ===")
$dumpCopyDir = Join-Path $DiagRoot 'dumps_setos_blackscreen'
$lkr = @(Get-ChildItem -LiteralPath 'C:\Windows\LiveKernelReports' -Recurse -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending)
[void]$sb.AppendLine("LiveKernelReports:")
if ($lkr.Count -eq 0) {
    [void]$sb.AppendLine("  (none)")
} else {
    foreach ($f in $lkr) {
        [void]$sb.AppendLine(("  {0} | {1} B | {2}" -f $f.FullName, $f.Length, $f.LastWriteTime))
    }
    $newestWd = $lkr | Where-Object { $_.Name -like 'WATCHDOG-*.dmp' } | Select-Object -First 1
    if ($newestWd) {
        New-Item -ItemType Directory -Force $dumpCopyDir | Out-Null
        Copy-Item -LiteralPath $newestWd.FullName -Destination (Join-Path $dumpCopyDir $newestWd.Name) -Force
    }
}

$mini = @(Get-ChildItem -LiteralPath 'C:\Windows\Minidump' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending)
[void]$sb.AppendLine("Minidump:")
if ($mini.Count -eq 0) {
    [void]$sb.AppendLine("  (none)")
} else {
    foreach ($f in $mini) {
        [void]$sb.AppendLine(("  {0} | {1} B | {2}" -f $f.FullName, $f.Length, $f.LastWriteTime))
    }
}

$werList = @(Get-ChildItem -LiteralPath 'C:\ProgramData\Microsoft\Windows\WER\ReportQueue' -Directory -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -ge $since } | Sort-Object LastWriteTime -Descending)
[void]$sb.AppendLine("WER ReportQueue (last 4h):")
if ($werList.Count -eq 0) {
    [void]$sb.AppendLine("  (none)")
} else {
    foreach ($w in $werList) {
        [void]$sb.AppendLine(("  {0} | {1}" -f $w.Name, $w.LastWriteTime))
        $rwer = Join-Path $w.FullName 'Report.wer'
        if ((Test-Path -LiteralPath $rwer) -and $w.Name -match '1b0|141|117|Display|Kernel') {
            New-Item -ItemType Directory -Force $dumpCopyDir | Out-Null
            Copy-Item -LiteralPath $rwer -Destination (Join-Path $dumpCopyDir ("{0}_Report.wer" -f $w.Name)) -Force
        }
    }
}

[void]$sb.AppendLine("`n=== TOOLCHAIN (WSL & PYTHON) ===")
[void]$sb.AppendLine(((& wsl.exe --status 2>&1) | Out-String).TrimEnd())
[void]$sb.AppendLine(((& wsl.exe --list --verbose 2>&1) | Out-String).TrimEnd())
$pyOut = try { (& python.exe --version 2>&1) | Out-String } catch { $_.Exception.Message }
[void]$sb.AppendLine(("Python: {0}" -f $pyOut.Trim()))

[void]$sb.AppendLine("`n=== REFIND_USB DRIVE ===")
$usbVol = Get-Volume -ErrorAction SilentlyContinue | Where-Object { $_.FileSystemLabel -eq 'REFIND_USB' -or $_.DriveType -eq 'Removable' }
[void]$sb.AppendLine(($usbVol | Select-Object DriveLetter, FileSystemLabel, FileSystemType, DriveType, @{N='SizeGB';E={[math]::Round($_.Size/1GB,2)}} | Format-Table -AutoSize | Out-String).TrimEnd())
foreach ($v in $usbVol) {
    if ($v.DriveLetter) {
        $eb = ("{0}:\EFI\BOOT" -f $v.DriveLetter)
        if (Test-Path -LiteralPath $eb) {
            [void]$sb.AppendLine(("Listing {0}:" -f $eb))
            [void]$sb.AppendLine((Get-ChildItem -LiteralPath $eb | Select-Object Mode, Name, Length | Format-Table -AutoSize | Out-String).TrimEnd())
        }
        $m2log = ("{0}:\EFI\tools\mbp115_m2.log" -f $v.DriveLetter)
        if (Test-Path -LiteralPath $m2log) {
            [void]$sb.AppendLine(("Contents of {0}:" -f $m2log))
            [void]$sb.AppendLine(([System.IO.File]::ReadAllText($m2log)).TrimEnd())
        }
    }
}

[System.IO.File]::WriteAllText($OutFile, ($sb.ToString() -replace "`0", ''), [System.Text.Encoding]::UTF8)

Write-Host '=================================================================' -ForegroundColor Green
Write-Host (" HOTOVO! Zaznam ulozeny do: {0}" -f $OutFile) -ForegroundColor Green
Write-Host (" LiveKernelReports: {0} suborov | Minidump: {1} suborov | WER(4h): {2}" -f $lkr.Count, $mini.Count, $werList.Count) -ForegroundColor Cyan
Write-Host '=================================================================' -ForegroundColor Green

if (-not $NoPause) {
    Pause
}
