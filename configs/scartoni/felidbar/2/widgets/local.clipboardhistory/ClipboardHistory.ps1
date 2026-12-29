param(
    [ValidateSet('list', 'count', 'copy', 'favorite', 'unfavorite', 'pin', 'unpin', 'delete', 'clear')]
    [string]$Action = 'list',
    [string]$ItemId,
    [string]$FavoritesPath,
    [switch]$AtCursor,
    [ValidateRange(0,192)]
    [int]$PanelWidthPx = 0
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)

if ($AtCursor) {
    try {
        Add-Type @'
using System;
using System.Runtime.InteropServices;

public static class YasbClipboardPointer {
    [StructLayout(LayoutKind.Sequential)]
    public struct Point { public int X, Y; }
    [StructLayout(LayoutKind.Sequential)]
    public struct Rect { public int Left, Top, Right, Bottom; }
    [StructLayout(LayoutKind.Sequential)]
    public struct MonitorInfo { public int Size; public Rect Monitor, Work; public uint Flags; }

    [DllImport("user32.dll")] static extern IntPtr SetThreadDpiAwarenessContext(IntPtr context);
    [DllImport("user32.dll")] static extern bool GetCursorPos(out Point point);
    [DllImport("user32.dll")] static extern IntPtr MonitorFromPoint(Point point, uint flags);
    [DllImport("user32.dll", EntryPoint = "GetMonitorInfoW")]
    static extern bool GetMonitorInfo(IntPtr monitor, ref MonitorInfo info);

    public static int[] Read() {
        IntPtr previous = SetThreadDpiAwarenessContext(new IntPtr(-4)); // Per-monitor DPI aware v2
        if (previous == IntPtr.Zero)
            return null;
        try {
            Point point;
            MonitorInfo info = new MonitorInfo { Size = Marshal.SizeOf(typeof(MonitorInfo)) };
            if (!GetCursorPos(out point) || !GetMonitorInfo(MonitorFromPoint(point, 2), ref info))
                return null;
            return new[] { point.X, point.Y, info.Monitor.Left, info.Monitor.Top,
                           info.Work.Left, info.Work.Top, info.Work.Right, info.Work.Bottom };
        } finally {
            SetThreadDpiAwarenessContext(previous);
        }
    }
}
'@
        $p = [YasbClipboardPointer]::Read()
        if ($p) {
            $cursorJson = @{
                cursor = @{
                    x = $p[0]; y = $p[1]; monitorX = $p[2]; monitorY = $p[3]
                    left = $p[4]; top = $p[5]; right = $p[6]; bottom = $p[7]
                }
            } | ConvertTo-Json -Compress
            [Console]::WriteLine($cursorJson)
        }
    } catch {
        # The panel can still open at the bar and load the history.
    }
}

Add-Type -AssemblyName System.Runtime.WindowsRuntime
[Windows.ApplicationModel.DataTransfer.Clipboard,Windows.ApplicationModel.DataTransfer,ContentType=WindowsRuntime] | Out-Null
[Windows.ApplicationModel.DataTransfer.ClipboardHistoryItemsResult,Windows.ApplicationModel.DataTransfer,ContentType=WindowsRuntime] | Out-Null
$clipboard = [Windows.ApplicationModel.DataTransfer.Clipboard]

$asTask = [System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
    $_.Name -eq 'AsTask' -and $_.IsGenericMethodDefinition -and
    $_.GetParameters().Count -eq 1 -and $_.GetGenericArguments().Count -eq 1
} | Select-Object -First 1
function Wait-WinRT($operation, [type]$resultType) {
    $task = $asTask.MakeGenericMethod($resultType).Invoke($null, @($operation))
    $task.GetAwaiter().GetResult()
}

function Get-History {
    Wait-WinRT ($clipboard::GetHistoryItemsAsync()) ([Windows.ApplicationModel.DataTransfer.ClipboardHistoryItemsResult])
}

function Get-HistorySafely {
    try { Get-History } catch { @{Status='Error'; Items=@()} }
}

# A tooltip needs only the WinRT count, never image streams or favorite storage.
if ($Action -eq 'count') {
    $history = Get-HistorySafely
    $summary = @{status=[string]$history.Status}
    if ($history.Status -eq 'Success') { $summary.count = @($history.Items).Count }
    $summary | ConvertTo-Json -Compress
    return
}

. (Join-Path $PSScriptRoot '../../integrations/StorePublication.ps1')
[Windows.ApplicationModel.DataTransfer.DataPackage,Windows.ApplicationModel.DataTransfer,ContentType=WindowsRuntime] | Out-Null
[Windows.ApplicationModel.DataTransfer.ClipboardContentOptions,Windows.ApplicationModel.DataTransfer,ContentType=WindowsRuntime] | Out-Null
[Windows.Storage.Streams.IRandomAccessStreamWithContentType,Windows.Storage.Streams,ContentType=WindowsRuntime] | Out-Null
[Windows.Storage.Streams.RandomAccessStreamReference,Windows.Storage.Streams,ContentType=WindowsRuntime] | Out-Null
[Windows.Storage.Streams.InMemoryRandomAccessStream,Windows.Storage.Streams,ContentType=WindowsRuntime] | Out-Null
[Windows.Storage.Streams.DataWriter,Windows.Storage.Streams,ContentType=WindowsRuntime] | Out-Null

