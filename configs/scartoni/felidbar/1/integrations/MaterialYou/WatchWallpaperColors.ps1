# Emit wallpaper palettes as JSON lines for WallpaperColors.qml.
param(
    [Parameter(Mandatory)][string]$RequiredRoles,
    [ValidateSet('scheme-smart', 'scheme-tonal-spot', 'scheme-vibrant', 'scheme-expressive',
        'scheme-fidelity', 'scheme-monochrome')]
    [string]$Scheme = 'scheme-tonal-spot',
    [switch]$Once
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8

function Send-Result($result) {
    [Console]::WriteLine((ConvertTo-Json -InputObject $result -Depth 8 -Compress))
    [Console]::Out.Flush()
}

$matugen = (Get-Command matugen.exe -CommandType Application -ErrorAction SilentlyContinue).Source
if (!$matugen) {
    $matugen = @(
        (Join-Path $env:USERPROFILE '.cargo\bin\matugen.exe')
        (Join-Path $env:LOCALAPPDATA 'YASB\matugen\bin\matugen.exe')
    ) | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
}
if (!$matugen) {
    Send-Result @{ status = 'missing' }
    exit
}

$config = Join-Path $PSScriptRoot 'matugen.toml'
$roles = $RequiredRoles.Split(',')
if (!$Once) {
    Add-Type @'
using System;
using System.Runtime.InteropServices;
using Microsoft.Win32.SafeHandles;

public static class YasbWallpaperColors {
    [DllImport("advapi32.dll")]
    public static extern int RegNotifyChangeKeyValue(
        SafeRegistryHandle key, bool subtree, uint filter, SafeWaitHandle signal, bool asynchronous);
}
'@
}

$desktop = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Control Panel\Desktop')
$changed = [Threading.AutoResetEvent]::new($false)
$previous = $null
$clock = [Diagnostics.Stopwatch]::StartNew()
$retryAt = $null
$armed = $false
try {
    while ($true) {
        if (!$Once -and !$armed) {
            # A retry timeout does not consume the outstanding registry notification.
            $code = [YasbWallpaperColors]::RegNotifyChangeKeyValue($desktop.Handle, $false, 4, $changed.SafeWaitHandle, $true)
            if ($code) { throw [ComponentModel.Win32Exception]::new($code) }
            $armed = $true
        }

        $wallpaper = [string]$desktop.GetValue('WallPaper')
        $newWallpaper = $wallpaper -ne $previous
        if ($newWallpaper -or ($null -ne $retryAt -and $clock.ElapsedMilliseconds -ge $retryAt)) {
            $retryAt = $null
            $previous = $wallpaper
            Send-Result @{ status = 'loading' }
            try {
                if (!$wallpaper -or !(Test-Path -LiteralPath $wallpaper -PathType Leaf)) {
                    throw 'No wallpaper image'
                }
                $json = & $matugen image $wallpaper --type $Scheme --config $config --json hex --quiet --dry-run
                if ($LASTEXITCODE -ne 0) { throw 'Matugen failed' }
                $colors = ($json -join "`n" | ConvertFrom-Json).colors
                foreach ($role in $roles) {
                    foreach ($variant in 'light', 'dark') {
                        if ($colors.$role.$variant.color -notmatch '^#[0-9a-f]{6}$') {
                            throw "Matugen did not return a valid $variant color for $role"
                        }
                    }
                }
                $result = @{ status = 'ready'; colors = $colors }
            } catch {
                $result = @{ status = 'unavailable' }
                if ($newWallpaper) { $retryAt = $clock.ElapsedMilliseconds + 3000 }
            }
            if ($wallpaper -eq [string]$desktop.GetValue('WallPaper')) {
                Send-Result $result
            }
        }
        if ($Once -and $null -eq $retryAt) { break }
        $timeout = if ($null -eq $retryAt) { -1 } else { [Math]::Max(0, $retryAt - $clock.ElapsedMilliseconds) }
        if ($changed.WaitOne([int]$timeout)) { $armed = $false }
    }
} finally {
    $desktop.Dispose()
    $changed.Dispose()
}
