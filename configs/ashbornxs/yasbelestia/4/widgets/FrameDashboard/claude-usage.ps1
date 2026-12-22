# From the amnweb.claudeusage addon, version 3 (MIT, github.com/amnweb/yasb-addons), unchanged
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('usage', 'history', 'status')]
    [string]$Operation,
    [int]$Interval = 300000,
    [string]$Refresh = 'cached',
    # The folder usage and history keep their cache in, in the widget's data folder
    [string]$CacheHome
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
$claudeHome = if ($env:CLAUDE_CONFIG_DIR) { $env:CLAUDE_CONFIG_DIR } else { Join-Path $HOME '.claude' }
$usageUrl = 'https://api.anthropic.com/api/oauth/usage'
$statusUrl = 'https://status.claude.com/api/v2/status.json'
$invariant = [Globalization.CultureInfo]::InvariantCulture
$replyId = [regex]'"message":\{.*?"id":"([^"]+)"'

function Read-Record($Path) {
    try { ConvertFrom-Json -InputObject ([IO.File]::ReadAllText($Path)) }
    catch { $null }
}

function Save-Record($Path, $Value) {
    $temp = Join-Path $cacheHome ([Guid]::NewGuid().ToString('N') + '.tmp')
    try {
        $null = [IO.Directory]::CreateDirectory($cacheHome)
        [IO.File]::WriteAllText($temp, (ConvertTo-Json -InputObject $Value -Depth 16 -Compress))
        if ([IO.File]::Exists($Path)) { [IO.File]::Replace($temp, $Path, [NullString]::Value) }
        else { [IO.File]::Move($temp, $Path) }
    } catch [IO.IOException] {
        # A second instance can update the cache first.
    } catch [UnauthorizedAccessException] {
        # The current result is still usable when the cache cannot be written.
    } finally {
        Remove-Item -LiteralPath $temp -ErrorAction SilentlyContinue
    }
}

function Get-ApiJson($Url, $Headers = @{}) {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    Invoke-RestMethod -Uri $Url -Headers $Headers -UseBasicParsing -MaximumRedirection 0 -TimeoutSec 15
}

function Read-Date($Value) {
    $parsed = [DateTimeOffset]::MinValue
    if ([DateTimeOffset]::TryParse($Value, $invariant, [Globalization.DateTimeStyles]::AssumeLocal, [ref]$parsed)) {
        $parsed
    }
}

function Convert-Limit($Entry) {
    $reset = Read-Date $Entry.resets_at
    $scope = if ($Entry.scope.model.display_name) { $Entry.scope.model.display_name } else { $Entry.scope.surface.display_name }
    @{
        kind = [string]$Entry.kind
        scope = [string]$scope
        percent = $Entry.percent
        severity = [string]$Entry.severity
        active = $Entry.is_active -eq $true
        resetsAt = if ($reset) { $reset.ToUnixTimeMilliseconds() } else { 0 }
    }
}

function Convert-Credits($Extra, $Severity) {
    if (-not $Extra.is_enabled -or $null -eq $Extra.utilization) { return }
    $places = if ($null -ne $Extra.decimal_places) { $Extra.decimal_places } else { 2 }
    @{
        percent = $Extra.utilization
        severity = [string]$Severity
        used = $Extra.used_credits / [Math]::Pow(10, $places)
        limit = $Extra.monthly_limit / [Math]::Pow(10, $places)
        currency = [string]$Extra.currency
    }
}