$legacyFavoritesPath = Join-Path $env:LOCALAPPDATA 'YASB\clipboard-favorites.json'
# Reflection accepts the WinRT stream COM wrapper that PowerShell's argument binder rejects.
$asReadableStream = [System.IO.WindowsRuntimeStreamExtensions].GetMethods() | Where-Object {
    $_.Name -eq 'AsStreamForRead' -and $_.GetParameters().Count -eq 1
} | Select-Object -First 1

function Open-BitmapStream($content) {
    $bitmap = Wait-WinRT ($content.GetBitmapAsync()) ([Windows.Storage.Streams.RandomAccessStreamReference])
    $stream = Wait-WinRT ($bitmap.OpenReadAsync()) ([Windows.Storage.Streams.IRandomAccessStreamWithContentType])
    $asReadableStream.Invoke($null, @($stream))
}

function Initialize-Drawing {
    if (!$script:drawingLoaded) {
        Add-Type -AssemblyName System.Drawing
        $script:drawingLoaded = $true
    }
}

function New-Thumbnail($stream, [int]$maxWidth = 192) {
    Initialize-Drawing
    $output = [IO.MemoryStream]::new()
    try {
        $image = [Drawing.Image]::FromStream($stream)
        try {
            if ([long]$image.Width * $image.Height -gt 64000000) { return '' }
            $scale = [Math]::Min(1.0, [Math]::Min($maxWidth / $image.Width, ($maxWidth * 0.75) / $image.Height))
            $width = [Math]::Max(1, [int]($image.Width * $scale))
            $height = [Math]::Max(1, [int]($image.Height * $scale))
            $thumbnail = [Drawing.Bitmap]::new($image, $width, $height)
            try {
                $thumbnail.Save($output, [Drawing.Imaging.ImageFormat]::Png)
                'data:image/png;base64,' + [Convert]::ToBase64String($output.ToArray())
            } finally {
                $thumbnail.Dispose()
            }
        } finally {
            $image.Dispose()
        }
    } finally {
        $output.Dispose()
    }
}

function Get-Thumbnail($content) {
    $input = Open-BitmapStream $content
    $limit = if ($PanelWidthPx) { $PanelWidthPx } else { 192 }
    try { New-Thumbnail $input $limit } finally { $input.Dispose() }
}

function Test-Thumbnail([string]$preview) {
    $prefix = 'data:image/png;base64,'
    if (!$preview.StartsWith($prefix, [StringComparison]::Ordinal) -or $preview.Length -gt 160000) { return '' }
    $input = $null
    $image = $null
    $bitmap = $null
    $output = $null
    try {
        Initialize-Drawing
        $bytes = [Convert]::FromBase64String($preview.Substring($prefix.Length))
        if ($bytes.Length -lt 33 -or [BitConverter]::ToString($bytes, 0, 16) -cne '89-50-4E-47-0D-0A-1A-0A-00-00-00-0D-49-48-44-52') { return '' }
        $width = [Net.IPAddress]::NetworkToHostOrder([BitConverter]::ToInt32($bytes, 16))
        $height = [Net.IPAddress]::NetworkToHostOrder([BitConverter]::ToInt32($bytes, 20))
        if ($width -lt 1 -or $width -gt 192 -or $height -lt 1 -or $height -gt 144) { return '' }
        $input = [IO.MemoryStream]::new($bytes)
        $image = [Drawing.Image]::FromStream($input, $false, $true)
        $bitmap = [Drawing.Bitmap]::new($image, $width, $height)
        $output = [IO.MemoryStream]::new()
        $bitmap.Save($output, [Drawing.Imaging.ImageFormat]::Png)
        $prefix + [Convert]::ToBase64String($output.ToArray())
    } catch {
        ''
    } finally {
        foreach ($resource in @($bitmap, $image, $output, $input)) {
            if ($resource) { $resource.Dispose() }
        }
    }
}

function Read-PreviewField($reader) {
    # Consume even an oversized string without retaining it in memory or forwarding it to Qt.
    if ($reader.IsEmptyElement) { $reader.Read() | Out-Null; return '' }
    $reader.Read() | Out-Null
    $buffer = [char[]]::new(4096)
    $text = [Text.StringBuilder]::new()
    $oversized = $false
    while ($reader.NodeType -eq [Xml.XmlNodeType]::Text) {
        $count = $reader.ReadValueChunk($buffer, 0, $buffer.Length)
        while ($count -gt 0) {
            if (!$oversized -and $text.Length + $count -le 160000) { [void]$text.Append($buffer, 0, $count) }
            else { $oversized = $true }
            $count = $reader.ReadValueChunk($buffer, 0, $buffer.Length)
        }
        $reader.Read() | Out-Null
    }
    $reader.ReadEndElement()
    if ($oversized) { return '' }
    $text.ToString()
}

