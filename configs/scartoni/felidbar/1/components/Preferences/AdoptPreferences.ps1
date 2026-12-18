param([Parameter(Mandatory)][string]$Request)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '../../integrations/StorePublication.ps1')
$utf8 = [Text.UTF8Encoding]::new($false, $true)
[Console]::OutputEncoding = $utf8
$appData = [IO.Path]::GetFullPath((Join-Path $env:LOCALAPPDATA 'YASB'))
$dataRoot = Join-Path $appData 'data'
$widgetNames = @{
    'clock-reminders.json' = 'Clock'
    'notification-muted-apps.json' = 'Notifications'
    'control-center-cards.json' = 'ControlCenter'
    'hardware-monitor-indicators.json' = 'HardwareMonitor'
    'systray-view.txt' = 'Systray'
    'komorebi-layout-view.txt' = 'KomorebiLayout'
}

function Get-Revision([byte[]]$Bytes) {
    $sha = [Security.Cryptography.SHA256]::Create()
    try { [Convert]::ToBase64String($sha.ComputeHash($Bytes)) }
    finally { $sha.Dispose() }
}

function Test-Missing($ErrorRecord) {
    $cause = $ErrorRecord.Exception.GetBaseException()
    $cause -is [IO.FileNotFoundException] -or $cause -is [IO.DirectoryNotFoundException]
}

function Read-Snapshot([string]$Path) {
    try { $bytes = [IO.File]::ReadAllBytes($Path) }
    catch {
        if (Test-Missing $_) { return $null }
        throw
    }
    $start = if ($bytes.Length -ge 3 -and $bytes[0] -eq 239 -and $bytes[1] -eq 187 -and $bytes[2] -eq 191) { 3 } else { 0 }
    @{ bytes = $bytes; revision = (Get-Revision $bytes); text = $utf8.GetString($bytes, $start, $bytes.Length - $start) }
}

function Assert-LocalPath([string]$Path) {
    for ($part = $Path; $part -ne [IO.Path]::GetDirectoryName($appData); $part = [IO.Path]::GetDirectoryName($part)) {
        try { $attributes = [IO.File]::GetAttributes($part) }
        catch {
            if (Test-Missing $_) { continue }
            throw
        }
        if ($attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'Redirected preference path' }
    }
}

function Write-Stage([string]$Path, [byte[]]$Bytes, [string]$Revision) {
    $stream = [IO.File]::Open($Path, 'CreateNew', 'Write', 'None')
    try { $stream.Write($Bytes, 0, $Bytes.Length); $stream.Flush($true) }
    finally { $stream.Dispose() }
    if ((Read-Snapshot $Path).revision -cne $Revision) { throw 'Preference stage hash mismatch' }
}

