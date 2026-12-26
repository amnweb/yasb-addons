# The theme's one background helper, for as long as YASB runs. Started by FrameWallpaperSync, it starts a copy of
# itself on its own (-Watch with YASB's process) and exits, as YASB stops what it starts when it quits, and the copy
# must outlive YASB to give the taskbar back. The copy:
# - writes the main screen's wallpaper to -Out, then again each time it changes. It waits on Windows' notice that
#   HKCU\Control Panel\Desktop changed. The wallpaper is asked of Windows for the screen at (0, 0): with a different
#   wallpaper on each screen, the registry's WallPaper is one picture of all of them side by side. The registry's is
#   the fallback, when Windows has none to give.
# - while -State exists (FrameWelcome's taskbar.ps1 -Hide on writes it), hides Windows' taskbar again every
#   2 seconds, as Explorer shows it again when it restarts. taskbar.ps1 wakes it when it writes or deletes the file.
# - every 2 seconds, writes fullscreen.txt beside -Out: 1 while an app fills its screen in front, 0 otherwise.
# - once YASB is gone, after a quit or a crash, gives the taskbar back through taskbar.ps1 -Hide off, and exits;
#   not when another YASB starts within 5 seconds, as a reload does.
# Between those it waits, with next to no CPU, and keeps as little memory as it can.
param(
    [string]$Out,
    [string]$State,
    [int]$Watch = 0
)