function Read-FavoriteFields($reader, $fields, [bool]$peek) {
    if ($reader.GetAttribute('type') -ne 'object') { throw [IO.InvalidDataException]::new() }
    $result = @{}
    $reader.ReadStartElement()
    while ($reader.NodeType -eq [Xml.XmlNodeType]::Element) {
        $name = $reader.LocalName
        if (!$fields.ContainsKey($name)) { $reader.Skip(); continue }
        if ($result.ContainsKey($name) -or $reader.GetAttribute('type') -ne $fields[$name]) { throw [IO.InvalidDataException]::new() }
        if ($peek) {
            # For payloads on the list path, check presence without materializing value strings.
            $field = $reader.ReadSubtree()
            try {
                $field.Read() | Out-Null
                $field.Read() | Out-Null
                $one = [char[]]::new(1)
                $result[$name] = $field.NodeType -eq [Xml.XmlNodeType]::Text -and $field.ReadValueChunk($one, 0, 1) -gt 0
            } finally { $field.Close() }
            $reader.Read() | Out-Null
        } elseif ($name -eq 'thumbnail') {
            $result[$name] = Read-PreviewField $reader
        } else {
            $result[$name] = $reader.ReadElementContentAsString()
        }
    }
    $reader.ReadEndElement()
    $result
}

function New-FavoriteJsonReader($stream) {
    # Keep UTF-8 BOM bytes on disk while exposing only JSON to the streaming reader.
    if (!($stream.ReadByte() -eq 239 -and $stream.ReadByte() -eq 187 -and $stream.ReadByte() -eq 191)) {
        $stream.Position = 0
    }
    [Runtime.Serialization.Json.JsonReaderWriterFactory]::CreateJsonReader($stream, [Xml.XmlDictionaryReaderQuotas]::Max)
}

function Read-FavoriteIndex($stream) {
    $reader = New-FavoriteJsonReader $stream
    try {
        $reader.MoveToContent() | Out-Null
        if ($reader.GetAttribute('type') -ne 'object') { throw [IO.InvalidDataException]::new() }
        $reader.ReadStartElement()
        $found = $false
        $seen = @{}
        while ($reader.NodeType -eq [Xml.XmlNodeType]::Element) {
            if ($reader.LocalName -ne 'entries') { $reader.Skip(); continue }
            if ($found -or $reader.GetAttribute('type') -ne 'array') { throw [IO.InvalidDataException]::new() }
            $found = $true
            $reader.ReadStartElement()
            while ($reader.NodeType -eq [Xml.XmlNodeType]::Element) {
                if ($reader.GetAttribute('type') -ne 'object') { throw [IO.InvalidDataException]::new() }
                $record = @{}
                $reader.ReadStartElement()
                while ($reader.NodeType -eq [Xml.XmlNodeType]::Element) {
                    $name = $reader.LocalName
                    if ($record.ContainsKey($name)) { throw [IO.InvalidDataException]::new() }
                    switch ($name) {
                        'id' {
                            if ($reader.GetAttribute('type') -ne 'string') { throw [IO.InvalidDataException]::new() }
                            $record.id = $reader.ReadElementContentAsString()
                        }
                        'pinned' {
                            if ($reader.GetAttribute('type') -ne 'boolean') { throw [IO.InvalidDataException]::new() }
                            $record.pinned = $reader.ReadElementContentAsBoolean()
                        }
                        'entry' {
                            $record.entry = Read-FavoriteFields $reader @{kind='string'; text='string'; thumbnail='string'; time='string'} $false
                        }
                        'payload' {
                            $record.payload = Read-FavoriteFields $reader @{text='string'; html='string'; bitmap='string'} $true
                        }
                        default { $reader.Skip() }
                    }
                }
                $reader.ReadEndElement()
                if ([string]::IsNullOrWhiteSpace($record.id) -or $seen.ContainsKey($record.id) -or !$record.ContainsKey('pinned') -or
                    !$record.entry -or $record.entry.kind -cnotin @('text','image','other') -or
                    !($record.payload.text -or $record.payload.html -or $record.payload.bitmap)) {
                    throw [IO.InvalidDataException]::new()
                }
                $seen[$record.id] = $true
                $record.Remove('payload')
                $record
            }
            $reader.ReadEndElement()
        }
        $reader.ReadEndElement()
        if (!$found -or $reader.Read()) { throw [IO.InvalidDataException]::new() }
    } finally {
        $reader.Close()
    }
}

function Get-FavoriteReadStatus($errorRecord) {
    $cause = $errorRecord.Exception.GetBaseException()
    if ($cause -is [IO.FileNotFoundException] -or $cause -is [IO.DirectoryNotFoundException]) { return 'Missing' }
    if ($cause -is [UnauthorizedAccessException]) { return 'AccessDenied' }
    if ($cause -is [IO.IOException] -and $cause -isnot [IO.InvalidDataException]) {
        if (($cause.HResult -band 0xffff) -in @(32,33)) { return 'Locked' }
        return 'ReadFailed'
    }
    'Invalid'
}

