# matugen-theme.ps1
# Generates Material You color palettes from Windows wallpapers using Matugen 4.2.0
# and stores, in SimplyBar's addon data folder:
#   - %LOCALAPPDATA%\YASB\data\byvineet.simplybar\matugen-palette.json  (active palette for fast boot)
#   - %LOCALAPPDATA%\YASB\data\byvineet.simplybar\matugen-cache.json    (per-wallpaper cache, max 200 entries)
#   - %LOCALAPPDATA%\YASB\data\byvineet.simplybar\matugen-state.txt     (last wallpaper path|mtime)
# Files left by SimplyBar 1.0.x in %LOCALAPPDATA%\YASB are carried over once.

param(
    [string]$WallpaperPath = "",
    [string]$PreCacheFolder = "",
    [switch]$Force
)

$ErrorActionPreference = 'Stop'

function Get-CurrentWallpaperPath {
    $desk = Get-ItemProperty -Path 'HKCU:\Control Panel\Desktop' -ErrorAction SilentlyContinue
    if ($desk) {
        foreach ($name in @('TranscodedImageWallpaper', 'WallPaper')) {
            $p = $desk.$name
            if ($p -and (Test-Path -LiteralPath $p)) {
                return [string]$p
            }
        }
    }
    return $null
}

function Find-MatugenExe {
    $candidates = @(
        (Join-Path $PSScriptRoot "..\..\matugen\matugen.exe"),
        (Join-Path $env:USERPROFILE ".config\yasb\matugen\matugen.exe")
    )
    foreach ($c in $candidates) {
        $resolved = [System.IO.Path]::GetFullPath($c)
        if (Test-Path -LiteralPath $resolved) {
            return $resolved
        }
    }
    $cmd = Get-Command matugen.exe -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    return $null
}

