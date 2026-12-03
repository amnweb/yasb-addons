# CPU temperature for the dashboard on AMD Ryzen (Zen 1 to 4) through the PawnIO driver (https://pawnio.eu).
# The driver only opens for administrators, so -Install copies this script and PawnIO's signed AMDFamily17 module to
# %ProgramFiles%\yasbelestia, where only administrators can change them, and registers a task that runs it as SYSTEM
# from startup. It then writes "<degrees C> <unix seconds>" to cpu-temp.txt there every two seconds, for the dashboard
# to read. -Uninstall removes the task and the folder.
param([switch]$Install, [switch]$Uninstall)

$ErrorActionPreference = 'Stop'
$taskName = 'yasbelestia CPU temperature'
$dir = Join-Path $env:ProgramFiles 'yasbelestia'
$moduleUrl = 'https://github.com/namazso/PawnIO.Modules/releases/download/0.2.12/release_0_2_12.zip'
$library = Join-Path $env:ProgramFiles 'PawnIO\PawnIOLib.dll'

if ($Install -or $Uninstall) {
    $admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator)
    if (-not $admin) {
        $flag = if ($Install) { '-Install' } else { '-Uninstall' }
        Start-Process powershell.exe -Verb RunAs -Wait -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" $flag"
        return
    }
    Unregister-ScheduledTask -TaskName $taskName -Confirm:$false -ErrorAction SilentlyContinue
    if ($Uninstall) {
        Start-Sleep -Seconds 1
        Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
        return
    }
    if (-not (Test-Path $library)) { throw "PawnIO isn't installed: $library is missing (https://pawnio.eu)" }
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    Copy-Item -LiteralPath $PSCommandPath -Destination (Join-Path $dir 'cpu-temp.ps1') -Force
    $zip = Join-Path $env:TEMP 'pawnio-modules.zip'
    Invoke-WebRequest -Uri $moduleUrl -OutFile $zip -UseBasicParsing
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $archive = [IO.Compression.ZipFile]::OpenRead($zip)
    try {
        $entry = $archive.Entries | Where-Object Name -eq 'AMDFamily17.bin'
        [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, (Join-Path $dir 'AMDFamily17.bin'), $true)
    } finally { $archive.Dispose() }
    Remove-Item -LiteralPath $zip
    $action = New-ScheduledTaskAction -Execute 'powershell.exe' `
        -Argument "-NoProfile -NonInteractive -ExecutionPolicy Bypass -File `"$(Join-Path $dir 'cpu-temp.ps1')`""
    $settings = New-ScheduledTaskSettingsSet -ExecutionTimeLimit ([TimeSpan]::Zero) -RestartCount 3 `
        -RestartInterval (New-TimeSpan -Minutes 1) -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries
    $principal = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest
    Register-ScheduledTask -TaskName $taskName -Action $action -Trigger (New-ScheduledTaskTrigger -AtStartup) `
        -Settings $settings -Principal $principal | Out-Null
    Start-ScheduledTask -TaskName $taskName
    return
}

Add-Type @"
using System;
using System.Runtime.InteropServices;
public static class PawnIO {
    [DllImport(@"$library")] public static extern int pawnio_open(out IntPtr handle);
    // SIZE_T as ulong: 64-bit Windows only, and PowerShell won't convert its numbers to UIntPtr
    [DllImport(@"$library")] public static extern int pawnio_load(IntPtr handle, byte[] blob, ulong size);
    [DllImport(@"$library")] public static extern int pawnio_execute(IntPtr handle, string name, ulong[] input,
        ulong inSize, ulong[] output, ulong outSize, out ulong written);
}
"@

# The task has no window, so why it stopped goes to cpu-temp.log beside this script
trap { "$(Get-Date -Format s) $_" | Out-File -LiteralPath (Join-Path $PSScriptRoot 'cpu-temp.log') -Append -Encoding utf8; break }

$handle = [IntPtr]::Zero
$hr = [PawnIO]::pawnio_open([ref]$handle)
if ($hr -ne 0) { throw ('pawnio_open failed: 0x{0:X8}' -f $hr) }
$blob = [IO.File]::ReadAllBytes((Join-Path $PSScriptRoot 'AMDFamily17.bin'))
$hr = [PawnIO]::pawnio_load($handle, $blob, [uint64]$blob.Length)
if ($hr -ne 0) { throw ('pawnio_load failed: 0x{0:X8}' -f $hr) }

$out = Join-Path $PSScriptRoot 'cpu-temp.txt'
$result = New-Object 'uint64[]' 1
$written = [uint64]0
$invariant = [Globalization.CultureInfo]::InvariantCulture
while ($true) {
    # THM_TCON_CUR_TMP: the control temperature in 1/8 °C from bit 21, 49 °C lower when bit 19 picks the -49 range
    $hr = [PawnIO]::pawnio_execute($handle, 'ioctl_read_smn', [uint64[]]@(0x59800), 1, $result, 1, [ref]$written)
    if ($hr -eq 0) {
        $value = $result[0] -band 0xFFFFFFFF
        $celsius = ($value -shr 21) * 0.125
        if ($value -band 0x80000) { $celsius -= 49 }
        [IO.File]::WriteAllText($out, [string]::Format($invariant, '{0:0.0} {1}', $celsius,
            [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()))
    }
    Start-Sleep -Seconds 2
}
