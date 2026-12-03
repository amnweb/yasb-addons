# What the theme uses, for the welcome guide, as JSON: whether each program is installed. The fonts are checked in QML.
param([string]$Engine = 'C:\Program Files (x86)\Steam\steamapps\common\wallpaper_engine')
$ErrorActionPreference = 'SilentlyContinue'

function Found($name) { [bool](Get-Command $name -ErrorAction SilentlyContinue) }

Add-Type -AssemblyName System.Drawing
$fonts = (New-Object System.Drawing.Text.InstalledFontCollection).Families.Name
$cpu = Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue | Select-Object -First 1
[ordered]@{
    komorebi = Found 'komorebic'
    whkd = Found 'whkd'
    matugen = (Found 'matugen') -or (Test-Path (Join-Path $env:USERPROFILE '.cargo\bin\matugen.exe'))
    wallpaperEngine = Test-Path (Join-Path $Engine 'wallpaper64.exe')
    amd = [bool]($cpu -and $cpu.Manufacturer -match 'AMD')
    pawnio = Test-Path (Join-Path $env:ProgramFiles 'PawnIO\PawnIOLib.dll')
    cpuTemp = Test-Path (Join-Path $env:ProgramFiles 'yasbelestia\cpu-temp.ps1')
    # Downloaded and installed by the guide (install-fonts.ps1)
    fonts = ($fonts -contains 'Rubik') -and ($fonts -contains 'Material Symbols Rounded')
} | ConvertTo-Json -Compress
