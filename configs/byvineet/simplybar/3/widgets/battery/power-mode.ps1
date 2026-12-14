param(
    [ValidateSet("get", "set")]
    [string]$Action = "get",
    [ValidateSet("efficiency", "balanced", "performance")]
    [string]$Mode = "balanced"
)

$ErrorActionPreference = "Stop"

Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;

public static class YasbPowerModeNative {
    [DllImport("powrprof.dll", EntryPoint = "PowerGetActualOverlayScheme")]
    public static extern uint PowerGetActualOverlayScheme(out Guid actualOverlayGuid);

    [DllImport("powrprof.dll", EntryPoint = "PowerGetEffectiveOverlayScheme")]
    public static extern uint PowerGetEffectiveOverlayScheme(out Guid effectiveOverlayGuid);

    [DllImport("powrprof.dll", EntryPoint = "PowerSetActiveOverlayScheme")]
    public static extern uint PowerSetActiveOverlayScheme(Guid overlaySchemeGuid);
}
"@

$guidEfficiency  = [Guid]"961cc777-2547-4f9d-8174-7d86181b8a7a"
$guidBalanced    = [Guid]"00000000-0000-0000-0000-000000000000"
$guidPerformance = [Guid]"ded574b5-45a0-4f42-8737-46345c09c238"

function Convert-GuidToMode([Guid]$g) {
    if ($g -eq $guidEfficiency)  { return "efficiency" }
    if ($g -eq $guidPerformance) { return "performance" }
    return "balanced"
}

function Convert-ModeToGuid([string]$m) {
    switch ($m.ToLowerInvariant()) {
        "efficiency"  { return $guidEfficiency }
        "performance" { return $guidPerformance }
        default       { return $guidBalanced }
    }
}

function Get-CurrentPowerMode {
    try {
        $g = [Guid]::Empty
        $rc = [YasbPowerModeNative]::PowerGetActualOverlayScheme([ref]$g)
        if ($rc -eq 0) {
            return (Convert-GuidToMode $g)
        }
        $rc2 = [YasbPowerModeNative]::PowerGetEffectiveOverlayScheme([ref]$g)
        if ($rc2 -eq 0) {
            return (Convert-GuidToMode $g)
        }
    } catch { }

    try {
        $regPath = "HKLM:\SYSTEM\CurrentControlSet\Control\Power\User\PowerSchemes"
        $val = (Get-ItemProperty -Path $regPath -Name "ActiveOverlayAcPowerScheme" -ErrorAction SilentlyContinue).ActiveOverlayAcPowerScheme
        if ($val) {
            return (Convert-GuidToMode ([Guid]$val))
        }
    } catch { }

    return "balanced"
}

if ($Action -eq "get") {
    $current = Get-CurrentPowerMode
    @{ mode = $current; supported = $true } | ConvertTo-Json -Compress
    exit 0
}

$targetGuid = Convert-ModeToGuid $Mode
$status = [YasbPowerModeNative]::PowerSetActiveOverlayScheme($targetGuid)
if ($status -ne 0) {
    @{ mode = (Get-CurrentPowerMode); supported = $false; error = "PowerSetActiveOverlayScheme failed ($status)" } | ConvertTo-Json -Compress
    exit 1
}

$verified = Get-CurrentPowerMode
@{ mode = $verified; supported = $true } | ConvertTo-Json -Compress
