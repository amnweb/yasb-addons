param(
    [Parameter(Mandatory)][ValidateSet('Inspect', 'Publish', 'Update')][string]$Operation,
    [Parameter(Mandatory)][string]$Destination,
    [ValidateSet('legacy', 'palette', 'missing')][string]$Source,
    [string]$Revision,
    [string]$Payload
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'StorePublication.ps1')
$utf8 = [Text.UTF8Encoding]::new($false, $true)
[Console]::OutputEncoding = $utf8
$appData = Join-Path $env:LOCALAPPDATA 'YASB'
$directory = Join-Path $appData 'data\scartoni.felidbar'
$receipt = Join-Path $directory 'appearance-migration.sha256'
$legacy = Join-Path $appData 'appearance.json'
$palette = Join-Path $appData 'color-scheme.txt'
$stage = $null
$work = $null
$originLock = $null
$mutex = $null
$locked = $false
$committedUpdate = $false
$status = 'unreadable or inaccessible'

function Get-Revision([byte[]]$Bytes) {
    $sha = [Security.Cryptography.SHA256]::Create()
    try { [BitConverter]::ToString($sha.ComputeHash($Bytes)).Replace('-', '').ToLowerInvariant() }
    finally { $sha.Dispose() }
}

function Read-Snapshot([string]$Path) {
    try {
        $bytes = [IO.File]::ReadAllBytes($Path)
    } catch {
        $cause = $_.Exception.GetBaseException()
        if ($cause -is [IO.FileNotFoundException] -or $cause -is [IO.DirectoryNotFoundException]) { return $null }
        throw
    }
    $start = if ($bytes.Length -ge 3 -and $bytes[0] -eq 239 -and $bytes[1] -eq 187 -and $bytes[2] -eq 191) { 3 } else { 0 }
    return @{ bytes = $bytes; revision = (Get-Revision $bytes); text = $utf8.GetString($bytes, $start, $bytes.Length - $start) }
}

function Assert-LocalPath([string]$Path) {
    try { $attributes = [IO.File]::GetAttributes($Path) }
    catch {
        $cause = $_.Exception.GetBaseException()
        if ($cause -is [IO.FileNotFoundException] -or $cause -is [IO.DirectoryNotFoundException]) { return }
        throw
    }
    if ($attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'Redirected appearance path' }
}

function Write-VerifiedStage([string]$Path, $Snapshot) {
    $stream = [IO.File]::Open($Path, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write, [IO.FileShare]::None)
    try {
        $stream.Write($Snapshot.bytes, 0, $Snapshot.bytes.Length)
        $stream.Flush($true)
    } finally { $stream.Dispose() }
    if ((Read-Snapshot $Path).revision -cne $Snapshot.revision) { throw 'Stage hash mismatch' }
}

