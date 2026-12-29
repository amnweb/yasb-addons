# matugen-theme.ps1
# Generates Material You color palettes from Windows wallpapers using Matugen.
# and stores them inside the widget's YASB DataFolder:
#   - matugen-palette.json  (active palette for fast boot)
#   - matugen-cache.json    (per-wallpaper cache, max 200 entries)
#   - matugen-state.txt     (last wallpaper path|mtime)

param(
    [string]$WallpaperPath = "",
    [string]$PreCacheFolder = "",
    [string]$PaletteFile = "",
    [string]$CacheFile = "",
    [string]$StateFile = "",
    [switch]$Force
)

$ErrorActionPreference = 'Stop'

function Get-CurrentWallpaperPath {
    $desk = Get-ItemProperty -Path 'HKCU:\Control Panel\Desktop' -ErrorAction SilentlyContinue
    if ($desk) {
        $p = $desk.WallPaper
        if ($p -is [string] -and $p.Trim().Length -gt 0 -and (Test-Path -LiteralPath $p)) {
            return $p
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
        $keysToKeep = $map.Keys | Sort-Object { [int64]($map[$_].mtime) } -Descending | Select-Object -First 200
        $trimmedMap = @{}
        foreach ($k in $keysToKeep) { $trimmedMap[$k] = $map[$k] }
        $map = $trimmedMap
    }
    $cacheJson = ($map | ConvertTo-Json -Depth 6 -Compress)
    Set-Content -LiteralPath $cacheFile -Value $cacheJson -Encoding UTF8 -NoNewline
}

# Matugen falls back to blue when an image has no usable color, so detect near-gray wallpapers
function Test-Grayscale([string]$imagePath) {
    $source = $null
    $thumb = $null
    try {
        Add-Type -AssemblyName System.Drawing
        $source = [System.Drawing.Image]::FromFile($imagePath)
        $thumb = New-Object System.Drawing.Bitmap($source, 64, 64)
        $colorful = 0
        for ($x = 0; $x -lt 64; $x++) {
            for ($y = 0; $y -lt 64; $y++) {
                $c = $thumb.GetPixel($x, $y)
                $max = [Math]::Max($c.R, [Math]::Max($c.G, $c.B))
                $min = [Math]::Min($c.R, [Math]::Min($c.G, $c.B))
                if (($max - $min) -gt 24) { $colorful++ }
            }
        }
        return ($colorful -lt 41)  # under 1% of pixels
    } catch {
        return $false  # formats System.Drawing can't read keep the default scheme
    } finally {
        if ($thumb) { $thumb.Dispose() }
        if ($source) { $source.Dispose() }
    }
}

function Invoke-MatugenColors([string]$matugenExe, [string]$imagePath) {
    $schemeArgs = @()
    if (Test-Grayscale $imagePath) { $schemeArgs = @('-t', 'scheme-monochrome') }
    $rawJson = & $matugenExe image $imagePath @schemeArgs --json hex --source-color-index 0 -r nearest -q
    if ($LASTEXITCODE -ne 0 -or -not $rawJson) { return $null }
    $parsed = $rawJson | ConvertFrom-Json
    if (-not $parsed -or -not $parsed.colors) { return $null }
    return $parsed.colors
}

$defaultDataDir = Join-Path $env:LOCALAPPDATA "YASB\data\byvineet.simplybar\wallpapers"
$paletteFile = if ($PaletteFile) { $PaletteFile } else { Join-Path $defaultDataDir "matugen-palette.json" }
$cacheFile = if ($CacheFile) { $CacheFile } else { Join-Path $defaultDataDir "matugen-cache.json" }
$stateFile = if ($StateFile) { $StateFile } else { Join-Path $defaultDataDir "matugen-state.txt" }

foreach ($targetPath in @($paletteFile, $cacheFile, $stateFile)) {
    $parentDir = Split-Path -Parent $targetPath
    if ($parentDir -and -not (Test-Path -LiteralPath $parentDir)) {
        New-Item -ItemType Directory -Path $parentDir -Force | Out-Null
    }
}

# Folder pre-cache mode: generate palettes for any uncached/modified images in folder(s)
if ($PreCacheFolder) {
    $folders = $PreCacheFolder.Split(';') | Where-Object { $_ -and (Test-Path -LiteralPath $_) }
    if ($folders.Count -eq 0) { exit 0 }

    $cacheMap = Load-CacheMap $cacheFile
    $matugenExe = $null
    $updated = $false
    $processed = 0
    $maxPerRun = 3
    $exts = @('.jpg', '.jpeg', '.png', '.bmp', '.webp')

    foreach ($folder in $folders) {
        if ($processed -ge $maxPerRun) { break }
        $files = Get-ChildItem -LiteralPath $folder -File -ErrorAction SilentlyContinue |
            Where-Object { $exts -contains $_.Extension.ToLowerInvariant() }
        foreach ($f in $files) {
            if ($processed -ge $maxPerRun) { break }
            $normKey = Normalize-Key $f.FullName
            $mtime = $f.LastWriteTimeUtc.Ticks
            $cachedEntry = $cacheMap[$normKey]
            if ($cachedEntry -and $cachedEntry.mtime -eq $mtime -and ($cachedEntry.colors -or $cachedEntry.failed)) {
                continue
            }
            if (-not $matugenExe) {
                $matugenExe = Find-MatugenExe
                if (-not $matugenExe) { exit 0 }
            }
            $colors = $null
            try { $colors = Invoke-MatugenColors $matugenExe $f.FullName } catch { }
            $processed++
            if ($colors) {
                $cacheMap[$normKey] = [PSCustomObject]@{
                    mtime  = $mtime
                    colors = $colors
                }
            } else {
                # Remembered so a broken image can't use up every run
                $cacheMap[$normKey] = [PSCustomObject]@{ mtime = $mtime; failed = $true }
            }
            $updated = $true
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
    exit 0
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
