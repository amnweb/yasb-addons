# Restart the Explorer shell for this Windows session.
$ErrorActionPreference = 'Stop'

Add-Type @'
using System;
using System.Runtime.InteropServices;

public static class DesktopShell {
    [DllImport("user32.dll")]
    private static extern IntPtr GetShellWindow();

    [DllImport("user32.dll")]
    private static extern uint GetWindowThreadProcessId(IntPtr window, out uint processId);

    public static uint GetProcessId() {
        IntPtr window = GetShellWindow();
        if (window == IntPtr.Zero) return 0;
        uint processId;
        GetWindowThreadProcessId(window, out processId);
        return processId;
    }
}
'@

$explorerPid = [DesktopShell]::GetProcessId()
if ($explorerPid) {
    $shell = Get-Process -Id $explorerPid
    if ($shell.ProcessName -ne 'explorer' -or $shell.SessionId -ne (Get-Process -Id $PID).SessionId) {
        throw 'The desktop shell is not Explorer in this session.'
    }

    Stop-Process -InputObject $shell -Force
    Wait-Process -InputObject $shell -Timeout 5 -ErrorAction Stop
}

# Windows may bring back its own shell. Start it only if it has not returned.
for ($attempt = 0; $attempt -lt 8; $attempt++) {
    if ([DesktopShell]::GetProcessId()) { return }
    Start-Sleep -Milliseconds 250
}
if (-not [DesktopShell]::GetProcessId()) {
    Start-Process -FilePath (Join-Path $env:WINDIR 'explorer.exe')
}

for ($attempt = 0; $attempt -lt 20; $attempt++) {
    if ([DesktopShell]::GetProcessId()) { return }
    Start-Sleep -Milliseconds 250
}
throw 'The desktop shell did not return.'
