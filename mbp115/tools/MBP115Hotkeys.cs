using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Management;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
using System.Windows.Forms;
using Microsoft.Win32;

namespace MBP115HotkeysApp {
    internal static class Native {
        public const int WM_INPUT = 0x00FF;
        public const int WM_KEYDOWN = 0x0100;
        public const int WM_HOTKEY = 0x0312;

        public const uint RIM_TYPEMOUSE = 0;
        public const uint RIM_TYPEKEYBOARD = 1;
        public const uint RIM_TYPEHID = 2;

        public const uint RID_INPUT = 0x10000003;
        public const uint RIDI_DEVICENAME = 0x20000007;
        public const uint RIDI_DEVICEINFO = 0x2000000B;

        public const uint RIDEV_INPUTSINK = 0x00000100;
        public const ushort RI_KEY_BREAK = 0x0001;

        public const uint INPUT_KEYBOARD = 1;
        public const uint KEYEVENTF_KEYUP = 0x0002;
        public const uint KEYEVENTF_EXTENDEDKEY = 0x0001;

        public const ushort VK_VOLUME_MUTE = 0xAD;
        public const ushort VK_VOLUME_DOWN = 0xAE;
        public const ushort VK_VOLUME_UP = 0xAF;
        public const ushort VK_MEDIA_NEXT_TRACK = 0xB0;
        public const ushort VK_MEDIA_PREV_TRACK = 0xB1;
        public const ushort VK_MEDIA_PLAY_PAUSE = 0xB3;

        [StructLayout(LayoutKind.Sequential)]
        public struct RAWINPUTDEVICELIST {
            public IntPtr hDevice;
            public uint dwType;
        }

        [StructLayout(LayoutKind.Explicit, Size = 32)]
        public struct RID_DEVICE_INFO {
            [FieldOffset(0)] public uint cbSize;
            [FieldOffset(4)] public uint dwType;
            // RIM_TYPEHID (starts at offset 8)
            [FieldOffset(8)] public uint dwVendorId;
            [FieldOffset(12)] public uint dwProductId;
            [FieldOffset(16)] public uint dwVersionNumber;
            [FieldOffset(20)] public ushort usUsagePage;
            [FieldOffset(22)] public ushort usUsage;
        }

        [StructLayout(LayoutKind.Sequential)]
        public struct RAWINPUTDEVICE {
            public ushort usUsagePage;
            public ushort usUsage;
            public uint dwFlags;
            public IntPtr hwndTarget;
        }

        [StructLayout(LayoutKind.Sequential)]
        public struct RAWINPUTHEADER {
            public uint dwType;
            public uint dwSize;
            public IntPtr hDevice;
            public IntPtr wParam;
        }

        [StructLayout(LayoutKind.Sequential)]
        public struct RAWKEYBOARD {
            public ushort MakeCode;
            public ushort Flags;
            public ushort Reserved;
            public ushort VKey;
            public uint Message;
            public uint ExtraInformation;
        }

        [StructLayout(LayoutKind.Explicit, Size = 40)]
        public struct INPUT {
            [FieldOffset(0)] public uint type;
            // KEYBDINPUT starts at offset 8 on x64
            [FieldOffset(8)] public ushort wVk;
            [FieldOffset(10)] public ushort wScan;
            [FieldOffset(12)] public uint dwFlags;
            [FieldOffset(16)] public uint time;
            [FieldOffset(24)] public IntPtr dwExtraInfo;
        }

        [DllImport("user32.dll", SetLastError = true)]
        public static extern uint GetRawInputDeviceList(
            [Out] RAWINPUTDEVICELIST[] pRawInputDeviceList,
            ref uint puiNumDevices,
            uint cbSize);

