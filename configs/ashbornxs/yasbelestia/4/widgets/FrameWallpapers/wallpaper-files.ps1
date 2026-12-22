# Helper for FrameWallpapers. Saved Wallhaven pictures go in a Wallhaven folder inside the theme's wallpaper
# folder (-Folder, the guide's setting), or inside Pictures without one. Prints one path:
#   -Where           that folder, made if missing
#   -Download <url>  saves the picture there (once) and prints where it is
#   -Rename <file> -To <name>  renames a wallpaper, keeping its extension, and prints its new path
#   -Delete <file>   moves a wallpaper to the Recycle Bin, and prints its path
#   -Analyse <list>  for each file in a JSON list ([{ key, file }]), its width / height and main colour, printed as JSON
#                    ({ key: { a, c } }); c is red, orange, yellow, green, cyan, blue, purple, pink, light or dark
#   -Cache <url> -Size <w>x<h> -To <file>  saves a Wallhaven picture shrunk to cover that size as a JPEG, keeps the
#                    newest 300 in that file's folder, and prints the file
param([string]$Folder, [switch]$Where, [string]$Download, [string]$Rename, [string]$To, [string]$Delete, [string]$Analyse,
    [string]$Cache, [string]$Size)

[Console]::OutputEncoding = [Text.Encoding]::UTF8
$ErrorActionPreference = 'Stop'

if ($Rename) {
    $name = $To.Trim()
    if (-not $name -or $name.IndexOfAny([IO.Path]::GetInvalidFileNameChars()) -ge 0) { Write-Error "Not a file name: $name"; exit 1 }
    $target = Join-Path (Split-Path -LiteralPath $Rename) ($name + [IO.Path]::GetExtension($Rename))
    if ($target -ne $Rename) {
        if (Test-Path -LiteralPath $target) { Write-Error "Already there: $target"; exit 1 }
        Rename-Item -LiteralPath $Rename -NewName (Split-Path -Leaf $target)
    }
    $target
    exit 0
}
if ($Delete) {
    Add-Type -AssemblyName Microsoft.VisualBasic
    # Already gone counts as done, so the list can catch up
    if (Test-Path -LiteralPath $Delete) { [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile($Delete, 'OnlyErrorDialogs', 'SendToRecycleBin') }
    $Delete
    exit 0
}

if ($Analyse) {
    Add-Type -AssemblyName System.Drawing
    # The hue ranges, in degrees, each colour starts at; red wraps round from 345
    $hues = @(@(15, 'orange'), @(45, 'yellow'), @(70, 'green'), @(165, 'cyan'), @(195, 'blue'), @(255, 'purple'), @(290, 'pink'), @(345, 'red'))
    $found = [ordered]@{}
    foreach ($entry in (Get-Content -LiteralPath $Analyse -Raw -Encoding UTF8 | ConvertFrom-Json)) {
        try {
            $image = [Drawing.Image]::FromFile($entry.file)
            $aspect = [math]::Round($image.Width / $image.Height, 3)
            # A small copy: each pixel's colour counts as much as it is vivid and bright
            $small = New-Object Drawing.Bitmap($image, 32, 18)
            $image.Dispose()
            $weights = @{}; $vivid = 0.0; $light = 0.0
            for ($x = 0; $x -lt 32; $x++) {
                for ($y = 0; $y -lt 18; $y++) {
                    $p = $small.GetPixel($x, $y)
                    $weight = $p.GetSaturation() * $p.GetBrightness() * 2
                    $vivid += $weight; $light += $p.GetBrightness()
                    $hue = $p.GetHue(); $name = 'red'
                    foreach ($h in $hues) { if ($hue -ge $h[0]) { $name = $h[1] } }
                    if ($hue -lt 15) { $name = 'red' }
                    $weights[$name] += $weight
                }
            }
            $small.Dispose()
            # Little colour at all: light or dark instead
            $colour = if ($vivid / 576 -lt 0.12) { if ($light / 576 -ge 0.5) { 'light' } else { 'dark' } }
                else { ($weights.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1).Key }
            $found[$entry.key] = @{ a = $aspect; c = $colour }
        } catch { $found[$entry.key] = @{ a = 0; c = '' } }
    }
    ConvertTo-Json -Compress -InputObject $found
    exit 0
}

if ($Cache) {
    if ($Cache -notmatch '^https://w\.wallhaven\.cc/') { Write-Error "Not a Wallhaven picture: $Cache"; exit 1 }
    Add-Type -AssemblyName System.Drawing
    $w, $h = $Size -split 'x' | ForEach-Object { [int]$_ }
    $dir = Split-Path -LiteralPath $To
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    $ProgressPreference = 'SilentlyContinue'
    $bytes = (Invoke-WebRequest -Uri $Cache -UseBasicParsing).Content
    $image = [Drawing.Image]::FromStream([IO.MemoryStream]::new($bytes))
    $scale = [math]::Min(1.0, [math]::Max($w / $image.Width, $h / $image.Height))
    $small = New-Object Drawing.Bitmap([int][math]::Ceiling($image.Width * $scale), [int][math]::Ceiling($image.Height * $scale))
    $draw = [Drawing.Graphics]::FromImage($small)
    $draw.InterpolationMode = 'HighQualityBicubic'
    $draw.DrawImage($image, 0, 0, $small.Width, $small.Height)
    $draw.Dispose(); $image.Dispose()
    $jpeg = [Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object MimeType -eq 'image/jpeg'
    $quality = New-Object Drawing.Imaging.EncoderParameters(1)
    $quality.Param[0] = New-Object Drawing.Imaging.EncoderParameter([Drawing.Imaging.Encoder]::Quality, [long]90)
    $small.Save("$To.part", $jpeg, $quality)
    $small.Dispose()
    Move-Item -LiteralPath "$To.part" -Destination $To -Force
    # shortcut: drops the oldest written, not the least shown; track reads if often-seen ones get dropped
    Get-ChildItem -LiteralPath $dir -Filter *.jpg | Sort-Object LastWriteTime -Descending | Select-Object -Skip 300 | Remove-Item -Force
    $To
    exit 0
}

$base = if ($Folder) { $Folder } else { [Environment]::GetFolderPath('MyPictures') }
$saved = Join-Path $base 'Wallhaven'
New-Item -ItemType Directory -Force -Path $saved | Out-Null

if ($Where) {
    $saved
}
elseif ($Download) {
    $file = Join-Path $saved ([IO.Path]::GetFileName(([Uri]$Download).AbsolutePath))
    if (-not (Test-Path -LiteralPath $file)) {
        $ProgressPreference = 'SilentlyContinue'
        Invoke-WebRequest -Uri $Download -OutFile "$file.part" -UseBasicParsing
        Move-Item -LiteralPath "$file.part" -Destination $file -Force
    }
    $file
}
else {
    Write-Error 'Pass -Where or -Download <url>'
    exit 1
}
