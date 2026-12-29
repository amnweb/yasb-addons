<#
.SYNOPSIS
    Reads and switches the display layout for the Displays widget.

.DESCRIPTION
    list           Prints the layout and every connected monitor as one line of JSON; an active monitor also has its mode, rotation, HDR state, the modes it offers and its native resolution.
    check LAYOUT   Asks Windows whether LAYOUT would work, without switching, then prints the state as list does.
    set LAYOUT     Switches to LAYOUT, then prints the new state as list does.
    mode ID WxH@RATE [LABEL]   Sets a monitor's resolution and refresh rate, and starts a 15-second timer that puts the old ones back unless keep ends it. LABEL is the text list reports for the change.
    rotate ID DEGREES [LABEL]  Turns a monitor to 0, 90, 180 or 270 degrees, with the same timer.
    keep ID                Saves the pending change: the monitor's current resolution, refresh rate and orientation, exactly as they are.
    revert ID              Puts back what the monitor had before the pending change.
    watch TOKEN            The timer mode and rotate start; not for direct use.
    restore                Returns every display to the configuration Windows has saved; takes no monitor id.
    hdr ID on|off          Turns HDR on or off on a monitor that supports it.
    main ID                Makes the monitor the main display, in one layout change that Windows applies whole or not at all, and saves.
    project MODE LABEL     Uses a Win+P mode (pc, clone, extend, second) with a timed rollback of the active topology.
    check COMMAND ...      Asks Windows whether a layout or one of the changes above would work, without changing anything;
                           check main asks SetDisplayConfig whether the whole moved layout would work.

    -StoreFile PATH        The widget's DataFolder path to pending.json. The old path is only inspected and archived.
                           A session mutex covers display changes and transaction completion. Moving the pending file
                           to recovery claims it before changing Windows again. An unfinished claim blocks further
                           changes and is never replayed.

    LAYOUT is extend, clone, only:ID, only:main or custom:ID,ID,... (those monitors, extended). On failure the
    script writes {"error": "..."} to the error output and exits with 1. Needs no admin rights. Runs in Windows
    PowerShell 5.1 and PowerShell 7.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory, Position = 0)]
    [ValidateSet('list', 'check', 'set', 'project', 'mode', 'rotate', 'keep', 'revert', 'hdr', 'main', 'restore', 'watch')]
    [string] $Command,
    [Parameter(Mandatory)][string] $StoreFile,
    [Parameter(Position = 1, ValueFromRemainingArguments)][string[]] $Rest = @()
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false)
# The commands that change one monitor's settings; check followed by one of them only asks Windows
$changes = 'mode', 'rotate', 'keep', 'revert', 'restore', 'hdr', 'main', 'project'
$appData = [IO.Path]::GetFullPath((Join-Path $env:LOCALAPPDATA 'YASB'))
$dataRoot = Join-Path $appData 'data'
$legacyFolder = Join-Path $dataRoot 'avodahrwx.displays'
$pendingPath = [IO.Path]::GetFullPath($StoreFile)
$installedPath = Join-Path $dataRoot 'scartoni.felidbar\Displays\pending.json'
$loosePath = Join-Path $dataRoot 'Displays\pending.json'
$alternatePath = if ($pendingPath -eq $installedPath) { $loosePath } else { $installedPath }
$recoveryPath = "$pendingPath.recovery"
# The log of what the timer and the stale check did, next to the pending file
$logPath = Join-Path (Split-Path -Parent $pendingPath) 'displays.log'
$keepMilliseconds = 15000
$deadTimerMilliseconds = 2000
$graceMilliseconds = 60000
$firstReadMilliseconds = 10000
$storageStatus = 'ready'