function Get-Usage {
    $auth = (Read-Record (Join-Path $claudeHome '.credentials.json')).claudeAiOauth
    if ($auth.accessToken -isnot [string] -or -not $auth.accessToken.Trim()) {
        return @{ signedIn = $false }
    }

    $path = Join-Path $cacheHome 'limits.json'
    $cached = Read-Record $path
    $now = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
    $result = @{
        signedIn = $true
        expiresAt = if ($auth.expiresAt -is [ValueType] -and $auth.expiresAt -isnot [bool]) { [long]$auth.expiresAt } else { 0 }
        limits = if ($cached.version -eq 2) { @($cached.limits) } else { @() }
        credits = $cached.credits
        fetchedAt = if ($cached.version -eq 2) { [long]$cached.fetchedAt } else { 0 }
        # Why the last check failed: refused, unreachable or an HTTP status
        failure = if ($cached.version -eq 2) { [string]$cached.failure } else { '' }
    }
    # Keep limits an array even when PowerShell unwraps a single result.
    $result.limits = @($result.limits | Where-Object { $null -ne $_ })
    if ($result.expiresAt -gt 0 -and $result.expiresAt -le $now) {
        $result.expired = $true
        return $result
    }
    $age = $now - $result.fetchedAt
    if ($Refresh -ne 'force' -and $age -ge 0 -and $age -lt $Interval) { return $result }
    # Anthropic refuses requests that come too often without saying how long to wait, so wait longer each time, up to 4 times
    $refusals = [int]$cached.refusals
    $waited = $now - [long]$cached.refusedAt
    if ($Refresh -ne 'force' -and $refusals -and $waited -ge 0 -and $waited -lt $Interval * [Math]::Pow(2, [Math]::Min($refusals, 2))) {
        return $result
    }

    try {
        $reply = Get-ApiJson $usageUrl @{
            Authorization = 'Bearer ' + $auth.accessToken.Trim()
            'anthropic-beta' = 'oauth-2025-04-20'
        }
        if ($reply -isnot [PSCustomObject]) { throw 'Expected a usage object.' }
    } catch {
        $code = [int]$_.Exception.Response.StatusCode
        if ($code -eq 401) {
            $result.expired = $true
        } else {
            $result.failure = switch ($code) { 429 { 'refused' } 0 { 'unreachable' } default { "HTTP $code" } }
            $refused = $code -eq 429
            if ($result.limits) {
                Save-Record $path @{
                    version = 2; limits = $result.limits; credits = $result.credits; fetchedAt = $result.fetchedAt
                    failure = $result.failure
                    refusals = if ($refused) { $refusals + 1 } else { 0 }
                    refusedAt = if ($refused) { [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds() } else { 0 }
                }
            }
        }
        return $result
    }

    $result.failure = ''
    $result.limits = @($reply.limits | Where-Object { $null -ne $_.percent } | ForEach-Object { Convert-Limit $_ })
    $result.credits = Convert-Credits $reply.extra_usage $reply.spend.severity
    $result.fetchedAt = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
    Save-Record $path @{ version = 2; limits = $result.limits; credits = $result.credits; fetchedAt = $result.fetchedAt }
    $result
}

function Add-Counts($Map, $Key, $Counts) {
    if (-not $Map.ContainsKey($Key)) { $Map[$Key] = [long[]]::new(4) }
    $target = $Map[$Key]
    for ($index = 0; $index -lt 4; $index++) { $target[$index] += $Counts[$index] }
}

function Read-HistoryLog($Path, $Cutoff, $Others) {
    $groups = @{}
    $ids = [Collections.Generic.List[string]]::new()
    $share = [IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete
    $stream = [IO.File]::Open($Path, [IO.FileMode]::Open, [IO.FileAccess]::Read, $share)
    $reader = [IO.StreamReader]::new($stream, [Text.Encoding]::UTF8)
    $id = ''
    $reply = ''
    try {
        # Claude Code writes a reply on several lines, one after another, each with the usage of the whole reply
        do {
            $line = $reader.ReadLine()
            $next = ''
            if ($null -ne $line) {
                if (-not $line.Contains('"usage":')) { continue }
                $match = $replyId.Match($line)
                if (-not $match.Success) { continue }
                $next = $match.Groups[1].Value
                if ($next -eq $id) { $reply = $line; continue }
            }
            $done = $reply
            $doneId = $id
            $id = $next
            $reply = $line
            # A forked session starts with a copy of the replies of the session it came from
            if (-not $done -or $Others.Contains($doneId)) { continue }
            try {
                $entry = ConvertFrom-Json -InputObject $done
                $counts = $entry.message.usage
                if (-not $counts) { continue }
                $stamp = Read-Date $entry.timestamp
                if (-not $stamp -or $stamp.LocalDateTime -lt $Cutoff) { continue }
                $values = [long[]]@($counts.input_tokens, $counts.output_tokens,
                    $counts.cache_creation_input_tokens, $counts.cache_read_input_tokens)
                if (-not ($values[0] -or $values[1] -or $values[2] -or $values[3])) { continue }
            } catch { continue }

            $ids.Add($doneId)
            $hour = $stamp.LocalDateTime.ToString('yyyy-MM-ddTHH', $invariant)
            $model = if ($entry.message.model -is [string] -and $entry.message.model) { $entry.message.model } else { 'unknown' }
            if ($counts.speed -eq 'fast') { $model += '[fast]' }
            $session = if ($entry.sessionId -is [string] -and $entry.sessionId) { $entry.sessionId } else { 'unknown' }
            $key = @($hour, $model, $session) -join [char]10
            if (-not $groups.ContainsKey($key)) {
                $groups[$key] = @{ hour = $hour; model = $model; session = $session; last = 0; counts = [long[]]::new(4) }
            }
            $group = $groups[$key]
            $group.last = [Math]::Max([long]$group.last, $stamp.ToUnixTimeMilliseconds())
            for ($index = 0; $index -lt 4; $index++) { $group.counts[$index] += $values[$index] }
        } while ($null -ne $line)
    } finally { $reader.Dispose() }
    @{ rows = @($groups.Values); ids = $ids -join ' ' }
}

function Get-History {
    $now = [DateTime]::Today
    $today = $now.ToString('yyyy-MM-dd', $invariant)
    $cutoff = $now.AddDays(-400)
    $path = Join-Path $cacheHome 'token-history.json'
    $cache = Read-Record $path
    $oldest = $cutoff.ToString('yyyy-MM-ddTHH', $invariant)
    $known = @{}
    $counted = @{}
    if ($cache.version -eq 6) {
        foreach ($record in $cache.files) {
            $known[$record.path] = $record
            $counted[$record.path] = $record.ids
        }
    }
    $records = [Collections.Generic.List[object]]::new()
    $days = @{}
    $hours = @{}
    $latest = $null
    $changed = $false
    $projects = Join-Path $claudeHome 'projects'
    $logs = Get-ChildItem -LiteralPath $projects -Filter '*.jsonl' -File -Recurse -ErrorAction SilentlyContinue
    foreach ($log in ($logs | Sort-Object CreationTimeUtc)) {
        if ($log.LastWriteTime -lt $cutoff) { continue }
        $stamp = $log.LastWriteTimeUtc.Ticks
        $record = $known[$log.FullName]
        if (-not $record -or $record.stamp -ne $stamp -or $record.size -ne $log.Length) {
            $others = [Collections.Generic.HashSet[string]]::new()
            foreach ($other in $counted.Keys) {
                if ($other -ne $log.FullName -and $counted[$other]) { $others.UnionWith([string[]]$counted[$other].Split(' ')) }
            }
            try { $read = Read-HistoryLog $log.FullName $cutoff $others }
            catch [IO.IOException] { continue }
            catch [UnauthorizedAccessException] { continue }
            $record = @{ path = $log.FullName; stamp = $stamp; size = $log.Length; rows = $read.rows; ids = $read.ids }
            $counted[$log.FullName] = $read.ids
            $changed = $true
        }
        $known.Remove($log.FullName)
        $records.Add($record)
    }
    # Claude Code deletes its logs after 30 days; what they counted stays
    foreach ($record in $known.Values) {
        if (@($record.rows | Where-Object { $_.hour -ge $oldest })) { $records.Add($record) } else { $changed = $true }
    }
    foreach ($record in $records) {
        foreach ($row in $record.rows) {
            $day = $row.hour.Substring(0, 10)
            if (-not $days.ContainsKey($day)) { $days[$day] = @{} }
            Add-Counts $days[$day] $row.model $row.counts
            if ($day -eq $today) {
                if (-not $hours.ContainsKey($row.hour)) { $hours[$row.hour] = @{} }
                Add-Counts $hours[$row.hour] $row.model $row.counts
            }
            if (-not $latest -or $row.last -gt $latest.last) { $latest = $row }
        }
    }
    if ($changed) { Save-Record $path @{ version = 6; files = $records.ToArray() } }

    $session = @{ models = @{} }
    if ($latest) {
        foreach ($record in $records) {
            foreach ($row in $record.rows) {
                if ($row.session -ne $latest.session) { continue }
                Add-Counts $session.models $row.model $row.counts
            }
        }
    }
    @{ days = $days; hours = $hours; session = $session }
}

try {
    $result = switch ($Operation) {
        'usage' { Get-Usage }
        'history' { Get-History }
        'status' { (Get-ApiJson $statusUrl).status }
    }
    ConvertTo-Json -InputObject $result -Depth 16 -Compress
} catch {
    # Never emit an HTTP exception or a malformed credential record into the bar.
    [Console]::Error.WriteLine("Could not read Claude $Operation.")
    exit 1
}