function Get-Favorites($path, [bool]$full) {
    $stream = $null
    try {
        $stream = [IO.File]::Open($path, 'Open', 'Read', [IO.FileShare]::Read -bor [IO.FileShare]::Delete)
        if ($stream.Length -eq 0) { return @{status='Empty'} }
        if (!$full) {
            Add-Type -AssemblyName System.Runtime.Serialization
            return @{status='Success'; entries=@(Read-FavoriteIndex $stream)}
        }
        $revision = Get-Revision $stream
        $stream.Position = 0
        $reader = [IO.StreamReader]::new($stream, [Text.UTF8Encoding]::new($false, $true), $true)
        try {
            $raw = $reader.ReadToEnd()
            if ([string]::IsNullOrWhiteSpace($raw)) { return @{status='Empty'} }
            $document = ConvertFrom-Json -InputObject $raw
        } finally { $reader.Dispose() }
        if ($null -eq $document -or $document.entries -isnot [array]) { return @{status='Invalid'} }
        $seen = @{}
        foreach ($record in $document.entries) {
            if ($record.id -isnot [string] -or [string]::IsNullOrWhiteSpace($record.id) -or $seen.ContainsKey($record.id) -or
                $record.pinned -isnot [bool] -or $record.entry.kind -cnotin @('text','image','other') -or
                !$record.payload -or !($record.payload.text -or $record.payload.html -or $record.payload.bitmap)) {
                return @{status='Invalid'}
            }
            foreach ($part in @('text','html','bitmap')) {
                if ($null -ne $record.payload.$part -and $record.payload.$part -isnot [string]) { return @{status='Invalid'} }
            }
            foreach ($part in @('text','thumbnail','time')) {
                if ($null -ne $record.entry.$part -and $record.entry.$part -isnot [string]) { return @{status='Invalid'} }
            }
            $seen[$record.id] = $true
        }
        @{status='Success'; entries=$document.entries; document=$document; revision=$revision}
    } catch {
        $status = Get-FavoriteReadStatus $_
        if ($status -eq 'Missing') {
            return @{status='Missing'; entries=@(); document=[pscustomobject]@{entries=@()}; revision=$null}
        }
        @{status=$status}
    } finally {
        if ($stream) { $stream.Dispose() }
    }
}

function Get-Revision($stream) {
    $sha = [Security.Cryptography.SHA256]::Create()
    try { [Convert]::ToBase64String($sha.ComputeHash($stream)) } finally { $sha.Dispose() }
}

function Get-FileRevision([string]$path) {
    $stream = $null
    try {
        $stream = [IO.File]::Open($path, 'Open', 'Read', [IO.FileShare]::Read -bor [IO.FileShare]::Delete)
        Get-Revision $stream
    } catch {
        $cause = $_.Exception.GetBaseException()
        if ($cause -isnot [IO.FileNotFoundException] -and $cause -isnot [IO.DirectoryNotFoundException]) { throw }
    } finally {
        if ($stream) { $stream.Dispose() }
    }
}

function Resolve-FavoritesPath([string]$path) {
    $dataRoot = [IO.Path]::GetFullPath((Join-Path $env:LOCALAPPDATA 'YASB\data'))
    if (![IO.Path]::IsPathRooted($path)) { throw 'Expected a DataFolder path' }
    $path = [IO.Path]::GetFullPath($path)
    if (!$path.StartsWith("$dataRoot\", [StringComparison]::OrdinalIgnoreCase) -or
        [IO.Path]::GetFileName($path) -ne 'clipboard-favorites.json') {
        throw 'Expected the favorites file in a DataFolder'
    }
    # A junction or symlink must not redirect publication to the legacy file.
    $parent = [IO.Path]::GetDirectoryName($dataRoot)
    for ($part = $path; $part -and $part -ne [IO.Path]::GetDirectoryName($parent); $part = [IO.Path]::GetDirectoryName($part)) {
        try { $attributes = [IO.File]::GetAttributes($part) }
        catch {
            if ((Get-FavoriteReadStatus $_) -eq 'Missing') { continue }
            throw
        }
        if ($attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'Redirected favorites path' }
    }
    $path
}

function New-FavoritesMutex {
    $sha = [Security.Cryptography.SHA256]::Create()
    try {
        $key = [BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($favoritesPath.ToUpperInvariant()))).Replace('-','')
    } finally { $sha.Dispose() }
    [Threading.Mutex]::new($false, "Local\YASB.ClipboardFavorites.$key")
}

function Enter-FavoritesMutex($mutex) {
    try { $mutex.WaitOne(4000) }
    catch [Threading.AbandonedMutexException] { $true }
}