try {
    if ([IO.Path]::GetFullPath($Destination) -ne (Join-Path $directory 'appearance.json')) {
        throw 'Invalid appearance destination'
    }
    @($appData, (Join-Path $appData 'data'), $directory, $Destination, $receipt) | ForEach-Object { Assert-LocalPath $_ }
    $mutex = [Threading.Mutex]::new($false, 'Local\YASB.Appearance')
    try { $locked = $mutex.WaitOne(3000) }
    catch [Threading.AbandonedMutexException] { $locked = $true }
    if (!$locked) { $status = 'conflict'; throw 'Appearance storage is busy' }
    $backup = "$Destination.cutover.backup"
    Assert-LocalPath $backup
    if ($null -ne (Read-Snapshot $backup)) { $status = 'conflict'; throw 'Interrupted appearance publication' }
    if ($Payload) {
        $resolved = [IO.Path]::GetFullPath($Payload)
        if ($resolved -notmatch ('^' + [Regex]::Escape($Destination) + '\.[a-z0-9]+-[a-z0-9]+\.tmp$')) {
            throw 'Invalid staged payload'
        }
        Assert-LocalPath $resolved
        $work = $resolved
    }

    $current = Read-Snapshot $Destination
    if ($Operation -eq 'Update') {
        $status = 'conflict'
        if ($null -eq $current -or $current.revision -cne $Revision) { throw 'Appearance destination changed' }
        $status = 'publication-failed'
        $candidate = Read-Snapshot $work
        if ($null -eq $candidate -or $candidate.text.TrimStart() -notmatch '^\{' -or
            $null -eq (ConvertFrom-Json -InputObject $candidate.text)) { throw 'Invalid appearance update' }
        $stage = Join-Path $directory ('.appearance-' + [Guid]::NewGuid().ToString('N') + '.tmp')
        Write-VerifiedStage $stage $candidate
        $sha = [Security.Cryptography.SHA256]::Create()
        try { $expected = [Convert]::ToBase64String($sha.ComputeHash($current.bytes)) }
        finally { $sha.Dispose() }
        if (!(Publish-StoreRevision $stage $Destination $backup $expected)) { $status = 'conflict'; throw 'Appearance destination changed' }
        $stage = $null
        if ((Read-Snapshot $Destination).revision -cne $candidate.revision) { $status = 'conflict'; throw 'Appearance destination changed' }
        [IO.File]::Delete($backup)
        $committedUpdate = $true
        $retained = Remove-RedundantStoreStage $directory '.appearance-*.tmp' '^\.appearance-[0-9a-f]{32}\.tmp$' $candidate.bytes
        $result = @{ status = 'updated'; text = $candidate.text; revision = $candidate.revision; orphaned = $retained }
    } elseif ($null -ne $current) {
        $result = @{ status = 'destination'; text = $current.text; revision = $current.revision }
    } elseif ($null -ne (Read-Snapshot $receipt)) {
        $result = @{ status = 'previously adopted destination missing' }
    } else {
        $origin = $legacy
        $sourceKind = 'legacy'
        $snapshot = Read-Snapshot $origin
        if ($null -eq $snapshot) {
            $origin = $palette
            $sourceKind = 'palette'
            $snapshot = Read-Snapshot $origin
        }
        if ($null -eq $snapshot) { $sourceKind = 'missing' }
        if ($Operation -eq 'Inspect') {
            $result = @{ status = $sourceKind; revision = $snapshot.revision; text = $snapshot.text }
        } else {
            $status = 'source changed before publication'
            if ($sourceKind -ne $Source -or [string]$snapshot.revision -cne [string]$Revision) { throw 'Source changed' }
            if ($null -ne $snapshot) {
                $originLock = [IO.File]::Open($origin, 'Open', 'Read', 'Read')
                if ((Read-Snapshot $origin).revision -cne $Revision) { throw 'Source changed' }
            }
            $status = 'could not publish preferences'
            $candidate = if ($Source -eq 'legacy') { $snapshot } else { Read-Snapshot $work }
            if ($null -eq $candidate) { throw 'Missing payload' }
            if ($Source -ne 'legacy' -and
                ($candidate.text.TrimStart() -notmatch '^\{' -or $null -eq (ConvertFrom-Json -InputObject $candidate.text))) {
                throw 'Invalid staged JSON'
            }
            [void][IO.Directory]::CreateDirectory($directory)
            $stage = Join-Path $directory ('.appearance-' + [Guid]::NewGuid().ToString('N') + '.tmp')
            Write-VerifiedStage $stage $candidate
            # File.Move fails if another writer has already published a file at the destination.
            [IO.File]::Move($stage, $Destination)
            $stage = $null
            $committed = Read-Snapshot $Destination
            if ($committed.revision -cne $candidate.revision) { throw 'Destination hash mismatch' }
            $result = @{ status = 'published'; text = $committed.text; revision = $committed.revision }
            try {
                $stage = Join-Path $directory ('.appearance-' + [Guid]::NewGuid().ToString('N') + '.tmp')
                $bytes = $utf8.GetBytes($committed.revision)
                Write-VerifiedStage $stage @{ bytes = $bytes; revision = (Get-Revision $bytes) }
                [IO.File]::Move($stage, $receipt)
                $stage = $null
            } catch { $result.receiptFailed = $true }
        }
    }
} catch {
    if ($_.Exception.GetBaseException() -is [Text.DecoderFallbackException]) { $status = 'invalid UTF-8' }
    $result = @{ status = $status }
} finally {
    if ($originLock) { $originLock.Dispose() }
    if ($Operation -eq 'Update' -and !$committedUpdate) { $work = $null }
    foreach ($temporary in @($stage, $work)) {
        if ($temporary) { try { [IO.File]::Delete($temporary) } catch {} }
    }
    if ($locked) { $mutex.ReleaseMutex() }
    if ($mutex) { $mutex.Dispose() }
}

$result | ConvertTo-Json -Compress
