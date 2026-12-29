# Registers SimplyBar's global shortcuts and prints one line per press.
# It rereads the bindings file when it changes, and exits when YASB does.
param([Parameter(Mandatory)][string]$Bindings)

Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;

public static class SimplyBarHotkeys {
    [StructLayout(LayoutKind.Sequential)] struct MSG { public IntPtr hwnd; public uint message; public UIntPtr wParam; public IntPtr lParam; public uint time; public int x, y; }
    [StructLayout(LayoutKind.Sequential)] struct RECT { public int left, top, right, bottom; }
    [StructLayout(LayoutKind.Sequential)] struct MONITORINFO { public int size; public RECT monitor, work; public uint flags; }
    [StructLayout(LayoutKind.Sequential)] struct PBI { public IntPtr r1, peb, r2, r3, id, parent; }

    [DllImport("user32.dll")] static extern bool RegisterHotKey(IntPtr hwnd, int id, uint mods, uint vk);
    [DllImport("user32.dll")] static extern bool UnregisterHotKey(IntPtr hwnd, int id);
    [DllImport("user32.dll")] static extern bool PeekMessage(out MSG msg, IntPtr hwnd, uint min, uint max, uint remove);
    [DllImport("user32.dll")] static extern uint MsgWaitForMultipleObjects(uint count, IntPtr[] handles, bool all, uint ms, uint mask);
    [DllImport("user32.dll")] static extern bool AllowSetForegroundWindow(int pid);
    [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] static extern IntPtr MonitorFromWindow(IntPtr hwnd, uint flags);
    [DllImport("user32.dll")] static extern bool GetMonitorInfo(IntPtr monitor, ref MONITORINFO info);
    [DllImport("user32.dll")] static extern bool SetProcessDpiAwarenessContext(IntPtr context);
    [DllImport("ntdll.dll")] static extern int NtQueryInformationProcess(IntPtr process, int kind, ref PBI info, int size, out int length);

    static readonly Dictionary<string, uint> Keys = new Dictionary<string, uint> {
        {"space",0x20},{"tab",0x09},{"enter",0x0D},{"return",0x0D},{"esc",0x1B},{"escape",0x1B},{"backspace",0x08},
        {"delete",0x2E},{"del",0x2E},{"insert",0x2D},{"ins",0x2D},{"home",0x24},{"end",0x23},{"pageup",0x21},{"pgup",0x21},
        {"pagedown",0x22},{"pgdn",0x22},{"left",0x25},{"up",0x26},{"right",0x27},{"down",0x28},{"pause",0x13},
        {"capslock",0x14},{"caps",0x14},{"numlock",0x90},{"scrolllock",0x91},{"printscreen",0x2C},{"prtsc",0x2C},
        {"multiply",0x6A},{"add",0x6B},{"subtract",0x6D},{"decimal",0x6E},{"divide",0x6F},{"semicolon",0xBA},
        {"equal",0xBB},{"equals",0xBB},{"comma",0xBC},{"minus",0xBD},{"period",0xBE},{"slash",0xBF},{"backquote",0xC0},
        {"grave",0xC0},{"bracketleft",0xDB},{"backslash",0xDC},{"bracketright",0xDD},{"quote",0xDE}
    };

    static bool Parse(string text, out uint mods, out uint vk) {
        mods = 0; vk = 0;
        foreach (var raw in text.ToLowerInvariant().Split('+')) {
            var p = raw.Trim();
            int n;
            if (p == "") continue;
            if (p == "alt") mods |= 1;
            else if (p == "ctrl" || p == "control") mods |= 2;
            else if (p == "shift") mods |= 4;
            else if (p == "win" || p == "windows" || p == "super" || p == "meta") mods |= 8;
            else if (vk != 0) return false;
            else if (Keys.ContainsKey(p)) vk = Keys[p];
            else if (p.Length == 1 && char.IsLetterOrDigit(p[0])) vk = char.ToUpperInvariant(p[0]);
            else if (p.StartsWith("f") && int.TryParse(p.Substring(1), out n) && n >= 1 && n <= 24) vk = (uint)(0x70 + n - 1);
            else if (p.StartsWith("numpad") && int.TryParse(p.Substring(6), out n) && n >= 0 && n <= 9) vk = (uint)(0x60 + n);
            else return false;
        }
        return vk != 0;
    }