function Get-ActiveFavorites([bool]$full, [bool]$hasLock) {
    if (!$favoritesPath) { return @{status=$favoritesPathStatus} }
    try {
        if (Get-FileRevision "$favoritesPath.cutover.backup") { return @{status='ReadFailed'} }
    } catch { return @{status=(Get-FavoriteReadStatus $_)} }
    $current = Get-Favorites $favoritesPath $full
    if ($current.status -ne 'Missing') { return $current }

    $adoptionMutex = $null
    $adoptionLocked = $false
    $source = $null
    $stage = $null
    try {
        if (!$hasLock) {
            $adoptionMutex = New-FavoritesMutex
            $adoptionLocked = Enter-FavoritesMutex $adoptionMutex
            if (!$adoptionLocked) { return @{status='Busy'} }
            $current = Get-Favorites $favoritesPath $full
            if ($current.status -ne 'Missing') { return $current }
        }
        $receipt = "$favoritesPath.migrated"
        if (Get-FileRevision $receipt) { return @{status='ReadFailed'} }
        try {
            # While held, this handle permits validation reads but denies source writes and renames.
            $source = [IO.File]::Open($legacyFavoritesPath, 'Open', 'Read', 'Read')
        } catch {
            $status = Get-FavoriteReadStatus $_
            if ($status -eq 'Missing') { return $current }
            return @{status=$status}
        }
        $validated = Get-Favorites $legacyFavoritesPath $false
        if ($validated.status -ne 'Success') { return @{status=$validated.status} }
        $revision = Get-Revision $source
        $source.Position = 0
        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($favoritesPath))
        $stage = "$favoritesPath.$([Guid]::NewGuid()).migration.tmp"
        $output = [IO.File]::Open($stage, 'CreateNew', 'Write', 'None')
        try { $source.CopyTo($output); $output.Flush($true) } finally { $output.Dispose() }
        if ((Get-FileRevision $stage) -cne $revision) { return @{status='ReadFailed'} }
        [void](Resolve-FavoritesPath $favoritesPath)
        # A same-directory move without replacement lets a destination created by another writer win.
        try { [IO.File]::Move($stage, $favoritesPath) }
        catch {
            $current = Get-Favorites $favoritesPath $full
            if ($current.status -ne 'Missing') { return $current }
            throw
        }
        $stage = $null
        if ((Get-FileRevision $favoritesPath) -cne $revision) { return @{status='ReadFailed'} }
        try {
            # Do not resurrect legacy data if the adopted destination is later removed.
            $marker = [IO.File]::Open($receipt, 'CreateNew', 'Write', 'None')
            try {
                $bytes = [Text.Encoding]::ASCII.GetBytes($revision)
                $marker.Write($bytes, 0, $bytes.Length)
                $marker.Flush($true)
            } finally { $marker.Dispose() }
        } catch {
            # The verified destination remains authoritative even if the receipt cannot be created.
        }
        Get-Favorites $favoritesPath $full
    } catch {
        $status = Get-FavoriteReadStatus $_
        @{status=$(if ($status -eq 'Missing' -or $status -eq 'Invalid') { 'ReadFailed' } else { $status })}
    } finally {
        if ($source) { $source.Dispose() }
        if ($stage) { try { [IO.File]::Delete($stage) } catch {} }
        if ($adoptionLocked) { $adoptionMutex.ReleaseMutex() }
        if ($adoptionMutex) { $adoptionMutex.Dispose() }
    }
}

function Read-Entry($item) {
    $content = $item.Content
    $entry = @{
        id = $item.Id; kind = 'other'; text = ''; thumbnail = ''
        time = $item.Timestamp.ToLocalTime().ToString('dd/MM HH:mm')
    }
    if ($content.AvailableFormats -contains 'Text') {
        try {
            $text = Wait-WinRT ($content.GetTextAsync()) ([string])
            $entry.text = $text.Substring(0, [Math]::Min(8192, $text.Length))
            $entry.kind = 'text'
        } catch {
            # Keep the entry restorable even if its preview is unavailable.
        }
    }
    if ($content.AvailableFormats -contains 'Bitmap') {
        $entry.kind = 'image'
        try {
            $entry.thumbnail = Get-Thumbnail $content
        } catch {
            # Some bitmap formats can still be restored by Windows.
        }
    }
    $entry
}

function Save-Entry($item, [bool]$pinned) {
    $content = $item.Content
    $payload = @{ text = ''; html = ''; bitmap = '' }
    $thumbnail = ''
    if ($content.AvailableFormats -contains 'Text') {
        $payload.text = Wait-WinRT ($content.GetTextAsync()) ([string])
    }
    if ($content.AvailableFormats -contains 'HTML Format') {
        $payload.html = Wait-WinRT ($content.GetHtmlFormatAsync()) ([string])
    }
    if ($content.AvailableFormats -contains 'Bitmap') {
        $stream = Open-BitmapStream $content
        $output = [IO.MemoryStream]::new()
        try {
            $stream.CopyTo($output)
            $payload.bitmap = [Convert]::ToBase64String($output.ToArray())
            $output.Position = 0
            try { $thumbnail = New-Thumbnail $output } catch {}
        } finally {
            $stream.Dispose()
            $output.Dispose()
        }
    }
    if (!$payload.text -and !$payload.html -and !$payload.bitmap) {
        throw 'No supported clipboard format to save.'
    }
    $kind = if ($payload.bitmap) { 'image' } elseif ($payload.text) { 'text' } else { 'other' }
    $entry = @{id=$item.Id; kind=$kind; text=$payload.text.Substring(0, [Math]::Min(8192, $payload.text.Length));
        thumbnail=$thumbnail; time=$item.Timestamp.ToLocalTime().ToString('dd/MM HH:mm')}
    [pscustomobject]@{ id = $item.Id; pinned = $pinned; entry = $entry; payload = $payload }
}