if (-not $Watch) {
    # This script's parent is YASB, which started it
    $yasb = (Get-CimInstance Win32_Process -Filter "ProcessId=$PID").ParentProcessId
    Start-Process powershell.exe -WindowStyle Hidden -ArgumentList @('-NoProfile', '-NonInteractive',
        '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"", '-Watch', $yasb, '-Out', "`"$Out`"",
        '-State', "`"$State`"")
    exit
}

Add-Type @"
using System;
using System.Runtime.InteropServices;
public static class Native {
    [DllImport("advapi32.dll")]
    public static extern int RegNotifyChangeKeyValue(IntPtr key, bool subtree, uint filter, IntPtr ev, bool async);
    [DllImport("psapi.dll")]
    public static extern bool EmptyWorkingSet(IntPtr process);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    static extern IntPtr FindWindowEx(IntPtr parent, IntPtr after, string className, string name);
    [DllImport("user32.dll")]
    static extern bool IsWindowVisible(IntPtr window);
    [DllImport("user32.dll")]
    static extern bool ShowWindow(IntPtr window, int command);

    // The main screen's taskbar and the other screens' (SW_HIDE)
    public static void HideTaskbars() {
        foreach (var name in new[] { "Shell_TrayWnd", "Shell_SecondaryTrayWnd" })
            for (var window = FindWindowEx(IntPtr.Zero, IntPtr.Zero, name, null); window != IntPtr.Zero;
                    window = FindWindowEx(IntPtr.Zero, window, name, null))
                if (IsWindowVisible(window)) ShowWindow(window, 0);
    }
}
[StructLayout(LayoutKind.Sequential)] public struct WallRect { public int Left, Top, Right, Bottom; }
[ComImport, Guid("B92B56A9-8B55-4E14-9A89-0199BBB6F93B"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
public interface IDesktopWallpaper {
    void SetWallpaper([MarshalAs(UnmanagedType.LPWStr)] string monitorID, [MarshalAs(UnmanagedType.LPWStr)] string wallpaper);
    [return: MarshalAs(UnmanagedType.LPWStr)] string GetWallpaper([MarshalAs(UnmanagedType.LPWStr)] string monitorID);
    [return: MarshalAs(UnmanagedType.LPWStr)] string GetMonitorDevicePathAt(uint monitorIndex);
    uint GetMonitorDevicePathCount();
    WallRect GetMonitorRECT([MarshalAs(UnmanagedType.LPWStr)] string monitorID);
}
[ComImport, Guid("C2CF3110-460E-4fc1-B9D0-8A1C0C9CC4BD")] public class DesktopWallpaperClass {}
public static class MainWallpaper {
    public static string Get() {
        var desktop = (IDesktopWallpaper)new DesktopWallpaperClass();
        for (uint i = 0; i < desktop.GetMonitorDevicePathCount(); i++) {
            string id = desktop.GetMonitorDevicePathAt(i);
            WallRect r = desktop.GetMonitorRECT(id);
            if (r.Left == 0 && r.Top == 0) return desktop.GetWallpaper(id);
        }
        return "";
    }
}
[StructLayout(LayoutKind.Sequential)] public struct MonitorInfo { public int Size; public WallRect Monitor, Work; public uint Flags; }
public static class Foreground {
    [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr window, out WallRect rect);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr window, out uint process);
    [DllImport("user32.dll")] static extern IntPtr MonitorFromWindow(IntPtr window, uint flags);
    [DllImport("user32.dll")] static extern bool GetMonitorInfo(IntPtr monitor, ref MonitorInfo info);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    static extern int GetClassName(IntPtr window, System.Text.StringBuilder name, int size);

    // The window in front covers its whole screen, and isn't the desktop or one of YASB's own
    public static bool Fullscreen(uint yasb) {
        IntPtr window = GetForegroundWindow();
        if (window == IntPtr.Zero) return false;
        uint process;
        GetWindowThreadProcessId(window, out process);
        if (process == yasb) return false;
        var name = new System.Text.StringBuilder(64);
        GetClassName(window, name, 64);
        string kind = name.ToString();
        if (kind == "Progman" || kind == "WorkerW" || kind == "Shell_TrayWnd") return false;
        WallRect r;
        var info = new MonitorInfo { Size = Marshal.SizeOf(typeof(MonitorInfo)) };
        if (!GetWindowRect(window, out r) || !GetMonitorInfo(MonitorFromWindow(window, 2), ref info)) return false;
        return r.Left <= info.Monitor.Left && r.Top <= info.Monitor.Top && r.Right >= info.Monitor.Right && r.Bottom >= info.Monitor.Bottom;
    }
}
"@

$yasb = Get-Process -Id $Watch -ErrorAction SilentlyContinue
if (-not $yasb) { exit }
# One copy only: FrameWallpaperSync starts another each time it loads again; a copy left from YASB's last run lets go
# as soon as that YASB is gone
$single = New-Object Threading.Mutex($false, 'Local\yasbelestia-watch')
try { if (-not $single.WaitOne(5000)) { exit } } catch [Threading.AbandonedMutexException] {}
$gone = New-Object Threading.ManualResetEvent $false
$gone.SafeWaitHandle = New-Object Microsoft.Win32.SafeHandles.SafeWaitHandle($yasb.Handle, $false)
$changed = New-Object Threading.AutoResetEvent $false
# Set by taskbar.ps1 when the taskbar is hidden for good or given back
$toggled = New-Object Threading.EventWaitHandle($false, 'AutoReset', 'Local\yasbelestia-taskbar')
$events = [Threading.WaitHandle[]]@($changed, $toggled, $gone)
$key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Control Panel\Desktop')
# 4: a value was set; 0x10000000: the notice outlives the thread that asked
$arm = { [void][Native]::RegNotifyChangeKeyValue($key.Handle.DangerousGetHandle(), $false, 0x10000004,
        $changed.SafeWaitHandle.DangerousGetHandle(), $true) }
$last = $null
# 1 while an app fills its screen in front, for FrameDrawer to keep what opens by itself away
$fullFile = Join-Path (Split-Path $Out) 'fullscreen.txt'
$wasFull = $null
$woke = 0
while ($true) {
    if ($woke -eq 0) {
        & $arm
        $now = ''
        try { $now = [MainWallpaper]::Get() } catch {}
        if (-not $now -or -not (Test-Path -LiteralPath $now)) { $now = [string]$key.GetValue('WallPaper') }
        if ($now -ne $last) {
            $last = $now
            try { [IO.File]::WriteAllText($Out, $now) } catch {}
        }
        [GC]::Collect()
        [void][Native]::EmptyWorkingSet([Diagnostics.Process]::GetCurrentProcess().Handle)
    }
    $hidden = $State -and [IO.File]::Exists($State)
    if ($hidden) { [Native]::HideTaskbars() }
    $full = [Foreground]::Fullscreen([uint32]$Watch)
    if ($full -ne $wasFull) {
        $wasFull = $full
        try { [IO.File]::WriteAllText($fullFile, $(if ($full) { '1' } else { '0' })) } catch {}
    }
    $woke = [Threading.WaitHandle]::WaitAny($events, 2000)
    if ($woke -eq 2) { break }
}

# A reload starts the next YASB a moment later, which keeps the taskbar hidden and needs the state as it is: giving
# the taskbar back then would show it, and the next hiding would take "shown" for how it was before
$next = $null
for ($i = 0; $i -lt 10 -and -not $next; $i++) {
    Start-Sleep -Milliseconds 500
    $next = Get-Process yasb -ErrorAction SilentlyContinue | Where-Object { $_.Id -ne $Watch }
}
if (-not $next -and $State -and [IO.File]::Exists($State)) {
    & powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot '..\FrameWelcome\taskbar.ps1') -Hide off -State $State | Out-Null
}