    static void Say(string line) { Console.Out.WriteLine(line); Console.Out.Flush(); }

    public static void Run(string file) {
        SetProcessDpiAwarenessContext(new IntPtr(-4));   // real monitor coordinates
        var info = new PBI(); int length;
        Process yasb = null;
        IntPtr[] handles = new IntPtr[0];
        if (NtQueryInformationProcess(Process.GetCurrentProcess().Handle, 0, ref info, Marshal.SizeOf(info), out length) == 0 && info.parent != IntPtr.Zero) {
            try {
                yasb = Process.GetProcessById(info.parent.ToInt32());
                handles = new[] { yasb.Handle };
            } catch (Exception) {
                return; // Parent already exited or cannot be opened
            }
        }

        var registered = new Dictionary<int, List<string>>();
        string last = null, seen = null;
        DateTime lastWriteUtc = DateTime.MinValue;
        int tries = 0, wait = 0;
        bool failed = false;
        MSG msg;
        while (true) {
            string text = null;
            try {
                var mtime = File.GetLastWriteTimeUtc(file);
                if (mtime != lastWriteUtc || last == null) {
                    text = File.ReadAllText(file);
                    lastWriteUtc = mtime;
                }
            } catch (IOException) { }
            // A combination can stay held for a moment while YASB reloads, so try again a few times
            if (failed && tries < 3 && ++wait >= 20) { tries++; last = null; }
            if (text != null && text != last) {
                if (text != seen) tries = 0;
                last = seen = text;
                failed = false;
                wait = 0;
                foreach (var id in registered.Keys) UnregisterHotKey(IntPtr.Zero, id);
                registered.Clear();
                Say("reset");
                // Actions sharing a combination are registered once and all fire
                var combos = new Dictionary<string, List<string>>();
                foreach (var line in text.Split('\n')) {
                    var pair = line.Trim().Split(new[] { '=' }, 2);
                    uint m, k;
                    if (pair.Length != 2) continue;
                    if (!Parse(pair[1], out m, out k)) { Say("refused " + pair[0]); continue; }
                    var combo = m + " " + k;
                    if (!combos.ContainsKey(combo)) combos[combo] = new List<string>();
                    combos[combo].Add(pair[0]);
                }
                int next = 1;
                foreach (var combo in combos) {
                    var part = combo.Key.Split(' ');
                    // 0x4000: don't repeat while held
                    if (RegisterHotKey(IntPtr.Zero, next, uint.Parse(part[0]) | 0x4000, uint.Parse(part[1])))
                        registered[next++] = combo.Value;
                    else
                        foreach (var action in combo.Value) { Say("refused " + action); failed = true; }
                }
            }

            // Sleeps until a key message, YASB exiting, or the next lightweight mtime check
            if (MsgWaitForMultipleObjects((uint)handles.Length, handles, false, 250, 0x04FF) == 0 && handles.Length > 0) break;
            while (PeekMessage(out msg, IntPtr.Zero, 0, 0, 1)) {
                if (msg.message != 0x0312 || !registered.ContainsKey((int)msg.wParam)) continue;
                if (yasb != null) AllowSetForegroundWindow(yasb.Id);
                var monitor = new MONITORINFO(); monitor.size = Marshal.SizeOf(monitor);
                var hmon = MonitorFromWindow(GetForegroundWindow(), 1);
                int mx = 0, my = 0;
                if (hmon != IntPtr.Zero && GetMonitorInfo(hmon, ref monitor)) {
                    mx = monitor.monitor.left;
                    my = monitor.monitor.top;
                }
                foreach (var action in registered[(int)msg.wParam])
                    Say("press " + action + " " + mx + " " + my);
            }
        }
    }
}
'@

[SimplyBarHotkeys]::Run($Bindings)
