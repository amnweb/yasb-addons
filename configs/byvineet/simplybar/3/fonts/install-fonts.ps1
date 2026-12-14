[CmdletBinding()]
param(
    [ValidateSet('Install', 'Uninstall', 'Check')]
    [string]$Action = 'Install',
    [string]$ManifestPath = ''
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

try {
    $utf8 = [System.Text.UTF8Encoding]::new($false)
    [Console]::OutputEncoding = $utf8
    $OutputEncoding = $utf8
} catch {
    # The installer output is still usable with the host's default encoding.
}

$script:UserFontDirectory = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts'
if ($ManifestPath) {
    $script:ManifestPath = $ManifestPath
    $script:StateDirectory = Split-Path -Parent $ManifestPath
} else {
    $script:StateDirectory = Join-Path $env:LOCALAPPDATA 'YASB\data\byvineet.simplybar\bus'
    $script:ManifestPath = Join-Path $script:StateDirectory 'simplybar-fonts.txt'
}
$script:UserFontRegistry = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts'
$script:SystemFontRegistry = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Fonts'

# Official upstream variable-font files. Friendly local filenames avoid PowerShell
# wildcard parsing of the square brackets in Google's original Material Symbols name.
$script:MaxFontDownloadBytes = 32MB
$script:Fonts = @(
    [pscustomobject]@{
        Id = 'gs'
        Name = 'Google Sans'
        FileName = 'GoogleSans.ttf'
        RegistryName = 'Google Sans (TrueType)'
        Url = 'https://raw.githubusercontent.com/google/fonts/main/ofl/googlesans/GoogleSans%5BGRAD%2Copsz%2Cwght%5D.ttf'
    },
    [pscustomobject]@{
        Id = 'ms'
        Name = 'Material Symbols Rounded'
        FileName = 'MaterialSymbolsRounded.ttf'
        RegistryName = 'Material Symbols Rounded (TrueType)'
        Url = 'https://raw.githubusercontent.com/google/material-design-icons/master/variablefont/MaterialSymbolsRounded%5BFILL%2CGRAD%2Copsz%2Cwght%5D.ttf'
    }
)

function Emit {
    param([Parameter(Mandatory = $true)][string]$Line)
    [Console]::Out.WriteLine($Line)
    [Console]::Out.Flush()
}

function Get-RegistryFontValue {
    param(
        [Parameter(Mandatory = $true)][string]$RegistryPath,
        [Parameter(Mandatory = $true)][string]$ValueName
    )

    try {
        $properties = Get-ItemProperty -LiteralPath $RegistryPath -ErrorAction Stop
        $property = $properties.PSObject.Properties[$ValueName]
        if ($null -ne $property) { return [string]$property.Value }
    } catch {
        # A missing registry key or value simply means the font is not registered there.
    }
    return $null
}

function Resolve-RegisteredFontPath {
    param([string]$Value)
    if ([string]::IsNullOrWhiteSpace($Value)) { return $null }

    $candidate = [Environment]::ExpandEnvironmentVariables($Value.Trim().Trim('"'))
    if ([System.IO.Path]::IsPathRooted($candidate)) {
        return $candidate
    }

    $systemCandidate = Join-Path (Join-Path $env:WINDIR 'Fonts') $candidate
    if ([System.IO.File]::Exists($systemCandidate)) { return $systemCandidate }

    $userCandidate = Join-Path $script:UserFontDirectory $candidate
    if ([System.IO.File]::Exists($userCandidate)) { return $userCandidate }
    return $systemCandidate
}

function Test-FontRegistered {
    param([Parameter(Mandatory = $true)]$Font)

    $userValue = Get-RegistryFontValue -RegistryPath $script:UserFontRegistry -ValueName $Font.RegistryName
    if ($userValue) {
        $userPath = Resolve-RegisteredFontPath -Value $userValue
        if ($userPath -and [System.IO.File]::Exists($userPath)) { return $true }
    }

    $systemValue = Get-RegistryFontValue -RegistryPath $script:SystemFontRegistry -ValueName $Font.RegistryName
    if ($systemValue) {
        $systemPath = Resolve-RegisteredFontPath -Value $systemValue
        if ($systemPath -and [System.IO.File]::Exists($systemPath)) { return $true }
    }

    return $false
}

function Test-TrueTypeFont {
    param([Parameter(Mandatory = $true)][string]$Path)

    if (-not [System.IO.File]::Exists($Path)) { return $false }
    if (([System.IO.FileInfo]::new($Path)).Length -lt 100000) { return $false }

    $stream = [System.IO.File]::OpenRead($Path)
    try {
        $header = New-Object byte[] 4
        if ($stream.Read($header, 0, 4) -ne 4) { return $false }
        $signature = [System.BitConverter]::ToString($header)
        return $signature -in @('00-01-00-00', '4F-54-54-4F', '74-72-75-65', '74-79-70-31')
    } finally {
        $stream.Dispose()
    }
}

function Download-FontFile {
    param(
        [Parameter(Mandatory = $true)][string]$Url,
        [Parameter(Mandatory = $true)][string]$Destination,
        [Parameter(Mandatory = $true)][string]$FontId
    )

    $request = [System.Net.HttpWebRequest]::Create($Url)
    $request.Method = 'GET'
    $request.UserAgent = 'SimplyBar-Font-Installer/2.0.0'
    $request.AllowAutoRedirect = $true
    $request.Timeout = 60000
    $request.ReadWriteTimeout = 60000

    $response = $request.GetResponse()
    try {
        $responseUri = [Uri]$response.ResponseUri
        if ($responseUri.Scheme -ne 'https' -or $responseUri.Host -ne 'raw.githubusercontent.com') {
            throw 'The font download did not finish at the expected secure host.'
        }
        $totalBytes = [long]$response.ContentLength
        if ($totalBytes -gt $script:MaxFontDownloadBytes) {
            throw 'The font download is larger than the allowed size.'
        }
        $sourceStream = $response.GetResponseStream()
        $targetStream = [System.IO.File]::Create($Destination)

        try {
            $buffer = New-Object byte[] 65536
            [long]$receivedBytes = 0
            $lastPercent = -1

            while (($read = $sourceStream.Read($buffer, 0, $buffer.Length)) -gt 0) {
                $targetStream.Write($buffer, 0, $read)
                $receivedBytes += $read
                if ($receivedBytes -gt $script:MaxFontDownloadBytes) {
                    throw 'The font download exceeded the allowed size.'
                }

                if ($totalBytes -gt 0) {
                    $percent = [int][Math]::Min(100, [Math]::Floor(($receivedBytes * 100.0) / $totalBytes))
                    if ($percent -ne $lastPercent) {
                        Emit ("PROGRESS`t{0}`t{1}" -f $FontId, $percent)
                        $lastPercent = $percent
                    }
                } else {
                    Emit ("PROGRESSBYTES`t{0}`t{1}" -f $FontId, [Math]::Floor($receivedBytes / 1KB))
                }
            }

            $targetStream.Flush()
            if ($totalBytes -gt 0 -and $receivedBytes -ne $totalBytes) {
                throw ("Incomplete download: received {0} of {1} bytes." -f $receivedBytes, $totalBytes)
            }
        } finally {
            $targetStream.Dispose()
            $sourceStream.Dispose()
        }
    } finally {
        $response.Dispose()
    }

    if (-not (Test-TrueTypeFont -Path $Destination)) {
        throw 'The downloaded file is not a valid TrueType/OpenType font.'
    }
}

function Install-Fonts {
    if (-not [System.IO.Directory]::Exists($script:UserFontDirectory)) {
        [void][System.IO.Directory]::CreateDirectory($script:UserFontDirectory)
    }
    if (-not [System.IO.Directory]::Exists($script:StateDirectory)) {
        [void][System.IO.Directory]::CreateDirectory($script:StateDirectory)
    }

    $tempDirectory = Join-Path $env:TEMP ('simplybar-fonts-' + [guid]::NewGuid().ToString('N'))
    [void][System.IO.Directory]::CreateDirectory($tempDirectory)
    $installedCount = 0
    $failedCount = 0

    Emit "LOG`tStarting font installation for the current Windows user."

    try {
        foreach ($font in $script:Fonts) {
            $targetPath = Join-Path $script:UserFontDirectory $font.FileName
            $createdByInstaller = $false

            Emit ("FONT`t{0}`tchecking`tChecking whether {1} is already installed." -f $font.Id, $font.Name)

            if (Test-FontRegistered -Font $font) {
                Emit ("FONT`t{0}`tinstalled`tAlready installed and verified." -f $font.Id)
                $installedCount++
                continue
            }

            try {
                if ([System.IO.File]::Exists($targetPath)) {
                    if (-not (Test-TrueTypeFont -Path $targetPath)) {
                        throw ("An invalid file already exists at {0}. Remove it and retry." -f $targetPath)
                    }
                    Emit ("LOG`tUsing existing font file: {0}" -f $font.FileName)
                } else {
                    $downloadPath = Join-Path $tempDirectory ($font.Id + '.ttf')
                    Emit ("FONT`t{0}`tdownloading`tDownloading {1}." -f $font.Id, $font.Name)
                    Download-FontFile -Url $font.Url -Destination $downloadPath -FontId $font.Id

                    Emit ("FONT`t{0}`tinstalling`tCopying the font and registering it for the current user." -f $font.Id)
                    # .NET file APIs treat the destination as a literal path. This avoids
                    # PowerShell wildcard interpretation and fixes the previous [] filename issue.
                    [System.IO.File]::Copy($downloadPath, $targetPath, $false)
                    $createdByInstaller = $true
                }

                if (-not (Test-Path -LiteralPath $script:UserFontRegistry)) {
                    New-Item -Path $script:UserFontRegistry -Force | Out-Null
                }

                New-ItemProperty -LiteralPath $script:UserFontRegistry `
                    -Name $font.RegistryName `
                    -Value $targetPath `
                    -PropertyType String `
                    -Force | Out-Null

                # Track only the user registration we created. The third field records
                # whether this installer also created the file, so uninstall never deletes
                # a font file that was already present before setup.
                $manifestEntry = $font.FileName + '|' + $font.RegistryName + '|' + [int]$createdByInstaller
                $existingEntries = @()
                if ([System.IO.File]::Exists($script:ManifestPath)) {
                    $existingEntries = [System.IO.File]::ReadAllLines($script:ManifestPath)
                }
                if ($existingEntries -notcontains $manifestEntry) {
                    [System.IO.File]::AppendAllText($script:ManifestPath, $manifestEntry + [Environment]::NewLine, ([System.Text.UTF8Encoding]::new($true)))
                }

                if (-not (Test-FontRegistered -Font $font)) {
                    throw 'Windows did not report the font as registered after installation.'
                }

                Emit ("FONT`t{0}`tinstalled`tInstalled and registered for the current user." -f $font.Id)
                $installedCount++
            } catch {
                if ($createdByInstaller -and [System.IO.File]::Exists($targetPath)) {
                    try { [System.IO.File]::Delete($targetPath) } catch {}
                }
                $failedCount++
                $message = ($_.Exception.Message -replace '[\r\n\t]+', ' ').Trim()
                Emit ("FONT`t{0}`terror`t{1}" -f $font.Id, $message)
            }
        }
    } finally {
        if ([System.IO.Directory]::Exists($tempDirectory)) {
            try { [System.IO.Directory]::Delete($tempDirectory, $true) } catch {}
        }
    }

    Emit ("RESULT`t{0}`t{1}`t{2}" -f $installedCount, $script:Fonts.Count, $failedCount)
    if ($failedCount -gt 0) { exit 1 }
}

function Check-Fonts {
    foreach ($font in $script:Fonts) {
        if (Test-FontRegistered -Font $font) {
            Emit ("FONT`t{0}`tinstalled`tInstalled and verified." -f $font.Id)
        } else {
            $targetPath = Join-Path $script:UserFontDirectory $font.FileName
            if ([System.IO.File]::Exists($targetPath)) {
                Emit ("FONT`t{0}`tmissing`tFont file exists but is not registered." -f $font.Id)
            } else {
                Emit ("FONT`t{0}`tmissing`tNot installed." -f $font.Id)
            }
        }
    }
}

function Uninstall-Fonts {
    if (-not [System.IO.File]::Exists($script:ManifestPath)) {
        Emit "LOG`tNo SimplyBar-managed fonts were found. Existing fonts were left untouched."
        return
    }

    $removed = 0
    foreach ($entry in [System.IO.File]::ReadAllLines($script:ManifestPath)) {
        $parts = $entry -split '\|', 3
        if ($parts.Count -lt 2) { continue }

        $fileName = $parts[0]
        $registryName = $parts[1]
        # Older SimplyBar manifests had two fields and always represented files
        # downloaded by SimplyBar. New manifests explicitly mark file ownership.
        $deleteFile = $true
        if ($parts.Count -ge 3) { $deleteFile = ($parts[2] -eq '1') }
        $targetPath = Join-Path $script:UserFontDirectory $fileName
        $registeredValue = Get-RegistryFontValue -RegistryPath $script:UserFontRegistry -ValueName $registryName

        if ($registeredValue) {
            $registeredPath = Resolve-RegisteredFontPath -Value $registeredValue
            if ($registeredPath -and [string]::Equals([System.IO.Path]::GetFullPath($registeredPath), [System.IO.Path]::GetFullPath($targetPath), [StringComparison]::OrdinalIgnoreCase)) {
                Remove-ItemProperty -LiteralPath $script:UserFontRegistry -Name $registryName -ErrorAction SilentlyContinue
            }
        }

        if ($deleteFile -and [System.IO.File]::Exists($targetPath)) {
            [System.IO.File]::Delete($targetPath)
        }
        Emit ("LOG`tRemoved SimplyBar-managed font file: {0}" -f $fileName)
        $removed++
    }

    [System.IO.File]::Delete($script:ManifestPath)
    Emit ("LOG`tUninstall complete. Removed {0} managed font(s)." -f $removed)
}

try {
    switch ($Action) {
        'Install'   { Install-Fonts }
        'Check'     { Check-Fonts }
        'Uninstall' { Uninstall-Fonts }
    }
} catch {
    $message = ($_.Exception.Message -replace '[\r\n\t]+', ' ').Trim()
    Emit ("FATAL`t{0}" -f $message)
    exit 1
}