function Restore-Favorite($favorite) {
    $package = [Windows.ApplicationModel.DataTransfer.DataPackage]::new()
    $options = [Windows.ApplicationModel.DataTransfer.ClipboardContentOptions]::new()
    $options.IsAllowedInHistory = $false
    $options.IsRoamable = $false
    if ($favorite.payload.text) { $package.SetText($favorite.payload.text) }
    if ($favorite.payload.html) { $package.SetHtmlFormat($favorite.payload.html) }
    $stream = $null
    try {
        if ($favorite.payload.bitmap) {
            $stream = [Windows.Storage.Streams.InMemoryRandomAccessStream]::new()
            $writer = [Windows.Storage.Streams.DataWriter]::new($stream)
            try {
                $writer.WriteBytes([Convert]::FromBase64String($favorite.payload.bitmap))
                [void](Wait-WinRT ($writer.StoreAsync()) ([uint32]))
                [void]$writer.DetachStream()
            } finally { $writer.Dispose() }
            $stream.Seek(0)
            $package.SetBitmap([Windows.Storage.Streams.RandomAccessStreamReference]::CreateFromStream($stream))
        }
        if (!$clipboard::SetContentWithOptions($package, $options)) { return 'RestoreFailed' }
        $clipboard::Flush()
        'Success'
    } finally {
        if ($stream) { $stream.Dispose() }
    }
}