function Get-Now { [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds() }

# All callers hold the display session mutex.
function Write-Log([string] $Message) {
    $stage = "$logPath.$([guid]::NewGuid().ToString('N')).tmp"
    try {
        Assert-StoragePath $logPath
        $folder = Split-Path -Parent $logPath
        if (-not (Test-Path -LiteralPath $folder)) { New-Item -ItemType Directory -Path $folder -Force | Out-Null }
        $lines = @()
        if (Test-Path -LiteralPath $logPath) { $lines = @([IO.File]::ReadAllLines($logPath) | Where-Object { $_ -ne '' }) }
        $lines += '{0} {1}' -f [DateTimeOffset]::Now.ToString('yyyy-MM-dd HH:mm:ss zzz'), $Message
        if ($lines.Count -gt 50) { $lines = @($lines | Select-Object -Last 50) }
        Write-Bytes $stage ([Text.Encoding]::UTF8.GetBytes((($lines -join "`n") + "`n")))
        if ($null -ne (Get-StorageAttributes $logPath)) { [IO.File]::Replace($stage, $logPath, [NullString]::Value) }
        else { [IO.File]::Move($stage, $logPath) }
    }
    catch { }
    finally { try { [IO.File]::Delete($stage) } catch { } }
}

function Test-Missing($Failure) {
    $cause = $Failure.Exception.GetBaseException()
    $cause -is [IO.FileNotFoundException] -or $cause -is [IO.DirectoryNotFoundException]
}

function Get-StorageAttributes([string] $Path) {
    try { [IO.File]::GetAttributes($Path) }
    catch {
        if (-not (Test-Missing $_)) { throw }
    }
}

function Assert-StoragePath([string] $Path) {
    for ($part = $Path; $part -ne [IO.Path]::GetDirectoryName($appData); $part = [IO.Path]::GetDirectoryName($part)) {
        $attributes = Get-StorageAttributes $part
        if ($null -ne $attributes -and ($attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw "Redirected display storage: $part"
        }
    }
}

function Test-LegacyHelper {
    $session = [Diagnostics.Process]::GetCurrentProcess().SessionId
    $processes = Get-CimInstance Win32_Process -Filter "SessionId=$session AND (Name='powershell.exe' OR Name='pwsh.exe')" -OperationTimeoutSec 4
    foreach ($process in $processes) {
        if ($process.ProcessId -eq $PID) { continue }
        $line = $process.CommandLine
        # The widget and its watchdog use Windows PowerShell. An unreadable Windows PowerShell
        # process might be the old helper; a visible PowerShell 7 invocation can also be detected.
        if ((!$line -and $process.Name -eq 'powershell.exe') -or
            ($line -match '(?i)(?:^|[\s\"\\/])displays\.ps1(?:[\s\"]|$)' -and
                $line -notmatch '(?i)\s-StoreFile\s')) { return $true }
    }
    $false
}

function Write-Bytes([string] $Path, [byte[]] $Bytes) {
    $stream = [IO.File]::Open($Path, 'CreateNew', 'Write', 'None')
    try { $stream.Write($Bytes, 0, $Bytes.Length); $stream.Flush($true) }
    finally { $stream.Dispose() }
}

function Save-Diagnostic([string] $Source, [string] $Folder) {
    Assert-StoragePath $Source
    Assert-StoragePath $Folder
    $bytes = [IO.File]::ReadAllBytes($Source)
    $sha = [Security.Cryptography.SHA256]::Create()
    try {
        $digest = [BitConverter]::ToString($sha.ComputeHash($bytes)).Replace('-', '').ToLowerInvariant()
        $target = Join-Path $Folder ("$([IO.Path]::GetFileName($Source)).$digest")
        Assert-StoragePath $target
        [void][IO.Directory]::CreateDirectory($Folder)
        $stage = Join-Path $Folder ("archive.$([guid]::NewGuid().ToString('N')).tmp")
        try {
            if ($null -eq (Get-StorageAttributes $target)) {
                Write-Bytes $stage $bytes
                $staged = [BitConverter]::ToString($sha.ComputeHash([IO.File]::ReadAllBytes($stage))).Replace('-', '').ToLowerInvariant()
                if ($staged -cne $digest) { throw 'Display diagnostic staging hash mismatch' }
                [IO.File]::Move($stage, $target)
            }
            $saved = [BitConverter]::ToString($sha.ComputeHash([IO.File]::ReadAllBytes($target))).Replace('-', '').ToLowerInvariant()
            if ($saved -cne $digest) { throw 'Display diagnostic archive hash mismatch' }
        }
        finally { [IO.File]::Delete($stage) }
    }
    finally { $sha.Dispose() }
}

function Get-StorageStatus([bool] $Archive = $false) {
    if ($pendingPath -notin $installedPath, $loosePath) { return 'unavailable' }
    try {
        foreach ($path in $pendingPath, $recoveryPath, $alternatePath, "$alternatePath.recovery", $legacyFolder) {
            Assert-StoragePath $path
        }
        if (Test-LegacyHelper) { return 'legacy-busy' }
        $legacyPath = Join-Path $legacyFolder 'pending.json'
        Assert-StoragePath $legacyPath
        $legacy = Read-PendingFile $legacyPath $true
        if ($legacy.Status -eq 'unreadable') { return 'unavailable' }
        if ($legacy.Status -eq 'malformed') { return 'invalid' }
        if ($legacy.Status -eq 'ok') {
            if (Test-WatcherAlive $legacy.Pending) { return 'legacy-busy' }
            return 'uncertain'
        }
        foreach ($path in $recoveryPath, $alternatePath, "$alternatePath.recovery") {
            if ($null -ne (Get-StorageAttributes $path)) { return 'uncertain' }
        }
        $current = Read-PendingFile $pendingPath
        if ($current.Status -eq 'unreadable') { return 'unavailable' }
        if ($current.Status -eq 'malformed') {
            try { Save-Diagnostic $pendingPath (Join-Path (Split-Path -Parent $pendingPath) 'quarantine') } catch { }
            return 'invalid'
        }
        if ($Archive -and $null -ne (Get-StorageAttributes $legacyFolder)) {
            foreach ($path in [IO.Directory]::EnumerateFiles($legacyFolder)) {
                if ([IO.Path]::GetFileName($path) -match '^(displays\.log|pending\.json\.(bad(?:\..+)?|.+\.tmp|(?:.+\.)?recovery(?:\.json)?))$') {
                    Save-Diagnostic $path (Join-Path (Split-Path -Parent $pendingPath) 'legacy')
                }
            }
        }
        'ready'
    }
    catch { 'unavailable' }
}

function Invoke-Serialized([scriptblock] $Action) {
    $mutex = [Threading.Mutex]::new($false, 'Local\YASB.Displays.Transaction')
    $owned = $false
    try {
        try { $owned = $mutex.WaitOne(2000) }
        catch [Threading.AbandonedMutexException] { $owned = $true }
        if (!$owned) {
            $script:storageStatus = 'busy'
            throw 'Another display helper is finishing a transaction'
        }
        & $Action
    }
    finally {
        if ($owned) { $mutex.ReleaseMutex() }
        $mutex.Dispose()
    }
}

function Test-Number($Value) {
    $Value -is [int] -or $Value -is [long]
}

# A pending change from the file's text ({ token, id, label, deadline, revert, watcherPid, watcherStart }), or $null
# when the text isn't one
function ConvertTo-Pending([string] $Text, [bool] $Legacy = $false) {
    try { $raw = ConvertFrom-Json -InputObject $Text } catch { return $null }
    if ($null -eq $raw -or $raw -isnot [Management.Automation.PSCustomObject]) { return $null }
    $fields = @{}
    foreach ($property in $raw.PSObject.Properties) { $fields[$property.Name] = $property.Value }
    foreach ($name in 'token', 'id') {
        if (-not $fields.ContainsKey($name) -or $fields[$name] -isnot [string] -or $fields[$name] -eq '') { return $null }
    }
    if (-not $fields.ContainsKey('deadline') -or -not (Test-Number $fields['deadline'])) { return $null }
    $revert = if ($fields.ContainsKey('revert')) { $fields['revert'] } else { $null }
    if ($revert -isnot [array] -or $revert.Count -eq 0 -or @($revert | Where-Object { $_ -isnot [string] }).Count -gt 0) {
        return $null
    }
    $label = ''
    if ($fields.ContainsKey('label')) {
        if ($fields['label'] -isnot [string]) { return $null }
        $label = $fields['label']
    }
    $watcherPid = 0
    $watcherStart = [long]0
    if ($fields.ContainsKey('watcherPid')) {
        if (-not (Test-Number $fields['watcherPid']) -or -not $fields.ContainsKey('watcherStart') -or
            -not (Test-Number $fields['watcherStart'])) { return $null }
        $watcherPid = [int]$fields['watcherPid']
        $watcherStart = [long]$fields['watcherStart']
    }
    if (!$Legacy) {
        if ($fields['version'] -isnot [int] -or $fields['version'] -ne 1 -or $fields['token'] -cnotmatch '^[0-9a-f]{32}$' -or
            $watcherPid -le 0 -or $watcherStart -le 0 -or $fields['deadline'] -le 0) { return $null }
        switch -CaseSensitive ($revert[0]) {
            'mode' {
                if ($revert.Count -ne 3 -or $revert[1] -cne $fields['id'] -or $revert[2] -notmatch '^\d+x\d+@\d+$') { return $null }
            }
            'rotate' {
                if ($revert.Count -ne 3 -or $revert[1] -cne $fields['id'] -or $revert[2] -notin '0','90','180','270') { return $null }
            }
            'projection-snapshot' {
                if ($revert.Count -ne 3 -or $fields['id'] -cne 'projection' -or
                    $revert[1] -notmatch '^[A-Za-z0-9+/]+=*$' -or $revert[2] -notmatch '^[A-Za-z0-9+/]+=*$') { return $null }
            }
            default { return $null }
        }
    }
    [pscustomobject]@{ token = $fields['token']; id = $fields['id']; label = $label; deadline = [long]$fields['deadline']
        revert = [string[]]@($revert); watcherPid = $watcherPid; watcherStart = $watcherStart }
}

# What a pending file holds: Status none (no file), ok (Pending is the change), unreadable (there, but it couldn't be
# opened, such as while another program holds it) or malformed (there, but not a pending change)
function Read-PendingFile([string] $Path, [bool] $Legacy = $false) {
    try {
        # A polling watcher must not prevent the serialized helper from renaming the pending file.
        $share = [IO.FileShare]::Read -bor [IO.FileShare]::Delete
        $stream = [IO.FileStream]::new($Path, [IO.FileMode]::Open, [IO.FileAccess]::Read, $share)
        try { $text = [IO.StreamReader]::new($stream, [Text.UTF8Encoding]::new($false, $true), $false).ReadToEnd().TrimStart([char]0xfeff) }
        finally { $stream.Dispose() }
    }
    catch {
        $status = if (Test-Missing $_) { 'none' } elseif ($_.Exception.GetBaseException() -is [Text.DecoderFallbackException]) { 'malformed' } else { 'unreadable' }
        return [pscustomobject]@{ Status = $status; Pending = $null }
    }
    try { $pending = ConvertTo-Pending $text $Legacy } catch { $pending = $null }
    if ($null -eq $pending) { return [pscustomobject]@{ Status = 'malformed'; Pending = $null } }
    [pscustomobject]@{ Status = 'ok'; Pending = $pending }
}

# The pending change, or $null when there is none or it can't be read
function Read-Pending {
    (Read-PendingFile $pendingPath).Pending
}

# Writes the pending file, once and whole: a new file in the same folder is moved into place, so a reader never sees
# half of it. The move fails when a pending file is already there, so one change never overwrites another, and of two
# changes started together only one is recorded; the other gets 'A change is already waiting for Keep'
function Write-Pending($Pending) {
    $folder = Split-Path -Parent $pendingPath
    if (-not (Test-Path -LiteralPath $folder)) { New-Item -ItemType Directory -Path $folder -Force | Out-Null }
    $temporary = '{0}.{1}.tmp' -f $pendingPath, [Guid]::NewGuid().ToString('N')
    try {
        Write-Bytes $temporary ([Text.Encoding]::UTF8.GetBytes(($Pending | ConvertTo-Json -Compress -Depth 4)))
        for ($attempt = 0; ; $attempt++) {
            try {
                [IO.File]::Move($temporary, $pendingPath)
                return
            }
            catch {
                if (Test-Path -LiteralPath $pendingPath) { throw 'A change is already waiting for Keep' }
                # Held for a moment (a virus scan of the new file, say); the target is still free
                if ($attempt -ge 4) { throw }
                Start-Sleep -Milliseconds 50
            }
        }
    }
    finally { Remove-Item -LiteralPath $temporary -Force -ErrorAction SilentlyContinue }
}

# Deletes the pending file when it still holds this token; only for a change whose apply failed, where this helper is
# the only actor
function Remove-Pending([string] $Token) {
    $pending = Read-Pending
    if ($null -ne $pending -and $pending.token -eq $Token) { Remove-Item -LiteralPath $pendingPath -Force -ErrorAction SilentlyContinue }
}

# Leave a durable marker across a crash between the claim and Windows acknowledging the action.
# Only the owner of the session mutex can claim or complete it. A recovery file is never an input to rollback.
function Claim-Pending([string] $Token) {
    $pending = Read-Pending
    if ($null -eq $pending -or $pending.token -cne $Token) { return $null }
    [IO.File]::Move($pendingPath, $recoveryPath)
    $claimed = (Read-PendingFile $recoveryPath).Pending
    if ($null -eq $claimed -or $claimed.token -cne $Token) { throw 'The claimed display transaction changed' }
    $claimed
}

function Complete-Pending {
    [IO.File]::Delete($recoveryPath)
}

function Undo-Claim($Claimed) {
    Invoke-RevertSafely $Claimed
    Complete-Pending
}

# Starts the safety timer as its own hidden process, which outlives this helper and YASB, and returns the process
function Start-Watch([string] $Token) {
    $powershell = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $arguments = @('-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden',
        '-File', ('"' + $PSCommandPath + '"'), '-StoreFile', ('"' + $pendingPath + '"'), 'watch', $Token)
    Start-Process -FilePath $powershell -ArgumentList $arguments -WindowStyle Hidden -PassThru
}

# Starts a change's timer, then records the change, before it's applied: YASB may stop this helper as soon as the
# screens change. The file is written once, complete, with the timer's process id and start time, so a later list can
# tell whether the timer still runs. The timer waits up to 10 seconds for a file with its token; if this fails before
# the file is written (or another change's file got there first), there's nothing to delete, nothing is applied, and
# the timer exits by itself
function Start-Pending($Monitor, [string] $Label, [string[]] $Revert) {
    $token = [Guid]::NewGuid().ToString('N')
    $watcher = Start-Watch $token
    $watcherStart = (Get-Process -Id $watcher.Id).StartTime.ToFileTimeUtc()
    $pending = [ordered]@{ version = 1; token = $token; id = $Monitor.Id; label = $Label; deadline = (Get-Now) + $keepMilliseconds
        revert = $Revert; watcherPid = $watcher.Id; watcherStart = $watcherStart }
    Write-Pending $pending
    # A timer that already quit (it gave up waiting, or failed to start) would leave the change with nothing to put
    # it back: withdraw the file and apply nothing
    if ($watcher.HasExited) {
        Remove-Pending $token
        throw "The display change's safety timer didn't start, so nothing was changed"
    }
    $token
}

# Whether the pending change's timer (the same process id and start time) still runs
function Test-WatcherAlive($Pending) {
    if ($Pending.watcherPid -le 0) { return $false }
    $process = Get-Process -Id $Pending.watcherPid -ErrorAction SilentlyContinue
    if ($null -eq $process) { return $false }
    try { return $process.StartTime.ToFileTimeUtc() -eq $Pending.watcherStart }
    catch {
        if ($process.HasExited) { return $false }
        throw
    }
}

# The watchdog is normally independent of YASB. A missing watchdog permits a stale rollback only for an
# active transaction written by this version in this DataFolder, after the storage gate and under the mutex.
function Read-CurrentPending {
    $read = Read-PendingFile $pendingPath
    if ($read.Status -ne 'ok') { return $read }
    $found = $read.Pending
    try {
        if ($found.deadline + $deadTimerMilliseconds -ge (Get-Now) -or (Test-WatcherAlive $found)) { return $read }
        $claimed = Claim-Pending $found.token
        if ($null -ne $claimed) {
            Undo-Claim $claimed
            Write-Log "Put back a stale pending change ($($claimed.label)); its timer had stopped"
        }
    }
    catch {
        Write-Log "Couldn't finish a stale pending change ($($found.label)): $($_.Exception.Message)"
        $script:storageStatus = 'uncertain'
        return [pscustomobject]@{ Status = 'uncertain'; Pending = $null }
    }
    Read-PendingFile $pendingPath
}

# Refuses a new change while one waits for Keep, or while the pending file is there but can't be read
function Assert-NothingPending {
    if ((Read-PendingFile $pendingPath).Status -ne 'none') { throw 'A change is already waiting for Keep' }
}

$lockedMessage = 'Another program has the display settings file open; try again'

# The pending file, read again a few times while it's there but can't be opened
function Read-PendingPatiently {
    for ($attempt = 0; ; $attempt++) {
        $read = Read-PendingFile $pendingPath
        if ($read.Status -ne 'unreadable' -or $attempt -ge 4) { return $read }
        Start-Sleep -Milliseconds 100
    }
}

# The pending change for this monitor, or an error
function Get-PendingFor($Monitor) {
    $read = Read-PendingPatiently
    if ($read.Status -eq 'unreadable') { throw $lockedMessage }
    if ($read.Status -ne 'ok' -or $read.Pending.id -ne $Monitor.Id -or
        ($expectedToken -and $read.Pending.token -cne $expectedToken)) { throw "No change is waiting for Keep on $($Monitor.Name)" }
    $read.Pending
}

# Claims this monitor's pending change for keep or revert, or an error
function Get-ClaimedFor($Monitor) {
    $pending = Get-PendingFor $Monitor
    $claimed = Claim-Pending $pending.token
    if ($null -ne $claimed) { return $claimed }
    $read = Read-PendingPatiently
    if ($read.Status -eq 'unreadable' -or ($read.Status -eq 'ok' -and $read.Pending.token -eq $pending.token)) {
        throw $lockedMessage
    }
    throw "No change is waiting for Keep on $($Monitor.Name)"
}

# Applies a pending change's stored mode, rotation or projection snapshot without saving it.
function Invoke-Revert($Pending) {
    $revert = @($Pending.revert)
    Invoke-Change $revert[0] @($revert | Select-Object -Skip 1) $false $false
}

# Applies a claimed change's revert, trying again 3 times a second apart. If it still fails while the change's monitor
# is connected and on, returns every display to the configuration Windows has saved (only asks, for a check revert);
# with the monitor gone, there's nothing on screen to put back, so it only logs. Then throws the revert's error
function Invoke-RevertSafely($Pending) {
    $failure = $null
    for ($attempt = 0; $attempt -le 3; $attempt++) {
        if ($attempt -gt 0) { Start-Sleep -Seconds 1 }
        try {
            Invoke-Revert $Pending | Out-Null
            return
        }
        catch { $failure = $_ }
    }
    Write-Log "Couldn't put back the pending change ($($Pending.label)): $($failure.Exception.Message)"
    $present = $false
    try { $present = $Pending.id -eq 'projection' -or @(Read-Monitors | Where-Object { $_.Id -eq $Pending.id -and $_.Active }).Count -gt 0 } catch { }
    if (-not $present) {
        Write-Log "The pending change's monitor isn't connected and on, so the saved configuration wasn't restored"
        throw $failure
    }
    try {
        Restore-Saved $false
        Write-Log 'Returned every display to the saved configuration instead'
    }
    catch { Write-Log "Couldn't return the displays to the saved configuration either: $($_.Exception.Message)" }
    throw $failure
}

# The watchdog starts before publication and polls without the mutex. At expiry it rereads and claims under
# the mutex. A malformed, missing or different file is never replaced by an earlier in-memory snapshot.
function Invoke-Watch([string] $Token) {
    $startup = [Diagnostics.Stopwatch]::StartNew()
    $clock = [Diagnostics.Stopwatch]::new()
    while ($startup.ElapsedMilliseconds -lt $firstReadMilliseconds -or
        ($clock.IsRunning -and $clock.ElapsedMilliseconds -lt $keepMilliseconds + $graceMilliseconds)) {
        $read = Read-PendingFile $pendingPath
        if ($clock.IsRunning -and $read.Status -eq 'none') { return }
        if ($read.Status -eq 'ok') {
            if ($read.Pending.token -cne $Token) { return }
            $clock.Start()
            $left = [math]::Min($read.Pending.deadline - (Get-Now), $keepMilliseconds - $clock.ElapsedMilliseconds)
            if ($left -le 0) {
                try {
                    $ended = Invoke-Serialized {
                        $script:storageStatus = Get-StorageStatus
                        if ($script:storageStatus -ne 'ready') { return $false }
                        $claimed = Claim-Pending $Token
                        if ($null -ne $claimed) {
                            Undo-Claim $claimed
                            Write-Log "The timer put back the pending change ($($claimed.label))"
                        }
                        $true
                    }
                    if ($ended) { return }
                }
                catch {
                    if ($script:storageStatus -ne 'busy') { throw }
                }
            }
        }
        Start-Sleep -Milliseconds 200
    }
}

$displayConfig = @'
using System;
using System.Runtime.InteropServices;

public static class DisplayConfig
{
    public const uint QDC_ALL_PATHS = 0x1;
    public const uint QDC_ONLY_ACTIVE_PATHS = 0x2;
    public const uint SDC_TOPOLOGY_INTERNAL = 0x1;
    public const uint SDC_TOPOLOGY_CLONE = 0x2;
    public const uint SDC_TOPOLOGY_EXTEND = 0x4;
    public const uint SDC_TOPOLOGY_EXTERNAL = 0x8;
    public const uint SDC_TOPOLOGY_SUPPLIED = 0x10;
    public const uint SDC_USE_SUPPLIED_DISPLAY_CONFIG = 0x20;
    public const uint SDC_USE_DATABASE_CURRENT = 0xF;
    public const uint SDC_VALIDATE = 0x40;
    public const uint SDC_APPLY = 0x80;
    public const uint SDC_SAVE_TO_DATABASE = 0x200;
    public const uint SDC_ALLOW_CHANGES = 0x400;
    public const uint SDC_ALLOW_PATH_ORDER_CHANGES = 0x2000;
    public const uint PATH_ACTIVE = 0x1;
    public const uint MODE_SOURCE = 1;
    public const int ENUM_CURRENT_SETTINGS = -1;
    public const uint DM_INTERLACED = 0x2;
    public const uint DM_DISPLAYORIENTATION = 0x80;
    public const uint DM_PELSWIDTH = 0x80000;
    public const uint DM_PELSHEIGHT = 0x100000;
    public const uint DM_DISPLAYFREQUENCY = 0x400000;
    public const uint CDS_UPDATEREGISTRY = 0x1;
    public const uint CDS_TEST = 0x2;
    const uint MODE_IDX_INVALID = 0xFFFFFFFF;
    const int ERROR_INSUFFICIENT_BUFFER = 122;

    [StructLayout(LayoutKind.Sequential)]
    public struct LUID { public uint Low; public int High; }

    [StructLayout(LayoutKind.Sequential)]
    public struct SourceInfo { public LUID adapterId; public uint id; public uint modeInfoIdx; public uint statusFlags; }

    [StructLayout(LayoutKind.Sequential)]
    public struct Rational { public uint numerator; public uint denominator; }

    [StructLayout(LayoutKind.Sequential)]
    public struct TargetInfo
    {
        public LUID adapterId; public uint id; public uint modeInfoIdx; public uint outputTechnology;
        public uint rotation; public uint scaling; public Rational refreshRate; public uint scanLineOrdering;
        public int targetAvailable; public uint statusFlags;
    }

    [StructLayout(LayoutKind.Sequential)]
    public struct PathInfo { public SourceInfo sourceInfo; public TargetInfo targetInfo; public uint flags; }

    // Preserve the complete native mode union when snapshotting a projection change.
    [StructLayout(LayoutKind.Explicit, Size = 64)]
    public struct ModeInfo
    {
        [FieldOffset(0)] public uint infoType;
        [FieldOffset(4)] public uint id;
        [FieldOffset(8)] public LUID adapterId;
        [FieldOffset(16)] public ulong union0;
        [FieldOffset(24)] public ulong union1;
        [FieldOffset(32)] public ulong union2;
        [FieldOffset(40)] public ulong union3;
        [FieldOffset(48)] public ulong union4;
        [FieldOffset(56)] public ulong union5;
        [FieldOffset(28)] public int positionX;
        [FieldOffset(32)] public int positionY;
    }

    [StructLayout(LayoutKind.Sequential)]
    public struct DeviceInfoHeader { public uint type; public uint size; public LUID adapterId; public uint id; }

    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    public struct TargetName
    {
        public DeviceInfoHeader header; public uint flags; public uint outputTechnology;
        public ushort edidManufactureId; public ushort edidProductCodeId; public uint connectorInstance;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 64)] public string monitorFriendlyDeviceName;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string monitorDevicePath;
    }

    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    public struct SourceName
    {
        public DeviceInfoHeader header;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string viewGdiDeviceName;
    }

    [StructLayout(LayoutKind.Sequential)]
    public struct Rect { public int left; public int top; public int right; public int bottom; }

    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    public struct MonitorInfoEx
    {
        public uint size; public Rect monitor; public Rect work; public uint flags;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string device;
    }

    // DEVMODEW as a display uses it (220 bytes)
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    public struct DevMode
    {
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string deviceName;
        public ushort specVersion; public ushort driverVersion; public ushort size; public ushort driverExtra;
        public uint fields;
        public int positionX; public int positionY; public uint displayOrientation; public uint displayFixedOutput;
        public short color; public short duplex; public short yResolution; public short ttOption; public short collate;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string formName;
        public ushort logPixels; public uint bitsPerPel; public uint pelsWidth; public uint pelsHeight;
        public uint displayFlags; public uint displayFrequency;
        public uint icmMethod; public uint icmIntent; public uint mediaType; public uint ditherType;
        public uint reserved1; public uint reserved2; public uint panningWidth; public uint panningHeight;
    }

    // DISPLAYCONFIG_TARGET_PREFERRED_MODE: the header, then the preferred width and height (80 bytes in all)
    [StructLayout(LayoutKind.Explicit, Size = 80)]
    public struct PreferredMode
    {
        [FieldOffset(0)] public DeviceInfoHeader header;
        [FieldOffset(20)] public uint width;
        [FieldOffset(24)] public uint height;
    }

    // DISPLAYCONFIG_GET_ADVANCED_COLOR_INFO_2 (36 bytes); the older DISPLAYCONFIG_GET_ADVANCED_COLOR_INFO is its first
    // 32 bytes
    [StructLayout(LayoutKind.Sequential)]
    public struct ColorInfo
    {
        public DeviceInfoHeader header; public uint value; public uint colorEncoding; public uint bitsPerColorChannel;
        public uint activeColorMode;
    }

    public class Hdr { public bool Supported; public bool On; }

    // DISPLAYCONFIG_SET_HDR_STATE and DISPLAYCONFIG_SET_ADVANCED_COLOR_STATE: the header, then bit 0 on or off
    [StructLayout(LayoutKind.Sequential)]
    public struct ColorState { public DeviceInfoHeader header; public uint value; }

    delegate bool MonitorEnumProc(IntPtr monitor, IntPtr dc, IntPtr rect, IntPtr data);

    public class Config { public PathInfo[] Paths; public ModeInfo[] Modes; }

    [DllImport("user32.dll")]
    static extern int GetDisplayConfigBufferSizes(uint flags, out uint numPaths, out uint numModes);

    [DllImport("user32.dll")]
    static extern int QueryDisplayConfig(uint flags, ref uint numPaths, [Out] PathInfo[] paths, ref uint numModes,
        [Out] ModeInfo[] modes, IntPtr topology);

    [DllImport("user32.dll")]
    static extern int DisplayConfigGetDeviceInfo(ref TargetName request);

    [DllImport("user32.dll", EntryPoint = "DisplayConfigGetDeviceInfo")]
    static extern int DisplayConfigGetSourceName(ref SourceName request);

    [DllImport("user32.dll")]
    static extern bool EnumDisplayMonitors(IntPtr dc, IntPtr clip, MonitorEnumProc callback, IntPtr data);

    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    static extern bool GetMonitorInfoW(IntPtr monitor, ref MonitorInfoEx info);

    [DllImport("user32.dll")]
    static extern int SetDisplayConfig(uint numPaths, [In] PathInfo[] paths, uint numModes, [In] ModeInfo[] modes,
        uint flags);

    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    static extern bool EnumDisplaySettingsW(string deviceName, int modeNum, ref DevMode mode);

    [DllImport("user32.dll", EntryPoint = "DisplayConfigGetDeviceInfo")]
    static extern int DisplayConfigGetPreferredMode(ref PreferredMode request);

    [DllImport("user32.dll", EntryPoint = "DisplayConfigGetDeviceInfo")]
    static extern int DisplayConfigGetColorInfo(ref ColorInfo request);

    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    static extern int ChangeDisplaySettingsExW(string deviceName, ref DevMode mode, IntPtr window, uint flags, IntPtr param);

    [DllImport("user32.dll")]
    static extern int DisplayConfigSetDeviceInfo(ref ColorState request);

    public static Config Query(uint flags)
    {
        for (int attempt = 0; attempt < 5; attempt++)
        {
            uint numPaths, numModes;
            int result = GetDisplayConfigBufferSizes(flags, out numPaths, out numModes);
            if (result != 0)
                throw new InvalidOperationException("GetDisplayConfigBufferSizes failed with code " + result);
            PathInfo[] paths = new PathInfo[numPaths];
            ModeInfo[] modes = new ModeInfo[numModes];
            result = QueryDisplayConfig(flags, ref numPaths, paths, ref numModes, modes, IntPtr.Zero);
            if (result == ERROR_INSUFFICIENT_BUFFER)
                continue;
            if (result != 0)
                throw new InvalidOperationException("QueryDisplayConfig failed with code " + result);
            Array.Resize(ref paths, (int)numPaths);
            Array.Resize(ref modes, (int)numModes);
            Config config = new Config();
            config.Paths = paths;
            config.Modes = modes;
            return config;
        }
        throw new InvalidOperationException("The display configuration kept changing while it was read");
    }

    public static TargetName GetTargetName(LUID adapterId, uint targetId)
    {
        TargetName request = new TargetName();
        request.header.type = 2; // DISPLAYCONFIG_DEVICE_INFO_GET_TARGET_NAME
        request.header.size = (uint)Marshal.SizeOf(typeof(TargetName));
        request.header.adapterId = adapterId;
        request.header.id = targetId;
        int result = DisplayConfigGetDeviceInfo(ref request);
        if (result != 0)
            throw new InvalidOperationException("DisplayConfigGetDeviceInfo failed with code " + result);
        return request;
    }

    // The GDI name of a source, such as \\.\DISPLAY1, or "" when Windows has none for it
    public static string GetGdiName(LUID adapterId, uint sourceId)
    {
        SourceName request = new SourceName();
        request.header.type = 1; // DISPLAYCONFIG_DEVICE_INFO_GET_SOURCE_NAME
        request.header.size = (uint)Marshal.SizeOf(typeof(SourceName));
        request.header.adapterId = adapterId;
        request.header.id = sourceId;
        return DisplayConfigGetSourceName(ref request) == 0 ? request.viewGdiDeviceName : "";
    }

    // The HMONITOR (as a number) of the display a source shows, or 0 when Windows has none for it
    public static long GetMonitorHandle(LUID adapterId, uint sourceId)
    {
        string wanted = GetGdiName(adapterId, sourceId);
        if (wanted == "")
            return 0;
        long found = 0;
        MonitorEnumProc callback = delegate(IntPtr monitor, IntPtr dc, IntPtr rect, IntPtr data)
        {
            MonitorInfoEx info = new MonitorInfoEx();
            info.size = (uint)Marshal.SizeOf(typeof(MonitorInfoEx));
            if (GetMonitorInfoW(monitor, ref info) && info.device == wanted)
            {
                found = monitor.ToInt64();
                return false;
            }
            return true;
        };
        EnumDisplayMonitors(IntPtr.Zero, IntPtr.Zero, callback, IntPtr.Zero);
        GC.KeepAlive(callback);
        return found;
    }

    public static DevMode NewDevMode()
    {
        DevMode mode = new DevMode();
        mode.size = (ushort)Marshal.SizeOf(typeof(DevMode));
        return mode;
    }

    // The current settings of a source, by its GDI name
    public static DevMode GetSettings(string device, int which)
    {
        DevMode mode = NewDevMode();
        if (!EnumDisplaySettingsW(device, which, ref mode))
            throw new InvalidOperationException("Windows has no current settings for " + device);
        return mode;
    }

    // Every mode Windows offers the source
    public static DevMode[] ListModes(string device)
    {
        System.Collections.Generic.List<DevMode> modes = new System.Collections.Generic.List<DevMode>();
        for (int index = 0; ; index++)
        {
            DevMode mode = NewDevMode();
            if (!EnumDisplaySettingsW(device, index, ref mode))
                break;
            modes.Add(mode);
        }
        return modes.ToArray();
    }

    // A mode's width and height as the monitor stands unrotated: a portrait orientation (1 or 3) swaps them
    public static uint[] Upright(DevMode mode)
    {
        bool tall = mode.displayOrientation == 1 || mode.displayOrientation == 3;
        return tall ? new uint[] { mode.pelsHeight, mode.pelsWidth } : new uint[] { mode.pelsWidth, mode.pelsHeight };
    }

    // The monitor's own preferred resolution, or null when Windows doesn't say
    public static uint[] GetPreferredSize(LUID adapterId, uint targetId)
    {
        PreferredMode request = new PreferredMode();
        request.header.type = 3; // DISPLAYCONFIG_DEVICE_INFO_GET_TARGET_PREFERRED_MODE
        request.header.size = (uint)Marshal.SizeOf(typeof(PreferredMode));
        request.header.adapterId = adapterId;
        request.header.id = targetId;
        if (DisplayConfigGetPreferredMode(ref request) != 0 || request.width == 0 || request.height == 0)
            return null;
        return new uint[] { request.width, request.height };
    }

    // Whether the monitor supports HDR and has it on. Windows 11 24H2 and later answer type 15
    // (GET_ADVANCED_COLOR_INFO_2: bit 4 highDynamicRangeSupported, bit 5 highDynamicRangeUserEnabled); older ones
    // type 9 (GET_ADVANCED_COLOR_INFO: bit 0 advancedColorSupported, bit 1 advancedColorEnabled)
    public static Hdr GetHdr(LUID adapterId, uint targetId)
    {
        Hdr hdr = new Hdr();
        ColorInfo request = new ColorInfo();
        request.header.type = 15;
        request.header.size = (uint)Marshal.SizeOf(typeof(ColorInfo));
        request.header.adapterId = adapterId;
        request.header.id = targetId;
        if (DisplayConfigGetColorInfo(ref request) == 0)
        {
            hdr.Supported = (request.value & 0x10) != 0;
            hdr.On = (request.value & 0x20) != 0;
            return hdr;
        }
        request = new ColorInfo();
        request.header.type = 9;
        request.header.size = 32;
        request.header.adapterId = adapterId;
        request.header.id = targetId;
        if (DisplayConfigGetColorInfo(ref request) == 0)
        {
            hdr.Supported = (request.value & 0x1) != 0;
            hdr.On = (request.value & 0x2) != 0;
        }
        return hdr;
    }

    // Sets a source's mode: flags 0 changes it until it's saved or put back, CDS_TEST only asks Windows,
    // CDS_UPDATEREGISTRY changes and saves it. 0 means it worked; otherwise a DISP_CHANGE code
    public static int ChangeSettings(string device, DevMode mode, uint flags)
    {
        return ChangeDisplaySettingsExW(device, ref mode, IntPtr.Zero, flags, IntPtr.Zero);
    }

    // The mode with a new resolution and rate, given as the unrotated monitor's; a monitor in portrait takes them swapped
    public static DevMode Sized(DevMode mode, uint width, uint height, uint rate)
    {
        if (mode.displayOrientation == 1 || mode.displayOrientation == 3)
        {
            uint swap = width;
            width = height;
            height = swap;
        }
        mode.pelsWidth = width;
        mode.pelsHeight = height;
        mode.displayFrequency = rate;
        mode.fields = DM_PELSWIDTH | DM_PELSHEIGHT | DM_DISPLAYFREQUENCY;
        return mode;
    }

    // The mode turned to an orientation (0 to 3, DMDO_DEFAULT to DMDO_270), its sides swapped when that changes
    // between landscape and portrait
    public static DevMode Rotated(DevMode mode, uint orientation)
    {
        bool wasTall = mode.displayOrientation == 1 || mode.displayOrientation == 3;
        bool isTall = orientation == 1 || orientation == 3;
        if (wasTall != isTall)
        {
            uint swap = mode.pelsWidth;
            mode.pelsWidth = mode.pelsHeight;
            mode.pelsHeight = swap;
        }
        mode.displayOrientation = orientation;
        mode.fields = DM_DISPLAYORIENTATION | DM_PELSWIDTH | DM_PELSHEIGHT;
        return mode;
    }

    // The mode with the fields that keep or put back a resolution, rate and orientation
    public static DevMode Whole(DevMode mode)
    {
        mode.fields = DM_PELSWIDTH | DM_PELSHEIGHT | DM_DISPLAYFREQUENCY | DM_DISPLAYORIENTATION;
        return mode;
    }

    // Turns HDR on or off: type 16 (SET_HDR_STATE, Windows 11 24H2 and later), then type 10
    // (SET_ADVANCED_COLOR_STATE). 0 means it worked; otherwise the second call's code
    public static int SetHdr(LUID adapterId, uint targetId, bool on)
    {
        ColorState request = new ColorState();
        request.header.type = 16;
        request.header.size = (uint)Marshal.SizeOf(typeof(ColorState));
        request.header.adapterId = adapterId;
        request.header.id = targetId;
        request.value = on ? 1u : 0u;
        if (DisplayConfigSetDeviceInfo(ref request) == 0)
            return 0;
        request.header.type = 10;
        return DisplayConfigSetDeviceInfo(ref request);
    }

    // The path turned on, with no modes, so Windows picks each monitor's mode and position
    public static PathInfo Activated(PathInfo path)
    {
        path.flags = PATH_ACTIVE;
        path.sourceInfo.modeInfoIdx = MODE_IDX_INVALID;
        path.targetInfo.modeInfoIdx = MODE_IDX_INVALID;
        return path;
    }

    public static int Set(PathInfo[] paths, uint flags)
    {
        uint count = paths == null ? 0u : (uint)paths.Length;
        return SetDisplayConfig(count, paths, 0, null, flags);
    }

    static string Pack<T>(T[] values) where T : struct
    {
        int size = Marshal.SizeOf(typeof(T));
        byte[] bytes = new byte[values.Length * size];
        IntPtr buffer = Marshal.AllocHGlobal(bytes.Length);
        try {
            for (int i = 0; i < values.Length; i++)
                Marshal.StructureToPtr(values[i], IntPtr.Add(buffer, i * size), false);
            Marshal.Copy(buffer, bytes, 0, bytes.Length);
            return Convert.ToBase64String(bytes);
        }
        finally { Marshal.FreeHGlobal(buffer); }
    }

    static T[] Unpack<T>(string text) where T : struct
    {
        byte[] bytes = Convert.FromBase64String(text);
        int size = Marshal.SizeOf(typeof(T));
        if (bytes.Length == 0 || bytes.Length % size != 0)
            throw new ArgumentException("Invalid display snapshot");
        T[] values = new T[bytes.Length / size];
        IntPtr buffer = Marshal.AllocHGlobal(bytes.Length);
        try {
            Marshal.Copy(bytes, 0, buffer, bytes.Length);
            for (int i = 0; i < values.Length; i++)
                values[i] = (T)Marshal.PtrToStructure(IntPtr.Add(buffer, i * size), typeof(T));
            return values;
        }
        finally { Marshal.FreeHGlobal(buffer); }
    }

    public static string[] ProjectionSnapshot()
    {
        Config config = Query(QDC_ONLY_ACTIVE_PATHS);
        return new string[] { Pack(config.Paths), Pack(config.Modes) };
    }

    public static int RestoreProjection(string pathsText, string modesText, bool validate)
    {
        PathInfo[] paths = Unpack<PathInfo>(pathsText);
        ModeInfo[] modes = Unpack<ModeInfo>(modesText);
        uint flags = SDC_USE_SUPPLIED_DISPLAY_CONFIG | (validate ? SDC_VALIDATE : (SDC_APPLY | SDC_SAVE_TO_DATABASE));
        return SetDisplayConfig((uint)paths.Length, paths, (uint)modes.Length, modes, flags);
    }

    // Returns to the configuration Windows has saved (or, with validate, only checks that it could). 0 means it
    // worked; otherwise an ERROR_ code
    public static int Restore(bool validate)
    {
        uint flags = SDC_USE_DATABASE_CURRENT | (validate ? SDC_VALIDATE : SDC_APPLY);
        return SetDisplayConfig(0, null, 0, null, flags);
    }

    // Shifts every source by -dx,-dy, so the one that was at dx,dy sits at 0,0 and is the main display, and applies
    // (and saves) or only validates exactly that: positions change, nothing else
    public static int MoveSources(Config config, int dx, int dy, bool validate)
    {
        ModeInfo[] modes = (ModeInfo[])config.Modes.Clone();
        for (int i = 0; i < modes.Length; i++)
        {
            if (modes[i].infoType != MODE_SOURCE)
                continue;
            modes[i].positionX -= dx;
            modes[i].positionY -= dy;
        }
        uint flags = SDC_USE_SUPPLIED_DISPLAY_CONFIG | (validate ? SDC_VALIDATE : (SDC_APPLY | SDC_SAVE_TO_DATABASE));
        return SetDisplayConfig((uint)config.Paths.Length, config.Paths, (uint)modes.Length, modes, flags);
    }
}
'@