        [DllImport("user32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
        public static extern uint GetRawInputDeviceInfoW(
            IntPtr hDevice,
            uint uiCommand,
            IntPtr pData,
            ref uint pcbSize);

        [DllImport("user32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
        public static extern uint GetRawInputDeviceInfoW(
            IntPtr hDevice,
            uint uiCommand,
            ref RID_DEVICE_INFO pData,
            ref uint pcbSize);

        [DllImport("user32.dll", SetLastError = true)]
        public static extern bool RegisterRawInputDevices(
            [In] RAWINPUTDEVICE[] pRawInputDevices,
            uint uiNumDevices,
            uint cbSize);

        [DllImport("user32.dll", SetLastError = true)]
        public static extern uint GetRawInputData(
            IntPtr hRawInput,
            uint uiCommand,
            IntPtr pData,
            ref uint pcbSize,
            uint cbSizeHeader);

        [DllImport("user32.dll", SetLastError = true)]
        public static extern uint SendInput(uint nInputs, [In] INPUT[] pInputs, int cbSize);

        [DllImport("kernel32.dll", SetLastError = true)]
        public static extern bool AllocConsole();

        public static void TapVirtualKey(ushort vk, bool extended) {
            uint ext = extended ? KEYEVENTF_EXTENDEDKEY : 0u;
            INPUT[] inputs = new INPUT[2];
            inputs[0].type = INPUT_KEYBOARD;
            inputs[0].wVk = vk;
            inputs[0].dwFlags = ext;

            inputs[1].type = INPUT_KEYBOARD;
            inputs[1].wVk = vk;
            inputs[1].dwFlags = ext | KEYEVENTF_KEYUP;

            SendInput(2, inputs, Marshal.SizeOf(typeof(INPUT)));
        }
    }

    internal sealed class HidDeviceMeta {
        public IntPtr Handle;
        public uint Type;
        public uint Vid;
        public uint Pid;
        public ushort UsagePage;
        public ushort Usage;
        public string Name;
    }

    internal sealed class OsdForm : Form {
        private readonly System.Windows.Forms.Timer _hideTimer;
        private readonly Label _titleLabel;
        private readonly Panel _barBg;
        private readonly Panel _barFill;
        private int _pct;

        public OsdForm() {
            FormBorderStyle = FormBorderStyle.None;
            StartPosition = FormStartPosition.Manual;
            ShowInTaskbar = false;
            TopMost = true;
            BackColor = Color.FromArgb(28, 28, 30);
            Opacity = 0.90;
            Width = 240;
            Height = 58;

            _titleLabel = new Label();
            _titleLabel.ForeColor = Color.White;
            _titleLabel.Font = new Font("Segoe UI", 10f, FontStyle.Bold);
            _titleLabel.AutoSize = false;
            _titleLabel.Location = new Point(14, 8);
            _titleLabel.Size = new Size(212, 22);
            _titleLabel.TextAlign = ContentAlignment.MiddleLeft;
            Controls.Add(_titleLabel);

            _barBg = new Panel();
            _barBg.BackColor = Color.FromArgb(68, 68, 72);
            _barBg.Location = new Point(14, 35);
            _barBg.Size = new Size(212, 8);
            Controls.Add(_barBg);

            _barFill = new Panel();
            _barFill.BackColor = Color.White;
            _barFill.Location = new Point(0, 0);
            _barFill.Size = new Size(106, 8);
            _barBg.Controls.Add(_barFill);

            _hideTimer = new System.Windows.Forms.Timer();
            _hideTimer.Interval = 1100;
            _hideTimer.Tick += delegate {
                _hideTimer.Stop();
                Hide();
            };
        }

        protected override bool ShowWithoutActivation {
            get { return true; }
        }

        protected override CreateParams CreateParams {
            get {
                CreateParams cp = base.CreateParams;
                cp.ExStyle |= 0x08000000 | 0x00000080 | 0x00000008; // WS_EX_NOACTIVATE | WS_EX_TOOLWINDOW | WS_EX_TOPMOST
                return cp;
            }
        }

        public void ShowLevel(string title, int pct) {
            _pct = Math.Max(0, Math.Min(100, pct));
            _titleLabel.Text = title;
            _barFill.Width = (int)Math.Round((_barBg.Width * _pct) / 100.0);

            Screen scr = Screen.PrimaryScreen;
            Rectangle wa = scr.WorkingArea;
            Location = new Point(
                wa.Left + (wa.Width - Width) / 2,
                wa.Bottom - Height - 56);

            if (!Visible) {
                Show();
            }
            _hideTimer.Stop();
            _hideTimer.Start();
        }
    }

    internal sealed class RawListenerWindow : NativeWindow {
        private readonly Action<IntPtr> _onRawInput;

        public RawListenerWindow(Action<IntPtr> onRawInput) {
            _onRawInput = onRawInput;
            CreateParams cp = new CreateParams();
            cp.Caption = "MBP115HotkeysRawSink";
            cp.X = 0;
            cp.Y = 0;
            cp.Width = 0;
            cp.Height = 0;
            CreateHandle(cp);
        }

        protected override void WndProc(ref Message m) {
            if (m.Msg == Native.WM_INPUT && _onRawInput != null) {
                _onRawInput(m.LParam);
            }
            base.WndProc(ref m);
        }
    }

    internal static class BrightnessHelper {
        public static int GetBrightness() {
            try {
                using (ManagementObjectSearcher s = new ManagementObjectSearcher(@"root\WMI", "SELECT CurrentBrightness FROM WmiMonitorBrightness")) {
                    foreach (ManagementObject obj in s.Get()) {
                        return Convert.ToInt32(obj["CurrentBrightness"]);
                    }
                }
            } catch {
            }
            return -1;
        }

        public static int Adjust(int delta) {
            int cur = GetBrightness();
            if (cur < 0) return -1;
            int next = Math.Max(0, Math.Min(100, cur + delta));
            try {
                using (ManagementObjectSearcher s = new ManagementObjectSearcher(@"root\WMI", "SELECT InstanceName FROM WmiMonitorBrightnessMethods")) {
                    foreach (ManagementObject obj in s.Get()) {
                        obj.InvokeMethod("WmiSetBrightness", new object[] { (uint)0, (byte)next });
                        return next;
                    }
                }
            } catch {
            }
            return -1;
        }
    }

    internal sealed class HotkeyEngine {
        private const string RunKeyPath = @"Software\Microsoft\Windows\CurrentVersion\Run";
        private const string RunValueName = "MBP115Hotkeys";

        private readonly Dictionary<IntPtr, HidDeviceMeta> _devices = new Dictionary<IntPtr, HidDeviceMeta>();
        private readonly bool _probeMode;
        private readonly StreamWriter _probeLog;
        private readonly DateTime _probeStart = DateTime.UtcNow;
        private readonly OsdForm _osd;
        private readonly RawListenerWindow _sink;
        private readonly NotifyIcon _tray;
        private readonly ToolStripMenuItem _startupItem;
        private readonly System.Windows.Forms.Timer _probeTimeoutTimer;
        private DateTime _lastBrightnessTrigger = DateTime.MinValue;
        private DateTime _lastMediaTrigger = DateTime.MinValue;

        public HotkeyEngine(bool probeMode, string probeLogPath) {
            _probeMode = probeMode;
            if (_probeMode && !string.IsNullOrEmpty(probeLogPath)) {
                Directory.CreateDirectory(Path.GetDirectoryName(probeLogPath));
                _probeLog = new StreamWriter(probeLogPath, false, Encoding.UTF8);
                _probeLog.AutoFlush = true;
            }

            _sink = new RawListenerWindow(OnRawInput);
            EnumerateAndRegister();

            if (_probeMode) {
                _probeTimeoutTimer = new System.Windows.Forms.Timer();
                _probeTimeoutTimer.Interval = 30000;
                _probeTimeoutTimer.Tick += delegate {
                    LogProbe("Timeout 30s reached, exiting probe.");
                    Application.ExitThread();
                };
                _probeTimeoutTimer.Start();
            } else {
                _osd = new OsdForm();
                ContextMenuStrip menu = new ContextMenuStrip();
                ToolStripMenuItem hdr = new ToolStripMenuItem("MBP11,5 Hotkeys (F1/F2 Jas)");
                hdr.Enabled = false;
                menu.Items.Add(hdr);
                menu.Items.Add(new ToolStripSeparator());

                _startupItem = new ToolStripMenuItem("Spustat pri starte Windows");
                _startupItem.Checked = IsStartupEnabled();
                _startupItem.Click += delegate {
                    SetStartup(!_startupItem.Checked);
                    _startupItem.Checked = IsStartupEnabled();
                };
                menu.Items.Add(_startupItem);
                menu.Items.Add("Ukoncit", null, delegate { Application.ExitThread(); });

                _tray = new NotifyIcon();
                _tray.Text = "MBP11,5 Mac Hotkeys";
                _tray.Icon = SystemIcons.Application;
                _tray.ContextMenuStrip = menu;
                _tray.Visible = true;
            }
        }

        public void Shutdown() {
            if (_tray != null) {
                _tray.Visible = false;
                _tray.Dispose();
            }
            if (_osd != null) {
                _osd.Dispose();
            }
            if (_probeTimeoutTimer != null) {
                _probeTimeoutTimer.Stop();
                _probeTimeoutTimer.Dispose();
            }
            if (_sink != null && _sink.Handle != IntPtr.Zero) {
                _sink.DestroyHandle();
            }
            if (_probeLog != null) {
                _probeLog.Dispose();
            }
        }

        private void LogProbe(string msg) {
            string line = string.Format("[{0,6:F2}s] {1}", (DateTime.UtcNow - _probeStart).TotalSeconds, msg);
            if (_probeMode) {
                Console.WriteLine(line);
                if (_probeLog != null) {
                    _probeLog.WriteLine(line);
                }
            }
        }

        private void EnumerateAndRegister() {
            uint count = 0;
            uint listItemSize = (uint)Marshal.SizeOf(typeof(Native.RAWINPUTDEVICELIST));
            Native.GetRawInputDeviceList(null, ref count, listItemSize);
            if (count == 0) {
                LogProbe("GetRawInputDeviceList count=0");
                return;
            }

            Native.RAWINPUTDEVICELIST[] list = new Native.RAWINPUTDEVICELIST[count];
            uint got = Native.GetRawInputDeviceList(list, ref count, listItemSize);
            if (got == uint.MaxValue) {
                LogProbe("GetRawInputDeviceList failed: err=" + Marshal.GetLastWin32Error());
                return;
            }

            List<Native.RAWINPUTDEVICE> regs = new List<Native.RAWINPUTDEVICE>();
            HashSet<uint> seenCollections = new HashSet<uint>();

            for (int i = 0; i < got; i++) {
                HidDeviceMeta meta = new HidDeviceMeta();
                meta.Handle = list[i].hDevice;
                meta.Type = list[i].dwType;
                meta.Name = ReadDeviceName(meta.Handle);

                if (meta.Type == Native.RIM_TYPEHID) {
                    Native.RID_DEVICE_INFO info = new Native.RID_DEVICE_INFO();
                    uint infoSize = (uint)Marshal.SizeOf(typeof(Native.RID_DEVICE_INFO));
                    info.cbSize = infoSize;
                    if (Native.GetRawInputDeviceInfoW(meta.Handle, Native.RIDI_DEVICEINFO, ref info, ref infoSize) != uint.MaxValue) {
                        meta.Vid = info.dwVendorId;
                        meta.Pid = info.dwProductId;
                        meta.UsagePage = info.usUsagePage;
                        meta.Usage = info.usUsage;
                    }
                    if (_probeMode || meta.Vid == 0x05ACu) {
                        LogProbe(string.Format("HID h=0x{0:X} VID={1:X4} PID={2:X4} UP=0x{3:X4} U=0x{4:X4} {5}",
                            meta.Handle.ToInt64(), meta.Vid, meta.Pid, meta.UsagePage, meta.Usage, meta.Name));
                    }
                    if (meta.Vid == 0x05ACu || meta.UsagePage == 0x000Cu || meta.UsagePage >= 0xFF00u) {
                        uint key = ((uint)meta.UsagePage << 16) | meta.Usage;
                        if (seenCollections.Add(key) && meta.UsagePage != 0) {
                            regs.Add(new Native.RAWINPUTDEVICE {
                                usUsagePage = meta.UsagePage,
                                usUsage = meta.Usage,
                                dwFlags = Native.RIDEV_INPUTSINK,
                                hwndTarget = _sink.Handle
                            });
                        }
                    }
                } else if (meta.Type == Native.RIM_TYPEKEYBOARD && _probeMode) {
                    LogProbe(string.Format("KBD h=0x{0:X} {1}", meta.Handle.ToInt64(), meta.Name));
                }

                _devices[meta.Handle] = meta;
            }

            // Also ensure standard Consumer Control (0x0C, 0x01) and Keyboard (0x01, 0x06 in probe)
            if (seenCollections.Add(0x000C0001u)) {
                regs.Add(new Native.RAWINPUTDEVICE {
                    usUsagePage = 0x000C,
                    usUsage = 0x0001,
                    dwFlags = Native.RIDEV_INPUTSINK,
                    hwndTarget = _sink.Handle
                });
            }
            if (_probeMode && seenCollections.Add(0x00010006u)) {
                regs.Add(new Native.RAWINPUTDEVICE {
                    usUsagePage = 0x0001,
                    usUsage = 0x0006,
                    dwFlags = Native.RIDEV_INPUTSINK,
                    hwndTarget = _sink.Handle
                });
            }

            if (regs.Count > 0) {
                bool ok = Native.RegisterRawInputDevices(regs.ToArray(), (uint)regs.Count, (uint)Marshal.SizeOf(typeof(Native.RAWINPUTDEVICE)));
                LogProbe(string.Format("RegisterRawInputDevices count={0} ok={1} err={2}",
                    regs.Count, ok, ok ? 0 : Marshal.GetLastWin32Error()));
            }
        }

        private static string ReadDeviceName(IntPtr hDevice) {
            uint chars = 0;
            Native.GetRawInputDeviceInfoW(hDevice, Native.RIDI_DEVICENAME, IntPtr.Zero, ref chars);
            if (chars == 0 || chars > 1024) return string.Empty;
            IntPtr mem = Marshal.AllocHGlobal((int)(chars * 2));
            try {
                uint res = Native.GetRawInputDeviceInfoW(hDevice, Native.RIDI_DEVICENAME, mem, ref chars);
                if (res == uint.MaxValue) return string.Empty;
                return Marshal.PtrToStringUni(mem) ?? string.Empty;
            } finally {
                Marshal.FreeHGlobal(mem);
            }
        }

        private void OnRawInput(IntPtr lParam) {
            uint size = 0;
            uint hdrSize = (uint)Marshal.SizeOf(typeof(Native.RAWINPUTHEADER));
            Native.GetRawInputData(lParam, Native.RID_INPUT, IntPtr.Zero, ref size, hdrSize);
            if (size < hdrSize || size > 4096) return;

            IntPtr buf = Marshal.AllocHGlobal((int)size);
            try {
                if (Native.GetRawInputData(lParam, Native.RID_INPUT, buf, ref size, hdrSize) == uint.MaxValue) {
                    return;
                }
                Native.RAWINPUTHEADER hdr = (Native.RAWINPUTHEADER)Marshal.PtrToStructure(buf, typeof(Native.RAWINPUTHEADER));
                HidDeviceMeta meta;
                _devices.TryGetValue(hdr.hDevice, out meta);

                if (hdr.dwType == Native.RIM_TYPEKEYBOARD) {
                    Native.RAWKEYBOARD kbd = (Native.RAWKEYBOARD)Marshal.PtrToStructure(IntPtr.Add(buf, (int)hdrSize), typeof(Native.RAWKEYBOARD));
                    bool isUp = (kbd.Flags & Native.RI_KEY_BREAK) != 0;
                    if (_probeMode) {
                        LogProbe(string.Format("[KBD] VKey=0x{0:X2} Make=0x{1:X4} Flags=0x{2:X2} Extra=0x{3:X8} ({4})",
                            kbd.VKey, kbd.MakeCode, kbd.Flags, kbd.ExtraInformation, isUp ? "UP" : "DOWN"));
                        if (!isUp && kbd.VKey == 0x1B) {
                            LogProbe("ESC pressed, finishing probe.");
                            Application.ExitThread();
                        }
                    }
                } else if (hdr.dwType == Native.RIM_TYPEHID && size >= hdrSize + 8) {
                    uint dwSizeHid = (uint)Marshal.ReadInt32(buf, (int)hdrSize);
                    uint dwCount = (uint)Marshal.ReadInt32(buf, (int)hdrSize + 4);
                    int payloadLen = (int)Math.Min(size - hdrSize - 8, dwSizeHid * dwCount);
                    if (payloadLen <= 0) return;

                    byte[] raw = new byte[payloadLen];
                    Marshal.Copy(IntPtr.Add(buf, (int)hdrSize + 8), raw, 0, payloadLen);

                    if (_probeMode) {
                        LogProbe(string.Format("[HID] VID={0:X4} PID={1:X4} UP=0x{2:X4} U=0x{3:X4} sz={4}x{5} bytes={6}",
                            meta != null ? meta.Vid : 0u,
                            meta != null ? meta.Pid : 0u,
                            meta != null ? meta.UsagePage : 0,
                            meta != null ? meta.Usage : 0,
                            dwSizeHid, dwCount, BitConverter.ToString(raw)));
                    } else {
                        HandleHidPacket(meta, raw, dwSizeHid, dwCount);
                    }
                }
            } finally {
                Marshal.FreeHGlobal(buf);
            }
        }

        private void HandleHidPacket(HidDeviceMeta meta, byte[] raw, uint dwSizeHid, uint dwCount) {
            if (meta == null) return;

            // Standard Consumer Control (UsagePage 0x0C): common 16-bit or 8-bit usage codes
            if (meta.UsagePage == 0x000Cu && dwSizeHid >= 2) {
                ushort usage = 0;
                if (dwSizeHid == 2) {
                    usage = (ushort)(raw[0] | (raw[1] << 8));
                } else if (dwSizeHid >= 3) {
                    usage = (ushort)(raw[1] | (raw[2] << 8));
                }
                if (usage == 0x006F) {
                    TriggerBrightness(6);
                    return;
                }
                if (usage == 0x0070) {
                    TriggerBrightness(-6);
                    return;
                }
            }

            // Placeholder for exact Apple 0xFF01 / KeyMagic reports after --probe captures them
            if (meta.Vid == 0x05ACu && dwCount > 0 && raw.Length >= 2) {
                // Will be populated from hotkey_probe.txt measurements
            }
        }

        private void TriggerBrightness(int delta) {
            DateTime now = DateTime.UtcNow;
            if ((now - _lastBrightnessTrigger).TotalMilliseconds < 65) return;
            _lastBrightnessTrigger = now;

            int next = BrightnessHelper.Adjust(delta);
            if (next >= 0 && _osd != null) {
                _osd.ShowLevel(string.Format("Jas displeja: {0} %", next), next);
            }
        }

        private void TriggerMedia(ushort vk) {
            DateTime now = DateTime.UtcNow;
            if ((now - _lastMediaTrigger).TotalMilliseconds < 80) return;
            _lastMediaTrigger = now;
            Native.TapVirtualKey(vk, true);
        }

        private static bool IsStartupEnabled() {
            try {
                using (RegistryKey k = Registry.CurrentUser.OpenSubKey(RunKeyPath, false)) {
                    return k != null && k.GetValue(RunValueName) != null;
                }
            } catch {
                return false;
            }
        }

        private static void SetStartup(bool enable) {
            try {
                using (RegistryKey k = Registry.CurrentUser.OpenSubKey(RunKeyPath, true)) {
                    if (k == null) return;
                    if (enable) {
                        k.SetValue(RunValueName, "\"" + Application.ExecutablePath + "\"");
                    } else {
                        k.DeleteValue(RunValueName, false);
                    }
                }
            } catch {
            }
        }
    }

    internal static class Program {
        [STAThread]
        private static void Main(string[] args) {
            bool probe = false;
            foreach (string a in args) {
                if (string.Equals(a, "--probe", StringComparison.OrdinalIgnoreCase)) {
                    probe = true;
                }
            }

            if (probe) {
                Native.AllocConsole();
                string exeDir = Path.GetDirectoryName(Application.ExecutablePath);
                string mbpDir = Path.GetDirectoryName(exeDir);
                string probePath = Path.Combine(Path.Combine(mbpDir, "diag"), "hotkey_probe.txt");

                Console.WriteLine("================================================================");
                Console.WriteLine(" MBP11,5 MacBook Hotkey RawInput Probe (30s alebo ESC)");
                Console.WriteLine("================================================================");
                Console.WriteLine("Stlac postupne horne Mac klavesy (kazdu 1x):");
                Console.WriteLine("  F1 (Jas-), F2 (Jas+), F5/F6, F7, F8, F9, F10, F11, F12");
                Console.WriteLine("  a skus aj Fn + F1 / Fn + F2. Ukonci klavesom ESC.");
                Console.WriteLine("Log sa uklada do: " + probePath);
                Console.WriteLine("----------------------------------------------------------------");

                HotkeyEngine engine = new HotkeyEngine(true, probePath);
                Application.Run();
                engine.Shutdown();
                return;
            }

            bool createdNew;
            using (Mutex mtx = new Mutex(true, @"Local\MBP115Hotkeys_Singleton", out createdNew)) {
                if (!createdNew) {
                    return;
                }
                Application.EnableVisualStyles();
                Application.SetCompatibleTextRenderingDefault(false);
                HotkeyEngine trayEngine = new HotkeyEngine(false, null);
                Application.Run();
                trayEngine.Shutdown();
            }
        }
    }
}