function Write-Favorites($snapshot, [array]$favorites) {
    $temporary = "$favoritesPath.$([Guid]::NewGuid()).tmp"
    $displaced = "$favoritesPath.cutover.backup"
    $recovery = "$temporary.recovery.json"
    $published = $false
    try {
        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($favoritesPath))
        $snapshot.document.entries = $favorites
        $json = ConvertTo-Json -InputObject $snapshot.document -Compress -Depth 100
        $bytes = [Text.UTF8Encoding]::new($false).GetBytes($json)
        $stream = [IO.File]::Open($temporary, 'CreateNew')
        try { $stream.Write($bytes, 0, $bytes.Length); $stream.Flush($true) } finally { $stream.Dispose() }
        $writtenRevision = Get-FileRevision $temporary
        if ((Get-FileRevision $favoritesPath) -cne $snapshot.revision) {
            [IO.File]::Move($temporary, $recovery)
            return @{status='Conflict'; recovery=$true}
        }
        if ($snapshot.status -eq 'Missing') {
            try { [IO.File]::Move($temporary, $favoritesPath) } catch {
                if (!(Get-FileRevision $favoritesPath)) { throw }
                [IO.File]::Move($temporary, $recovery)
                return @{status='Conflict'; recovery=$true}
            }
        } else {
            if (!(Publish-StoreRevision $temporary $favoritesPath $displaced $snapshot.revision)) {
                [IO.File]::Move($temporary, $recovery)
                return @{status='Conflict'; recovery=$true}
            }
        }
        if (($snapshot.status -ne 'Missing' -and (Get-FileRevision $displaced) -cne $snapshot.revision) -or
            (Get-FileRevision $favoritesPath) -cne $writtenRevision) {
            [IO.File]::WriteAllBytes($recovery, $bytes)
            return @{status='Conflict'; recovery=$true}
        }
        $published = $true
        $retained = Remove-RedundantStoreStage ([IO.Path]::GetDirectoryName($favoritesPath)) 'clipboard-favorites.json.*.tmp' `
            '^clipboard-favorites\.json\.[0-9a-f-]{36}(?:\.migration)?\.tmp$' $bytes
        @{status='Success'; recovery=$false; orphaned=$retained}
    } catch {
        if ([IO.File]::Exists($temporary)) {
            try { [IO.File]::Move($temporary, $recovery) } catch {}
        }
        $cutoverPending = [IO.File]::Exists($displaced)
        $status = if ($cutoverPending -and [IO.File]::Exists($favoritesPath)) { 'Conflict' } else { 'WriteFailed' }
        @{status=$status; recovery=([IO.File]::Exists($recovery) -or $cutoverPending)}
    } finally {
        if ($published) { try { [IO.File]::Delete($displaced) } catch {} }
    }
}

function Read-RestorePayload([string]$id, [int]$index) {
    $stream = [IO.File]::Open($favoritesPath, 'Open', 'Read', [IO.FileShare]::Read -bor [IO.FileShare]::Delete)
    try {
        $reader = New-FavoriteJsonReader $stream
        try {
            $reader.MoveToContent() | Out-Null
            $reader.ReadStartElement()
            while ($reader.NodeType -eq [Xml.XmlNodeType]::Element -and $reader.LocalName -ne 'entries') { $reader.Skip() }
            if ($reader.GetAttribute('type') -ne 'array') { throw [IO.InvalidDataException]::new() }
            $reader.ReadStartElement()
            for ($i = 0; $i -lt $index -and $reader.NodeType -eq [Xml.XmlNodeType]::Element; $i++) { $reader.Skip() }
            if ($reader.GetAttribute('type') -ne 'object') { throw [IO.InvalidDataException]::new() }
            $reader.ReadStartElement()
            $recordId = ''
            $payload = $null
            while ($reader.NodeType -eq [Xml.XmlNodeType]::Element) {
                switch ($reader.LocalName) {
                    'id' { $recordId = $reader.ReadElementContentAsString() }
                    'payload' { $payload = Read-FavoriteFields $reader @{text='string';html='string';bitmap='string'} $false }
                    default { $reader.Skip() }
                }
            }
            if ($recordId -ne $id -or !($payload.text -or $payload.html -or $payload.bitmap)) { throw [IO.InvalidDataException]::new() }
            $payload
        } finally { $reader.Close() }
    } finally { $stream.Dispose() }
}

function Get-DisplayEntries($history, [array]$favorites) {
    $nativeById = @{}
    if ($history.Status -eq 'Success') {
        foreach ($nativeItem in $history.Items) {
            $nativeById[$nativeItem.Id] = $nativeItem
        }
    }
    $savedById = @{}
    foreach ($saved in $favorites) {
        $savedById[$saved.id] = $saved
        if ($saved.pinned -or !$nativeById.ContainsKey($saved.id)) {
            @{
                id = $saved.id; kind = $saved.entry.kind; text = [string]$saved.entry.text
                thumbnail = (Test-Thumbnail ([string]$saved.entry.thumbnail)); time = [string]$saved.entry.time
                favorite = $true; pinned = $saved.pinned; inHistory = $nativeById.ContainsKey($saved.id)
            }
        }
    }
    if ($history.Status -ne 'Success') { return }
    foreach ($nativeItem in $history.Items) {
        $saved = $savedById[$nativeItem.Id]
        if (!$saved -or !$saved.pinned) {
            $entry = if ($saved) {
                @{
                    id = $saved.id; kind = $saved.entry.kind; text = [string]$saved.entry.text
                    thumbnail = (Test-Thumbnail ([string]$saved.entry.thumbnail)); time = [string]$saved.entry.time
                }
            } else { Read-Entry $nativeItem }
            $entry.favorite = [bool]$saved
            $entry.pinned = $false
            $entry.inHistory = $true
            $entry
        }
    }
}

function Invoke-ClipboardAction {
    $history = Get-HistorySafely
    $item = if ($ItemId -and $history.Status -eq 'Success') {
        $history.Items | Where-Object { $_.Id -eq $ItemId } | Select-Object -First 1
    }
    if ($Action -eq 'copy' -and $item) {
        try { return @{status=[string]($clipboard::SetHistoryItemAsContent($item))} }
        catch { return @{status='WindowsFailed'} }
    }
    $writesFavorites = $Action -in @('favorite','pin','unpin','unfavorite','delete')
    $saved = Get-ActiveFavorites $writesFavorites $locked
    $result = @{status='Success'; historyStatus=[string]$history.Status; favoritesStatus=$saved.status}
    $favorites = @($saved.entries | Where-Object { $null -ne $_ })
    $favorite = $favorites | Where-Object { $ItemId -and $_.id -eq $ItemId } | Select-Object -First 1

    if ($writesFavorites -and $saved.status -notin @('Success','Missing') -and $Action -ne 'delete') {
        $result.status = 'FavoritesUnavailable'
    } else {
        switch ($Action) {
            'copy' {
                if ($saved.status -notin @('Success','Missing')) { $result.status = 'FavoritesUnavailable'; return $result }
                if (!$favorite) {
                    $result.status = if ($history.Status -eq 'Success') { 'ItemDeleted' } else { 'WindowsFailed' }
                    return $result
                }
                try {
                    $index = [Array]::IndexOf($favorites, $favorite)
                    $payload = Read-RestorePayload $ItemId $index
                } catch {
                    $result.status = 'RestoreFailed'
                    return $result
                }
                try { $result.status = Restore-Favorite @{payload=$payload} }
                catch { $result.status = 'RestoreFailed' }
                return $result
            }
            { $_ -in 'favorite', 'pin', 'unpin', 'unfavorite' } {
                if ($Action -eq 'unfavorite') {
                    if ($favorite) { $favorites = @($favorites | Where-Object { $_.id -ne $ItemId }) }
                } elseif (!$favorite) {
                    if (!$item) {
                        $result.status = if ($history.Status -eq 'Success') { 'ItemDeleted' } else { 'WindowsFailed' }
                    } else {
                        try { $favorites = @((Save-Entry $item ($Action -eq 'pin'))) + $favorites }
                        catch { $result.status = 'SaveFormatFailed' }
                    }
                } elseif ($Action -ne 'favorite') {
                    $favorite.pinned = $Action -eq 'pin'
                }
                if ($result.status -eq 'Success' -and ($Action -ne 'unfavorite' -or $favorite)) {
                    $commit = Write-Favorites $saved $favorites
                    $result.status = $commit.status
                    $result.recovery = $commit.recovery
                    $result.orphaned = $commit.orphaned
                    if ($commit.status -ne 'Success') { $favorites = @((Get-Favorites $favoritesPath $false).entries | Where-Object { $null -ne $_ }) }
                    else { $result.favoritesStatus = 'Success' }
                }
            }
            'delete' {
                $result.historyDelete = 'NotFound'
                $result.favoriteDelete = 'NotFound'
                $canCheckFavorites = $saved.status -in @('Success','Missing')
                if (!$canCheckFavorites) {
                    $result.historyDelete = 'NotAttempted'
                } elseif ($history.Status -ne 'Success') {
                    $result.historyDelete = 'Unavailable'
                } elseif ($item) {
                    try {
                        if (!$clipboard::DeleteItemFromHistory($item)) { throw [InvalidOperationException]::new() }
                        $result.historyDelete = 'Success'
                        $history = @{Status='Success'; Items=@($history.Items | Where-Object { $_.Id -ne $ItemId })}
                    } catch { $result.historyDelete = 'Failed' }
                }
                if (!$canCheckFavorites) {
                    $result.favoriteDelete = 'Unavailable'
                } elseif ($favorite) {
                    $remaining = @($favorites | Where-Object { $_.id -ne $ItemId })
                    $commit = Write-Favorites $saved $remaining
                    $result.favoriteDelete = $commit.status
                    $result.recovery = $commit.recovery
                    $result.orphaned = $commit.orphaned
                    if ($commit.status -eq 'Success') { $favorites = $remaining }
                    else { $favorites = @((Get-Favorites $favoritesPath $false).entries | Where-Object { $null -ne $_ }) }
                }
                if ($result.historyDelete -notin @('Success','NotFound') -or $result.favoriteDelete -notin @('Success','NotFound')) {
                    $result.status = 'DeleteIncomplete'
                } elseif ($result.historyDelete -eq 'NotFound' -and $result.favoriteDelete -eq 'NotFound') {
                    $result.status = 'ItemDeleted'
                }
            }
            'clear' {
                if ($history.Status -ne 'Success') { $result.status = 'WindowsFailed' }
                else {
                    try {
                        if (!$clipboard::ClearHistory()) { throw [InvalidOperationException]::new() }
                        $history = Get-HistorySafely
                        $result.historyStatus = [string]$history.Status
                        if ($history.Status -ne 'Success') { $result.status = 'ClearRefreshFailed' }
                    } catch { $result.status = 'ClearFailed' }
                }
            }
        }
    }

    $entries = @(Get-DisplayEntries $history $favorites)
    if ($history.Status -eq 'Success') { $result.historyCount = @($history.Items).Count }
    $result.entries = @($entries | Where-Object pinned) + @($entries | Where-Object { !$_.pinned })
    $result
}

$mutex = $null
$locked = $false
$favoritesPathStatus = 'ReadFailed'
try {
    if ($favoritesPath) {
        try { $favoritesPath = Resolve-FavoritesPath $favoritesPath }
        catch {
            $favoritesPath = ''
            $status = Get-FavoriteReadStatus $_
            if ($status -in @('AccessDenied','Locked')) { $favoritesPathStatus = $status }
        }
    }
    if ($favoritesPath -and $Action -in @('favorite','pin','unpin','unfavorite','delete')) {
        $mutex = New-FavoritesMutex
        $locked = Enter-FavoritesMutex $mutex
        if (!$locked) { '{"status":"Busy"}'; return }
    }
    $result = Invoke-ClipboardAction
    $json = ConvertTo-Json -InputObject $result -Compress -Depth 6 -WarningAction SilentlyContinue
    if ([Text.Encoding]::UTF8.GetByteCount($json) -gt 15MB -and $result.entries) {
        foreach ($entry in $result.entries) { $entry.thumbnail = '' }
        $result.previewsLimited = $true
        $json = ConvertTo-Json -InputObject $result -Compress -Depth 6 -WarningAction SilentlyContinue
    }
    if ([Text.Encoding]::UTF8.GetByteCount($json) -gt 15MB) {
        $result.Remove('entries')
        $result.listTooLarge = $true
        $json = ConvertTo-Json -InputObject $result -Compress -Depth 6
    }
    [Console]::WriteLine($json)
    # YASB retains the last jsonLines value in Process.data even after the popup closes.
    if ($PanelWidthPx -and $result.entries) { [Console]::WriteLine('{}') }
} catch {
    '{"status":"Error"}'
} finally {
    if ($locked) { $mutex.ReleaseMutex() }
    if ($mutex) { $mutex.Dispose() }
}