function Normalize-Key([string]$p) {
    return $p.Replace('/', '\').Trim().ToLowerInvariant()
}

function Load-CacheMap([string]$cacheFile) {
    $map = @{}
    if (Test-Path -LiteralPath $cacheFile) {
        try {
            $existing = Get-Content -LiteralPath $cacheFile -Raw -ErrorAction SilentlyContinue | ConvertFrom-Json
            if ($existing) {
                foreach ($prop in $existing.PSObject.Properties) {
                    $map[$prop.Name] = $prop.Value
                }
            }
        } catch {
            $map = @{}
        }
    }
    return $map
}

function Save-CacheMap([hashtable]$map, [string]$cacheFile) {
    if ($map.Count -gt 200) {
        $keysToKeep = $map.Keys | Select-Object -Last 200
        $trimmedMap = @{}
        foreach ($k in $keysToKeep) { $trimmedMap[$k] = $map[$k] }
        $map = $trimmedMap
    }
    $cacheJson = ($map | ConvertTo-Json -Depth 6 -Compress)
    Set-Content -LiteralPath $cacheFile -Value $cacheJson -Encoding UTF8 -NoNewline
}

function Invoke-MatugenColors([string]$matugenExe, [string]$imagePath) {
    $rawJson = & $matugenExe image $imagePath --json hex --source-color-index 0 -r nearest -q
    if ($LASTEXITCODE -ne 0 -or -not $rawJson) { return $null }
    $parsed = $rawJson | ConvertFrom-Json
    if (-not $parsed -or -not $parsed.colors) { return $null }
    return $parsed.colors
}

$cacheDir = Join-Path $env:LOCALAPPDATA "YASB\data\byvineet.simplybar"
if (-not (Test-Path -LiteralPath $cacheDir)) {
    New-Item -ItemType Directory -Path $cacheDir -Force | Out-Null
}

# One-time carry-over: move pre-1.1 Matugen files from the shared YASB folder
# into the addon data folder so cached palettes survive the migration.
$legacyDir = Join-Path $env:LOCALAPPDATA "YASB"
if ($legacyDir -and $cacheDir -and ($legacyDir -ne $cacheDir)) {
    foreach ($name in @("matugen-palette.json", "matugen-cache.json", "matugen-state.txt")) {
        $newFile = Join-Path $cacheDir $name
        $oldFile = Join-Path $legacyDir $name
        if ((-not (Test-Path -LiteralPath $newFile)) -and (Test-Path -LiteralPath $oldFile)) {
            Copy-Item -LiteralPath $oldFile -Destination $newFile -Force -ErrorAction SilentlyContinue
        }
    }
}

$paletteFile = Join-Path $cacheDir "matugen-palette.json"
$cacheFile = Join-Path $cacheDir "matugen-cache.json"
$stateFile = Join-Path $cacheDir "matugen-state.txt"

# Folder pre-cache mode: generate palettes for any uncached/modified images in folder(s)
if ($PreCacheFolder) {
    $folders = $PreCacheFolder.Split(';') | Where-Object { $_ -and (Test-Path -LiteralPath $_) }
    if ($folders.Count -eq 0) { exit 0 }

    $cacheMap = Load-CacheMap $cacheFile
    $matugenExe = $null
    $updated = $false
    $exts = @('.jpg', '.jpeg', '.png', '.bmp', '.webp')

    foreach ($folder in $folders) {
        $files = Get-ChildItem -LiteralPath $folder -File -ErrorAction SilentlyContinue |
            Where-Object { $exts -contains $_.Extension.ToLowerInvariant() }
        foreach ($f in $files) {
            $normKey = Normalize-Key $f.FullName
            $mtime = $f.LastWriteTimeUtc.Ticks
            $cachedEntry = $cacheMap[$normKey]
            if ($cachedEntry -and $cachedEntry.mtime -eq $mtime -and $cachedEntry.colors) {
                continue
            }
            if (-not $matugenExe) {
                $matugenExe = Find-MatugenExe
                if (-not $matugenExe) { exit 1 }
            }
            $colors = Invoke-MatugenColors $matugenExe $f.FullName
            if ($colors) {
                $cacheMap[$normKey] = [PSCustomObject]@{
                    mtime  = $mtime
                    colors = $colors
                }
                $updated = $true
            }
        }
    }

    if ($updated) {
        Save-CacheMap $cacheMap $cacheFile
    }
    exit 0
}

$imgPath = if ($WallpaperPath -and (Test-Path -LiteralPath $WallpaperPath)) {
    $WallpaperPath
} else {
    Get-CurrentWallpaperPath
}

if (-not $imgPath) { exit 0 }

$mtime = (Get-Item -LiteralPath $imgPath).LastWriteTimeUtc.Ticks
$stateKey = "$imgPath|$mtime"
$normKey = Normalize-Key $imgPath

if (-not $Force -and (Test-Path -LiteralPath $stateFile) -and (Test-Path -LiteralPath $paletteFile)) {
    $prevState = (Get-Content -LiteralPath $stateFile -Raw -ErrorAction SilentlyContinue)
    if ($prevState -and $prevState.Trim() -eq $stateKey) {
        exit 0
    }
}

$cacheMap = Load-CacheMap $cacheFile
$cachedEntry = $cacheMap[$normKey]
if ($cachedEntry -and $cachedEntry.mtime -eq $mtime -and $cachedEntry.colors) {
    $compactJson = ($cachedEntry.colors | ConvertTo-Json -Depth 4 -Compress)
    Set-Content -LiteralPath $paletteFile -Value $compactJson -Encoding UTF8 -NoNewline
    Set-Content -LiteralPath $stateFile -Value $stateKey -Encoding UTF8 -NoNewline
    exit 0
}

$matugenExe = Find-MatugenExe
if (-not $matugenExe) {
    Write-Error "matugen.exe not found"
    exit 1
}

$colors = Invoke-MatugenColors $matugenExe $imgPath
if (-not $colors) {
    Write-Error "matugen.exe failed to generate colors"
    exit 1
}

$cacheMap[$normKey] = [PSCustomObject]@{
    mtime  = $mtime
    colors = $colors
}

$compactJson = ($colors | ConvertTo-Json -Depth 4 -Compress)
Set-Content -LiteralPath $paletteFile -Value $compactJson -Encoding UTF8 -NoNewline
Save-CacheMap $cacheMap $cacheFile
Set-Content -LiteralPath $stateFile -Value $stateKey -Encoding UTF8 -NoNewline