# DISPLAYCONFIG_VIDEO_OUTPUT_TECHNOLOGY values, as the names the popup shows
$connections = @{ 0 = 'VGA'; 4 = 'DVI'; 5 = 'HDMI'; 6 = 'Internal'; 10 = 'DisplayPort'; 11 = 'Internal'; 13 = 'Internal'
    15 = 'Wireless'; 18 = 'USB-C' }

function Get-Connection([uint32] $Technology) {
    if ($Technology -eq [uint32]2147483648) { return 'Internal' }
    if ($Technology -le 100 -and $connections.ContainsKey([int]$Technology)) { return $connections[[int]$Technology] }
    ''
}

# An adapter and an id, from a path's sourceInfo or targetInfo
function Get-Key($Info) {
    '{0}:{1}:{2}' -f $Info.adapterId.Low, $Info.adapterId.High, $Info.id
}

# \\?\DISPLAY#DEL4321#5&2a1b3c&0&UID4354#{guid} as DISPLAY\DEL4321\5&2A1B3C&0&UID4354, the form WMI names it by
function Get-DeviceKey([string] $DevicePath) {
    $parts = @(($DevicePath -replace '^\\\\\?\\', '') -split '#')
    if ($parts.Count -lt 3) { return '' }
    ($parts[0..2] -join '\').ToUpperInvariant()
}

# Each monitor's EDID serial number, by its device key
function Read-Serials {
    $serials = @{}
    foreach ($monitor in @(Get-CimInstance -Namespace root/wmi -ClassName WmiMonitorID -ErrorAction SilentlyContinue)) {
        $serial = -join @($monitor.SerialNumberID | Where-Object { $_ -ne 0 } | ForEach-Object { [char]$_ })
        $serials[($monitor.InstanceName -replace '_\d+$', '').ToUpperInvariant()] = $serial.Trim()
    }
    $serials
}

# The EDID's maker and product code with its serial, which stays the same on any port; the device path without a
# serial, which changes with the port
function Get-MonitorId([string] $DeviceKey, [hashtable] $Serials, [string] $TargetKey) {
    if ($DeviceKey -eq '') { return 'target-' + ($TargetKey -replace ':', '-') }
    $parts = $DeviceKey -split '\\'
    $serial = if ($Serials.ContainsKey($DeviceKey)) { $Serials[$DeviceKey] } else { '' }
    $id = if ($serial -ne '' -and $serial -ne '0') { "$($parts[1])-$serial" } else { $parts[1..2] -join '-' }
    $id -replace '[^A-Za-z0-9._&-]', '_'
}

# Every connected monitor, in Windows' order, with whether it's on and whether it's the main display
function Read-Monitors {
    $all = [DisplayConfig]::Query([DisplayConfig]::QDC_ALL_PATHS)
    $active = [DisplayConfig]::Query([DisplayConfig]::QDC_ONLY_ACTIVE_PATHS)
    $serials = Read-Serials
    $seen = @{}
    $monitors = foreach ($path in $all.Paths) {
        $target = $path.targetInfo
        if ($target.targetAvailable -eq 0) { continue }
        $key = Get-Key $target
        if ($seen.ContainsKey($key)) { continue }
        $seen[$key] = $true
        $name = [DisplayConfig]::GetTargetName($target.adapterId, $target.id)
        $activePath = @($active.Paths | Where-Object { (Get-Key $_.targetInfo) -eq $key }) | Select-Object -First 1
        $isMain = $false
        $handle = [int64]0
        $gdi = ''
        $hz = 0
        if ($null -ne $activePath) {
            $handle = [DisplayConfig]::GetMonitorHandle($activePath.sourceInfo.adapterId, $activePath.sourceInfo.id)
            $gdi = [DisplayConfig]::GetGdiName($activePath.sourceInfo.adapterId, $activePath.sourceInfo.id)
            $refresh = $activePath.targetInfo.refreshRate
            if ($refresh.denominator -ne 0) { $hz = [math]::Round($refresh.numerator / $refresh.denominator, 2) }
            $index = $activePath.sourceInfo.modeInfoIdx
            if ($index -lt $active.Modes.Count) {
                $mode = $active.Modes[$index]
                $isMain = $mode.infoType -eq [DisplayConfig]::MODE_SOURCE -and $mode.positionX -eq 0 -and $mode.positionY -eq 0
            }
        }
        [pscustomobject]@{
            Id         = Get-MonitorId (Get-DeviceKey $name.monitorDevicePath) $serials $key
            Name       = "$($name.monitorFriendlyDeviceName)".Trim()
            Connection = Get-Connection $target.outputTechnology
            Active     = $null -ne $activePath
            Main       = $isMain
            Handle     = $handle
            Gdi        = $gdi
            Hz         = $hz
            Target     = $target
            TargetKey = $key
            AdapterHigh = $target.adapterId.High
            AdapterLow = $target.adapterId.Low
            TargetId   = $target.id
        }
    }
    # A fixed order, whatever the paths' order says, so the tiles and cards don't move after a switch
    $sorted = @($monitors | Sort-Object -Property AdapterHigh, AdapterLow, TargetId)
    # Two monitors with the same EDID serial get the same id; every one after the first adds its target id
    $usedIds = @{}
    foreach ($monitor in $sorted) {
        if ($usedIds.ContainsKey($monitor.Id)) { $monitor.Id = "$($monitor.Id)-$($monitor.TargetId)" }
        $usedIds[$monitor.Id] = $true
    }
    $sorted
}

# extend: every active path has its own source; clone: they share one; single: one path is active
function Read-Layout {
    $paths = @([DisplayConfig]::Query([DisplayConfig]::QDC_ONLY_ACTIVE_PATHS).Paths)
    if ($paths.Count -eq 0) { return 'other' }
    if ($paths.Count -eq 1) { return 'single' }
    $sources = @($paths | ForEach-Object { Get-Key $_.sourceInfo } | Sort-Object -Unique)
    if ($sources.Count -eq $paths.Count) { return 'extend' }
    if ($sources.Count -eq 1) { return 'clone' }
    'other'
}

# An active monitor's mode, rotation, HDR, the modes it offers (each resolution once, largest first, with its whole-
# number refresh rates, highest first) and its native resolution. Widths and heights are the unrotated monitor's
function Read-Display($Monitor) {
    $current = [DisplayConfig]::GetSettings($Monitor.Gdi, [DisplayConfig]::ENUM_CURRENT_SETTINGS)
    $size = [DisplayConfig]::Upright($current)
    $table = @{}
    foreach ($mode in [DisplayConfig]::ListModes($Monitor.Gdi)) {
        if (($mode.displayFlags -band [DisplayConfig]::DM_INTERLACED) -ne 0 -or $mode.displayFrequency -le 1) { continue }
        $sides = [DisplayConfig]::Upright($mode)
        $key = '{0}x{1}' -f $sides[0], $sides[1]
        if (-not $table.ContainsKey($key)) {
            $table[$key] = @{ Width = [int]$sides[0]; Height = [int]$sides[1]; Rates = @{} }
        }
        $table[$key].Rates[[int]$mode.displayFrequency] = $true
    }
    $modes = @($table.Values |
        Sort-Object -Property @{ Expression = { $_.Width * $_.Height }; Descending = $true },
            @{ Expression = { $_.Width }; Descending = $true } |
        ForEach-Object {
            [ordered]@{ width = $_.Width; height = $_.Height; rates = @($_.Rates.Keys | Sort-Object -Descending) }
        })
    $preferred = [DisplayConfig]::GetPreferredSize($Monitor.Target.adapterId, $Monitor.Target.id)
    $native = if ($null -ne $preferred) { [ordered]@{ width = [int]$preferred[0]; height = [int]$preferred[1] } }
        elseif ($modes.Count -gt 0) { [ordered]@{ width = $modes[0].width; height = $modes[0].height } }
        else { $null }
    $hdr = [DisplayConfig]::GetHdr($Monitor.Target.adapterId, $Monitor.Target.id)
    $rate = [int]$current.displayFrequency
    [ordered]@{
        mode     = [ordered]@{ width = [int]$size[0]; height = [int]$size[1]; hz = $(if ($Monitor.Hz -gt 0) { $Monitor.Hz } else { $rate }); rate = $rate }
        rotation = [int]$current.displayOrientation * 90
        hdr      = [ordered]@{ supported = $hdr.Supported; on = $hdr.On }
        modes    = $modes
        native   = $native
    }
}

function Get-State {
    $pending = $null
    if ($script:storageStatus -eq 'ready') {
        $current = if ($Command -eq 'list') { Read-CurrentPending } else { Read-PendingFile $pendingPath }
        switch ($current.Status) {
            'ok' {
                $pending = [ordered]@{ id = $current.Pending.id; label = $current.Pending.label
                    deadline = $current.Pending.deadline; token = $current.Pending.token }
            }
            'malformed' { $script:storageStatus = 'invalid' }
            'unreadable' { $script:storageStatus = 'unavailable' }
        }
    }
    # Do not expose the direct brightness/contrast controls while display storage is blocked.
    $monitors = @(if ($script:storageStatus -eq 'ready') { Read-Monitors })
    [ordered]@{
        layout   = Read-Layout
        monitors = @($monitors | ForEach-Object {
                $entry = [ordered]@{ id = $_.Id; name = $_.Name; connection = $_.Connection; active = $_.Active; main = $_.Main
                    hmonitor = $_.Handle }
                if ($_.Active -and $_.Gdi -ne '') {
                    # One monitor Windows can't read right now (a mode change in progress) loses its display fields
                    # instead of turning the whole state into an error
                    $monitor = $_
                    try {
                        $display = Read-Display $monitor
                        foreach ($key in $display.Keys) { $entry[$key] = $display[$key] }
                    }
                    catch {
                        [Console]::Error.WriteLine("Displays: couldn't read the settings of $($monitor.Name): $($_.Exception.Message)")
                    }
                }
                $entry
            })
        pending  = $pending
        storage  = $script:storageStatus
    }
}

# The ids of the monitors a layout turns on
function Resolve-Layout([string] $Value, $Monitors) {
    if ($Value -eq 'only:main') {
        $main = @(@($Monitors | Where-Object { $_.Main }) + @($Monitors | Where-Object { $_.Active })) | Select-Object -First 1
        if ($null -eq $main) { throw 'No monitor is on' }
        return , @($main.Id)
    }
    if ($Value -match '^only:(.+)$') { return , @($Matches[1]) }
    if ($Value -match '^custom:(.+)$') { return , @($Matches[1] -split ',' | Where-Object { $_ -ne '' }) }
    throw "Unknown layout: $Value"
}

# Switches to the layout, or with Validate asks Windows whether it would work
function Invoke-Layout([string] $Value, [bool] $Validate) {
    Assert-NothingPending
    $action = if ($Validate) { [DisplayConfig]::SDC_VALIDATE } else { [DisplayConfig]::SDC_APPLY }
    if ($Value -eq 'extend' -or $Value -eq 'clone') {
        # Windows' stored layout for these monitors, as Win+P uses
        $topology = if ($Value -eq 'extend') { [DisplayConfig]::SDC_TOPOLOGY_EXTEND } else { [DisplayConfig]::SDC_TOPOLOGY_CLONE }
        $result = [DisplayConfig]::Set($null, $action -bor $topology)
        if ($result -ne 0) { throw "Windows refused $Value (code $result)" }
        return
    }
    $monitors = Read-Monitors
    $ids = Resolve-Layout $Value $monitors
    $ids = @($ids | Select-Object -Unique)
    if ($ids.Count -eq 0) { throw "$Value names no monitor" }
    if ($Value -like 'custom:*') {
        # The main display first, then the monitors on now, then the rest, so they keep their sources where possible
        $ids = @(
            @($ids | Where-Object { $id = $_; @($monitors | Where-Object { $_.Id -eq $id -and $_.Main }).Count -gt 0 }) +
            @($ids | Where-Object { $id = $_; @($monitors | Where-Object { $_.Id -eq $id -and $_.Active -and -not $_.Main }).Count -gt 0 }) +
            @($ids | Where-Object { $id = $_; @($monitors | Where-Object { $_.Id -eq $id -and $_.Active }).Count -eq 0 }))
    }
    $all = [DisplayConfig]::Query([DisplayConfig]::QDC_ALL_PATHS)
    $usedSources = @{}
    $chosen = foreach ($id in $ids) {
        $monitor = @($monitors | Where-Object { $_.Id -eq $id }) | Select-Object -First 1
        if ($null -eq $monitor) { throw "No connected monitor has the id $id" }
        $candidates = @($all.Paths | Where-Object {
                $_.targetInfo.targetAvailable -ne 0 -and (Get-Key $_.targetInfo) -eq $monitor.TargetKey })
        # The path the monitor uses now comes first, so it keeps its display source
        $ordered = @($candidates | Where-Object { ($_.flags -band [DisplayConfig]::PATH_ACTIVE) -ne 0 }) +
            @($candidates | Where-Object { ($_.flags -band [DisplayConfig]::PATH_ACTIVE) -eq 0 })
        $pick = $null
        foreach ($path in $ordered) {
            $source = Get-Key $path.sourceInfo
            if (-not $usedSources.ContainsKey($source)) {
                $usedSources[$source] = $true
                $pick = $path
                break
            }
        }
        if ($null -eq $pick) { throw "No free display source for $($monitor.Name)" }
        [DisplayConfig]::Activated($pick)
    }
    $paths = [DisplayConfig+PathInfo[]]@($chosen)
    # First Windows' saved modes for these paths (it fails when it has none); then modes it picks, which it saves
    $saved = $action -bor [DisplayConfig]::SDC_TOPOLOGY_SUPPLIED -bor [DisplayConfig]::SDC_ALLOW_PATH_ORDER_CHANGES
    $first = [DisplayConfig]::Set($paths, $saved)
    if ($first -eq 0) { return }
    $picked = $action -bor [DisplayConfig]::SDC_USE_SUPPLIED_DISPLAY_CONFIG -bor [DisplayConfig]::SDC_ALLOW_CHANGES
    if (-not $Validate) { $picked = $picked -bor [DisplayConfig]::SDC_SAVE_TO_DATABASE }
    $second = [DisplayConfig]::Set($paths, $picked)
    if ($second -ne 0) { throw "Windows refused $Value (codes $first, $second)" }
}

function Invoke-Projection([string] $Mode, [string] $Label, [bool] $Validate) {
    Assert-NothingPending
    $flags = @{
        'pc' = [DisplayConfig]::SDC_TOPOLOGY_INTERNAL
        'clone' = [DisplayConfig]::SDC_TOPOLOGY_CLONE
        'extend' = [DisplayConfig]::SDC_TOPOLOGY_EXTEND
        'second' = [DisplayConfig]::SDC_TOPOLOGY_EXTERNAL
    }
    if (-not $flags.ContainsKey($Mode)) { throw "Unknown projection mode: $Mode" }
    $topology = $flags[$Mode]
    $result = [DisplayConfig]::Set($null, [DisplayConfig]::SDC_VALIDATE -bor $topology)
    if ($result -ne 0) { throw "Windows refused projection mode $Mode (code $result)" }
    if ($Validate) { return }

    $snapshot = [DisplayConfig]::ProjectionSnapshot()
    $result = [DisplayConfig]::RestoreProjection($snapshot[0], $snapshot[1], $true)
    if ($result -ne 0) { throw "Windows couldn't validate the projection snapshot (code $result)" }
    $token = Start-Pending @{ Id = 'projection' } $Label (@('projection-snapshot') + $snapshot)
    try {
        $result = [DisplayConfig]::Set($null, [DisplayConfig]::SDC_APPLY -bor $topology)
        if ($result -ne 0) { throw "Windows refused projection mode $Mode (code $result)" }
    }
    catch {
        Remove-Pending $token
        throw
    }
}

function Find-Active([string] $Id) {
    $monitor = @(Read-Monitors | Where-Object { $_.Id -eq $Id }) | Select-Object -First 1
    if ($null -eq $monitor) { throw "No connected monitor has the id $Id" }
    if (-not $monitor.Active -or $monitor.Gdi -eq '') { throw "$($monitor.Name) is off" }
    $monitor
}

# CDS_TEST when only asking Windows, otherwise the flags the change uses
function Get-ChangeFlags([bool] $Validate, [uint32] $Flags) {
    if ($Validate) { return [DisplayConfig]::CDS_TEST }
    $Flags
}

function Send-Mode([string] $Gdi, $Mode, [uint32] $Flags, [string] $What) {
    $result = [DisplayConfig]::ChangeSettings($Gdi, $Mode, $Flags)
    if ($result -ne 0) { throw "Windows couldn't set $What (code $result)" }
}

# Resolution and refresh rate, until keep saves them or revert or the timer puts the old ones back. Track is false
# when the change is itself a revert
function Set-Mode($Monitor, [string] $Value, [string] $Label, [bool] $Validate, [bool] $Track) {
    if ($Value -notmatch '^(\d+)x(\d+)@(\d+)$') { throw "mode needs WIDTHxHEIGHT@RATE, such as 2560x1440@144, not '$Value'" }
    $width = [int]$Matches[1]
    $height = [int]$Matches[2]
    $rate = [int]$Matches[3]
    $display = Read-Display $Monitor
    $entry = @($display.modes | Where-Object { $_.width -eq $width -and $_.height -eq $height }) | Select-Object -First 1
    if ($null -eq $entry) { throw "$($Monitor.Name) has no ${width}x$height mode" }
    if ($entry.rates -notcontains $rate) { throw "$($Monitor.Name) has no $rate Hz at ${width}x$height" }
    if ($Track) { Assert-NothingPending }
    $current = [DisplayConfig]::GetSettings($Monitor.Gdi, [DisplayConfig]::ENUM_CURRENT_SETTINGS)
    $mode = [DisplayConfig]::Sized($current, [uint32]$width, [uint32]$height, [uint32]$rate)
    $what = "${width}x$height at $rate Hz on $($Monitor.Name)"
    if ($Validate -or -not $Track) {
        Send-Mode $Monitor.Gdi $mode (Get-ChangeFlags $Validate 0) $what
        return
    }
    if ($Label -eq '') { $Label = "${width}x$height at $rate Hz" }
    $back = @('mode', $Monitor.Id, ('{0}x{1}@{2}' -f $display.mode.width, $display.mode.height, $display.mode.rate))
    $token = $null
    try {
        $token = Start-Pending $Monitor $Label $back
        Send-Mode $Monitor.Gdi $mode 0 $what
    }
    catch {
        if ($null -ne $token) { Remove-Pending $token }
        throw
    }
}

# Orientation, until keep or revert or the timer puts the old one back
function Set-Rotation($Monitor, [string] $Value, [string] $Label, [bool] $Validate, [bool] $Track) {
    $orientations = @{ '0' = 0; '90' = 1; '180' = 2; '270' = 3 }
    if (-not $orientations.ContainsKey($Value)) { throw "rotate needs 0, 90, 180 or 270, not '$Value'" }
    if ($Track) { Assert-NothingPending }
    $current = [DisplayConfig]::GetSettings($Monitor.Gdi, [DisplayConfig]::ENUM_CURRENT_SETTINGS)
    $mode = [DisplayConfig]::Rotated($current, [uint32]$orientations[$Value])
    $what = "a rotation of $Value degrees on $($Monitor.Name)"
    if ($Validate -or -not $Track) {
        Send-Mode $Monitor.Gdi $mode (Get-ChangeFlags $Validate 0) $what
        return
    }
    if ($Label -eq '') { $Label = "Rotation $Value" }
    $back = @('rotate', $Monitor.Id, [string]([int]$current.displayOrientation * 90))
    $token = $null
    try {
        $token = Start-Pending $Monitor $Label $back
        Send-Mode $Monitor.Gdi $mode 0 $what
    }
    catch {
        if ($null -ne $token) { Remove-Pending $token }
        throw
    }
}

# Saves the monitor's mode exactly as it is now, and ends its pending change. The change is claimed first, so the
# timer can't put it back at the same moment; if the save then fails, the change is put back here
function Save-Settings($Monitor, [bool] $Validate) {
    $what = "the settings of $($Monitor.Name)"
    if ($Validate) {
        $null = Get-PendingFor $Monitor
        $mode = [DisplayConfig]::Whole([DisplayConfig]::GetSettings($Monitor.Gdi, [DisplayConfig]::ENUM_CURRENT_SETTINGS))
        Send-Mode $Monitor.Gdi $mode ([DisplayConfig]::CDS_TEST) $what
        return
    }
    $claimed = Get-ClaimedFor $Monitor
    try {
        $mode = [DisplayConfig]::Whole([DisplayConfig]::GetSettings($Monitor.Gdi, [DisplayConfig]::ENUM_CURRENT_SETTINGS))
        Send-Mode $Monitor.Gdi $mode ([DisplayConfig]::CDS_UPDATEREGISTRY) $what
    }
    catch {
        $failure = $_
        try { Undo-Claim $claimed } catch { }
        throw $failure
    }
    Complete-Pending
}

# Returns every display to the configuration Windows has saved
function Restore-Saved([bool] $Validate) {
    $result = [DisplayConfig]::Restore($Validate)
    if ($result -ne 0) { throw "Windows couldn't put back the saved display settings (code $result)" }
}

# Puts back what the monitor had before its pending change, unsaved, and ends the pending change
function Restore-Settings($Monitor, [bool] $Validate) {
    $pending = Get-PendingFor $Monitor
    if ($Validate) {
        $revert = @($pending.revert)
        Invoke-Change $revert[0] @($revert | Select-Object -Skip 1) $true $false
        return
    }
    Undo-Claim (Get-ClaimedFor $Monitor)
}

function Set-Hdr($Monitor, [string] $Value, [bool] $Validate) {
    Assert-NothingPending
    if ($Value -ne 'on' -and $Value -ne 'off') { throw "hdr needs on or off, not '$Value'" }
    $hdr = [DisplayConfig]::GetHdr($Monitor.Target.adapterId, $Monitor.Target.id)
    if (-not $hdr.Supported) { throw "$($Monitor.Name) doesn't support HDR" }
    if ($Validate) { return }
    $result = [DisplayConfig]::SetHdr($Monitor.Target.adapterId, $Monitor.Target.id, $Value -eq 'on')
    if ($result -ne 0) { throw "Windows couldn't turn HDR $Value on $($Monitor.Name) (code $result)" }
}

# Makes the monitor the main display: every display moves by the same amount so it sits at 0,0, in one change that
# Windows applies whole or not at all, and saves. Windows refuses the same change made one display at a time with
# ChangeDisplaySettingsEx, as the main display can't leave 0,0 first
function Set-Main($Monitor, [bool] $Validate) {
    Assert-NothingPending
    $config = [DisplayConfig]::Query([DisplayConfig]::QDC_ONLY_ACTIVE_PATHS)
    $path = @($config.Paths | Where-Object { (Get-Key $_.targetInfo) -eq $Monitor.TargetKey }) | Select-Object -First 1
    if ($null -eq $path) { throw "$($Monitor.Name) is off" }
    $index = $path.sourceInfo.modeInfoIdx
    if ($index -ge $config.Modes.Count -or $config.Modes[$index].infoType -ne [DisplayConfig]::MODE_SOURCE) {
        throw "Windows has no position for $($Monitor.Name)"
    }
    $source = $config.Modes[$index]
    $result = [DisplayConfig]::MoveSources($config, $source.positionX, $source.positionY, $Validate)
    if ($result -ne 0) { throw "Windows couldn't make $($Monitor.Name) the main display (code $result)" }
}

# One of the commands in $changes, on the monitor its first argument names
function Invoke-Change([string] $Name, [string[]] $Arguments, [bool] $Validate, [bool] $Track = $true) {
    if ($null -eq $Arguments) { $Arguments = @() }
    if ($Name -eq 'restore') { Restore-Saved $Validate; return }
    if ($Name -eq 'projection-snapshot') {
        $result = [DisplayConfig]::RestoreProjection($Arguments[0], $Arguments[1], $Validate)
        if ($result -ne 0) { throw "Windows couldn't restore the previous projection (code $result)" }
        return
    }
    if ($Name -eq 'project') {
        $label = if ($Arguments.Count -gt 1) { $Arguments[1] } else { $Arguments[0] }
        Invoke-Projection $Arguments[0] $label $Validate
        return
    }
    if ($Arguments.Count -gt 0 -and $Arguments[0] -eq 'projection' -and $Name -in 'keep', 'revert') {
        $projection = @{ Id = 'projection'; Name = 'Projection' }
        if ($Name -eq 'revert') { Restore-Settings $projection $Validate }
        elseif ($Validate) { $null = Get-PendingFor $projection }
        else { $null = Get-ClaimedFor $projection; Complete-Pending }
        return
    }
    if ($Arguments.Count -lt 1 -or $Arguments[0] -eq '') { throw "$Name needs a monitor id" }
    $monitor = Find-Active $Arguments[0]
    $value = if ($Arguments.Count -gt 1) { $Arguments[1] } else { '' }
    $label = if ($Arguments.Count -gt 2) { $Arguments[2] } else { '' }
    switch ($Name) {
        'mode' { Set-Mode $monitor $value $label $Validate $Track }
        'rotate' { Set-Rotation $monitor $value $label $Validate $Track }
        'keep' { Save-Settings $monitor $Validate }
        'revert' { Restore-Settings $monitor $Validate }
        'hdr' { Set-Hdr $monitor $value $Validate }
        'main' { Set-Main $monitor $Validate }
    }
}

function Get-Layout([string[]] $Arguments, [string] $Name) {
    if ($null -eq $Arguments -or $Arguments.Count -eq 0 -or $Arguments[0] -eq '') {
        throw "$Name needs a layout: extend, clone, only:ID, only:main or custom:ID,ID"
    }
    $Arguments[0]
}

try {
    Add-Type -TypeDefinition $displayConfig
    $arguments = @(if ($null -ne $Rest) { $Rest })
    $expectedToken = ''
    if ($Command -eq 'watch') {
        if ($pendingPath -notin $installedPath, $loosePath -or $arguments.Count -ne 1 -or
            $arguments[0] -cnotmatch '^[0-9a-f]{32}$') { throw 'watch needs a DataFolder path and a token' }
        Invoke-Watch $arguments[0]
        exit 0
    }
    if ($Command -in 'keep','revert') {
        if ($arguments.Count -ne 2 -or $arguments[1] -cnotmatch '^[0-9a-f]{32}$') { throw "$Command needs a monitor id and a transaction token" }
        $expectedToken = $arguments[1]
    }
    Invoke-Serialized {
        $script:storageStatus = Get-StorageStatus ($Command -eq 'list')
        if ($Command -ne 'list') {
            if ($script:storageStatus -ne 'ready') { throw 'Display transaction storage is blocked' }
            if ($Command -notin 'keep','revert','check') { Assert-NothingPending }
            if ($Command -eq 'set') {
                Invoke-Layout (Get-Layout $arguments 'set') $false
            }
            elseif ($Command -eq 'check') {
                if ($arguments.Count -gt 0 -and $changes -contains $arguments[0]) {
                    Invoke-Change $arguments[0] @($arguments | Select-Object -Skip 1) $true
                }
                else {
                    Invoke-Layout (Get-Layout $arguments 'check') $true
                }
            }
            else {
                Invoke-Change $Command $arguments $false
            }
        }
        Get-State | ConvertTo-Json -Depth 8 -Compress
    }
    exit 0
}
catch {
    [Console]::Error.WriteLine((ConvertTo-Json -Compress -InputObject @{ error = $_.Exception.Message; storage = $script:storageStatus }))
    exit 1
}
