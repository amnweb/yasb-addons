# Reads one key combination for the WHKD Hotkeys popup, then exits.
# Windows calls the newest keyboard hook first, so whkd and Windows don't act on the keys meanwhile.
# Prints "ready", then "held <codes>" as keys go down and up, and "keys <codes>" once the first key is released.
Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;

public static class KeyRecorder
{
    const int WH_KEYBOARD_LL = 13;
    const int WM_KEYDOWN = 0x100;
    const int WM_SYSKEYDOWN = 0x104;
    const int WM_TIMER = 0x113;
    // Sent by whkd to keep the Start menu closed, not a real key
    const int SilentKey = 0xE8;

    delegate IntPtr HookProc(int code, IntPtr message, IntPtr data);

    [StructLayout(LayoutKind.Sequential)]
    struct Message
    {
        public IntPtr Window;
        public uint Id;
        public IntPtr WParam;
        public IntPtr LParam;
        public uint Time;
        public int X;
        public int Y;
    }

    [DllImport("user32.dll", SetLastError = true)]
    static extern IntPtr SetWindowsHookEx(int id, HookProc proc, IntPtr module, uint thread);

    [DllImport("user32.dll")]
    static extern bool UnhookWindowsHookEx(IntPtr hook);

    [DllImport("user32.dll")]
    static extern IntPtr CallNextHookEx(IntPtr hook, int code, IntPtr message, IntPtr data);

    [DllImport("user32.dll")]
    static extern int GetMessage(out Message message, IntPtr window, uint first, uint last);

    [DllImport("user32.dll")]
    static extern UIntPtr SetTimer(IntPtr window, UIntPtr id, uint milliseconds, IntPtr proc);

    [DllImport("user32.dll")]
    static extern void PostQuitMessage(int exitCode);

    [DllImport("kernel32.dll", CharSet = CharSet.Unicode)]
    static extern IntPtr GetModuleHandle(string name);

    static readonly List<int> held = new List<int>();
    static bool recorded;

    static bool IsModifier(int key)
    {
        return (key >= 0x10 && key <= 0x12) || (key >= 0xA0 && key <= 0xA5) || key == 0x5B || key == 0x5C;
    }

    static void Print(string state)
    {
        Console.WriteLine(state + " " + string.Join(" ", held));
    }

    static IntPtr OnKey(int code, IntPtr message, IntPtr data)
    {
        int key = code < 0 ? SilentKey : Marshal.ReadInt32(data);
        bool down = (int)message == WM_KEYDOWN || (int)message == WM_SYSKEYDOWN;
        // The release of a key pressed before the recorder started goes on to Windows
        if (key == SilentKey || (!down && !held.Contains(key)))
            return CallNextHookEx(IntPtr.Zero, code, message, data);
        if (down && !held.Contains(key))
        {
            held.Add(key);
            if (!recorded)
                Print("held");
        }
        else if (!down)
        {
            if (!recorded && held.Exists(other => !IsModifier(other)))
            {
                Print("keys");
                recorded = true;
            }
            held.Remove(key);
            if (!recorded)
                Print("held");
            else if (held.Count == 0)
                PostQuitMessage(0);
        }
        return (IntPtr)1;
    }

    public static void Run(uint milliseconds)
    {
        HookProc proc = OnKey;
        IntPtr hook = SetWindowsHookEx(WH_KEYBOARD_LL, proc, GetModuleHandle(null), 0);
        if (hook == IntPtr.Zero)
            throw new System.ComponentModel.Win32Exception(Marshal.GetLastWin32Error());
        SetTimer(IntPtr.Zero, UIntPtr.Zero, milliseconds, IntPtr.Zero);
        Console.WriteLine("ready");
        Message message;
        while (GetMessage(out message, IntPtr.Zero, 0, 0) > 0 && message.Id != WM_TIMER) { }
        UnhookWindowsHookEx(hook);
        GC.KeepAlive(proc);
    }
}
'@
# The keyboard is free again after 10 seconds, whatever happens
[KeyRecorder]::Run(10000)
