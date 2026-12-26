# Windows' taskbar for the welcome guide, as the frame takes its place. -AutoHide turns "Automatically hide the
# taskbar" on or off at once. -Hide on hides the taskbar for good while YASB runs: it hides itself, so its room is
# free, and its windows are hidden, so it doesn't come up at the screen's edge; FrameWallpaperSync's
# wallpaper-watch.ps1 keeps them hidden while -State exists, as Explorer shows them again when it restarts, and gives
# the taskbar back once YASB is gone, even after a crash. -Hide off gives it back at once. -State is the file that
# remembers how the taskbar was before. Prints whether the taskbar hides itself afterwards, as JSON.
param(
    [ValidateSet('on', 'off', '')][string]$AutoHide = '',
    [ValidateSet('on', 'off', '')][string]$Hide = '',
    [string]$State = ''
)
Add-Type @"
using System;
using System.Runtime.InteropServices;
public static class AppBar {
    [StructLayout(LayoutKind.Sequential)]
    public struct RECT { public int left, top, right, bottom; }
    [StructLayout(LayoutKind.Sequential)]
    public struct APPBARDATA { public int cbSize; public IntPtr hWnd; public uint message; public uint edge; public RECT rc; public IntPtr lParam; }
    [DllImport("shell32.dll")]
    public static extern UIntPtr SHAppBarMessage(uint msg, ref APPBARDATA data);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    public static extern IntPtr FindWindow(string className, string name);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    public static extern IntPtr FindWindowEx(IntPtr parent, IntPtr after, string className, string name);
    [DllImport("user32.dll")]
    public static extern bool IsWindowVisible(IntPtr window);
    [DllImport("user32.dll")]
    public static extern bool ShowWindow(IntPtr window, int command);

    // ABM_SETSTATE with ABS_AUTOHIDE (1) or ABS_ALWAYSONTOP (2)
    public static void Set(bool autoHide) {
        var data = new APPBARDATA();
        data.cbSize = Marshal.SizeOf(data);
        data.hWnd = FindWindow("Shell_TrayWnd", null);
        data.lParam = (IntPtr)(autoHide ? 1 : 2);
        SHAppBarMessage(10, ref data);
    }

    // ABM_GETSTATE, live; the registry only catches up later
    public static bool Get() {
        var data = new APPBARDATA();
        data.cbSize = Marshal.SizeOf(data);
        return ((uint)SHAppBarMessage(4, ref data) & 1) != 0;
    }

    // Shows or hides the main screen's taskbar and the other screens' (SW_SHOWNA, SW_HIDE); returns how many changed
    public static int Show(bool show) {
        int changed = 0;
        foreach (var name in new[] { "Shell_TrayWnd", "Shell_SecondaryTrayWnd" }) {
            for (var window = FindWindowEx(IntPtr.Zero, IntPtr.Zero, name, null); window != IntPtr.Zero;
                    window = FindWindowEx(IntPtr.Zero, window, name, null)) {
                if (IsWindowVisible(window) != show) {
                    ShowWindow(window, show ? 8 : 0);
                    changed++;
                }
            }
        }
        return changed;
    }
}
"@

function Read-State {
    if ($State -and (Test-Path -LiteralPath $State)) {
        try { return Get-Content -LiteralPath $State -Raw | ConvertFrom-Json } catch {}
    }
    return $null
}

# shortcut: the watching copy earlier versions started on their own, kept in the state; drop once no one updates from v4
function Stop-Watcher($saved) {
    if (-not $saved -or -not $saved.pid) { return }
    $process = Get-CimInstance Win32_Process -Filter "ProcessId=$($saved.pid)" -ErrorAction SilentlyContinue
    if ($process -and $process.CommandLine -like '*taskbar.ps1*-Watch*') {
        Stop-Process -Id $saved.pid -Force -ErrorAction SilentlyContinue
    }
}

# Shows the taskbar, hiding itself as it did before or as $autoHide says
function Restore($saved, [string]$autoHide) {
    [void][AppBar]::Show($true)
    if ($autoHide) { [AppBar]::Set($autoHide -eq 'on') }
    elseif ($saved) { [AppBar]::Set([bool]$saved.autoHide) }
    if ($State) { Remove-Item -LiteralPath $State -ErrorAction SilentlyContinue }
}

# Wakes wallpaper-watch.ps1, to hide the taskbar at once or stop hiding it
function Wake-Watcher {
    $toggled = $null
    if ([Threading.EventWaitHandle]::TryOpenExisting('Local\yasbelestia-taskbar', [ref]$toggled)) { [void]$toggled.Set() }
}

if ($Hide -eq 'on') {
    $saved = Read-State
    Stop-Watcher $saved
    # How it was before the first hiding, kept through YASB's restarts
    $autoHideBefore = if ($saved) { [bool]$saved.autoHide } else { [AppBar]::Get() }
    # Only when it changes: setting it makes Explorer move every app bar, YASB's too
    if (-not [AppBar]::Get()) { [AppBar]::Set($true) }
    [void][AppBar]::Show($false)
    if ($State) {
        New-Item -ItemType Directory -Force -Path (Split-Path -LiteralPath $State) | Out-Null
        @{ autoHide = $autoHideBefore } | ConvertTo-Json | Set-Content -LiteralPath $State
    }
    Wake-Watcher
} elseif ($Hide -eq 'off') {
    $saved = Read-State
    Stop-Watcher $saved
    Restore $saved $AutoHide
    Wake-Watcher
} elseif ($AutoHide) {
    [AppBar]::Set($AutoHide -eq 'on')
}
[AppBar]::Get() | ConvertTo-Json