function Write-Preference($Job, [string]$Path, $Current) {
    $edit = [IO.Path]::GetFullPath([string]$Job.edit)
    if ($edit -notmatch ('^' + [regex]::Escape($Path) + '\.edit-[a-z0-9]+-[a-z0-9]+\.json$')) {
        return @{status = 'inaccessible'}
    }
    Assert-LocalPath $edit
    $request = (Read-Snapshot $edit).text | ConvertFrom-Json
    if ($request.text -isnot [string] -or $request.expected -isnot [string] -or $request.missing -isnot [bool]) {
        return @{status = 'invalid'}
    }
    if (($null -eq $Current) -ne $request.missing -or ($Current -and $Current.text -cne $request.expected)) {
        return @{status = 'conflict'}
    }
    $backup = "$Path.cutover.backup"
    $stage = "$Path.$([guid]::NewGuid().ToString('N')).tmp"
    try {
        $bytes = $utf8.GetBytes($request.text)
        $revision = Get-Revision $bytes
        Write-Stage $stage $bytes $revision
        if ($Current) {
            if (!(Publish-StoreRevision $stage $Path $backup $Current.revision)) { return @{status = 'conflict'} }
        } else {
            [IO.File]::Move($stage, $Path)
        }
        if ((Read-Snapshot $Path).revision -cne $revision) { return @{status = 'conflict'} }
        if ($Current) { [IO.File]::Delete($backup) }
        $retained = Remove-RedundantStoreStage ([IO.Path]::GetDirectoryName($Path)) (([IO.Path]::GetFileName($Path)) + '.*.tmp') `
            ('^' + [regex]::Escape([IO.Path]::GetFileName($Path)) + '\.[0-9a-f]{32}\.tmp$') $bytes
        try { [IO.File]::Delete($edit) } catch { }
        @{status = 'destination'; text = $request.text; orphaned = $retained}
    }
    catch { @{status = 'publication-failed'} }
    finally { try { [IO.File]::Delete($stage) } catch { } }
}

function Invoke-Adoption($Job) {
    $source = $null
    $stage = $null
    $mutex = $null
    $locked = $false
    $receiptFailed = $false
    try {
        $path = [IO.Path]::GetFullPath([string]$Job.path)
        $name = [IO.Path]::GetFileName($path)
        $widget = $widgetNames[$name]
        $folder = Join-Path $dataRoot 'scartoni.felidbar'
        $guide = $name -eq 'getting-started.json' -and $path -eq (Join-Path $folder $name)
        if (!$guide -and (!$widget -or $path -ne (Join-Path $folder "$widget\$name"))) {
            return @{ status = 'inaccessible' }
        }
        Assert-LocalPath $path
        $key = (Get-Revision ($utf8.GetBytes($path.ToUpperInvariant()))).Replace('/', '_')
        $mutex = [Threading.Mutex]::new($false, "Local\YASB-Preference-$key")
        try { $locked = $mutex.WaitOne(3000) }
        catch [Threading.AbandonedMutexException] { $locked = $true }
        if (!$locked) { return @{status = 'conflict'} }
        $backup = "$path.cutover.backup"
        Assert-LocalPath $backup
        if ($null -ne (Read-Snapshot $backup)) { return @{status = 'conflict'} }
        $current = Read-Snapshot $path
        if ($Job.edit) { return (Write-Preference $Job $path $current) }
        if ($null -ne $current) {
            $alternate = if ($widget) { Join-Path $dataRoot "$widget\$name" }
            $divergence = $false
            if ($alternate) {
                try {
                    Assert-LocalPath $alternate
                    $loose = Read-Snapshot $alternate
                    $divergence = $loose -and $loose.revision -cne $current.revision
                } catch { $divergence = $true }
            }
            return @{ status = 'destination'; text = $current.text; looseConflict = $divergence }
        }
        if ($guide) { return @{status = 'missing'} }

        $receipt = "$path.migrated"
        Assert-LocalPath $receipt
        if ($null -ne (Read-Snapshot $receipt)) { return @{ status = 'conflict' } }
        $legacyPath = Join-Path $dataRoot "$widget\$name"
        Assert-LocalPath $legacyPath
        $loose = Read-Snapshot $legacyPath
        if ($null -eq $loose) { $legacyPath = Join-Path $appData $name }
        if (!$Job.revision) {
            $legacy = Read-Snapshot $legacyPath
            if ($null -eq $legacy) { return @{ status = 'missing' } }
            return @{ status = 'legacy'; text = $legacy.text; revision = $legacy.revision }
        }

        # This handle allows readers but prevents the validated source from being edited or replaced.
        $source = [IO.File]::Open($legacyPath, 'Open', 'Read', 'Read')
        $legacy = Read-Snapshot $legacyPath
        if ($legacy.revision -cne $Job.revision) { return @{ status = 'conflict' } }
        $directory = [IO.Path]::GetDirectoryName($path)
        [void][IO.Directory]::CreateDirectory($directory)
        $stage = Join-Path $directory ('.preference-' + [Guid]::NewGuid().ToString('N') + '.tmp')
        Write-Stage $stage $legacy.bytes $legacy.revision
        Assert-LocalPath $path
        # Publish on the same volume, without replacing a destination created by another writer.
        try { [IO.File]::Move($stage, $path) }
        catch {
            $current = Read-Snapshot $path
            if ($null -ne $current) { return @{ status = 'destination'; text = $current.text } }
            throw
        }
        $stage = $null
        $current = Read-Snapshot $path
        if ($current.revision -cne $legacy.revision) { return @{ status = 'conflict' } }
        try {
            $stage = Join-Path $directory ('.preference-' + [Guid]::NewGuid().ToString('N') + '.tmp')
            $bytes = $utf8.GetBytes($current.revision)
            Write-Stage $stage $bytes (Get-Revision $bytes)
            [IO.File]::Move($stage, $receipt)
            $stage = $null
        } catch {
            # The verified destination remains authoritative if the receipt cannot be written.
            $receiptFailed = $true
        }
        @{ status = 'destination'; text = $current.text; receiptFailed = [bool]$receiptFailed }
    } catch {
        $cause = $_.Exception.GetBaseException()
        if ($cause -is [Text.DecoderFallbackException]) { return @{ status = 'invalid' } }
        if (Test-Missing $_) { return @{ status = 'conflict' } }
        @{ status = 'inaccessible' }
    } finally {
        if ($source) { $source.Dispose() }
        if ($stage) { try { [IO.File]::Delete($stage) } catch {} }
        if ($locked) { $mutex.ReleaseMutex() }
        if ($mutex) { $mutex.Dispose() }
    }
}

$jobs = ConvertFrom-Json ([Uri]::UnescapeDataString($Request))
$results = @($jobs | ForEach-Object { Invoke-Adoption $_ })
$reply = $utf8.GetBytes((ConvertTo-Json -InputObject $results -Compress))
$stdout = [Console]::OpenStandardOutput()
$stdout.Write($reply, 0, $reply.Length)
$stdout.Flush()
