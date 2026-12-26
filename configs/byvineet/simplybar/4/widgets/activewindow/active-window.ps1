param(
    [ValidateSet("get", "minimize", "close", "focus")]
    [string]$Action = "get",
    [long]$Hwnd = 0
)

$ErrorActionPreference = "SilentlyContinue"

if (-not ("SimplyBarWin32" -as [type])) {
    Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
using System.Text;

public static class SimplyBarWin32 {
    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetWindowText(IntPtr hWnd, StringBuilder text, int count);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetClassName(IntPtr hWnd, StringBuilder text, int count);
    [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint lpdwProcessId);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam);
}
"@
}

if ($Action -eq "minimize" -and $Hwnd -gt 0) {
    [SimplyBarWin32]::ShowWindow([IntPtr]$Hwnd, 6) | Out-Null
    @{ ok = $true } | ConvertTo-Json -Compress
    exit 0
}
if ($Action -eq "close" -and $Hwnd -gt 0) {
    [SimplyBarWin32]::PostMessage([IntPtr]$Hwnd, 0x0010, [IntPtr]::Zero, [IntPtr]::Zero) | Out-Null
    @{ ok = $true } | ConvertTo-Json -Compress
    exit 0
}
if ($Action -eq "focus" -and $Hwnd -gt 0) {
    [SimplyBarWin32]::SetForegroundWindow([IntPtr]$Hwnd) | Out-Null
    @{ ok = $true } | ConvertTo-Json -Compress
    exit 0
}

$h = [SimplyBarWin32]::GetForegroundWindow()
if ($h -eq [IntPtr]::Zero) {
    @{ hwnd = 0; title = ""; process = ""; className = "" } | ConvertTo-Json -Compress
    exit 0
}

$sb = New-Object System.Text.StringBuilder 512
[SimplyBarWin32]::GetWindowText($h, $sb, $sb.Capacity) | Out-Null
$title = $sb.ToString().Trim()

$csb = New-Object System.Text.StringBuilder 128
[SimplyBarWin32]::GetClassName($h, $csb, $csb.Capacity) | Out-Null
$cls = $csb.ToString().Trim()

[uint32]$procId = 0
[SimplyBarWin32]::GetWindowThreadProcessId($h, [ref]$procId) | Out-Null
$procName = ""
if ($procId -gt 0) {
    $p = Get-Process -Id $procId -ErrorAction SilentlyContinue
    if ($p) { $procName = $p.ProcessName }
}

if ($procName -match "^(yasb|ShellExperienceHost|SearchHost|StartMenuExperienceHost)$" -or $cls -eq "Progman" -or $cls -eq "WorkerW") {
    @{ hwnd = 0; title = ""; process = ""; className = $cls } | ConvertTo-Json -Compress
    exit 0
}

@{
    hwnd = [long]$h
    title = $title
    process = $procName
    pid = [int]$procId
    className = $cls
} | ConvertTo-Json -Compress
