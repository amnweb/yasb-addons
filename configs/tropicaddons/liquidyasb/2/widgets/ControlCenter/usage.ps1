# What is left of ChatGPT's limits and how much Claude Code was used today, from the files both keep on this PC.
# Only numbers leave this script. It opens no sign-in file and asks no server.
param([switch]$ChatGpt, [switch]$Claude, [string]$Cache)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false)
$result = @{ chatgpt = $null; claude = $null }

function Open-Shared([string]$Path) {
    New-Object IO.FileStream($Path, [IO.FileMode]::Open, [IO.FileAccess]::Read, ([IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete))
}
# The newest files first, without following every one of them
function Get-Recent([string]$Folder, [datetime]$Since) {
    if (![IO.Directory]::Exists($Folder)) { return @() }
    @((New-Object IO.DirectoryInfo($Folder)).EnumerateFiles('*.jsonl', [IO.SearchOption]::AllDirectories) |
        Where-Object { $_.LastWriteTime -ge $Since } | Sort-Object LastWriteTime -Descending)
}

if ($ChatGpt) {
    try {
        $root = if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $env:USERPROFILE '.codex' }
        $newest = $null
        foreach ($file in (Get-Recent (Join-Path $root 'sessions') ([datetime]::Now.AddDays(-14)) | Select-Object -First 6)) {
            if ($newest -and $file.LastWriteTimeUtc -lt $newest.at) { break }
            $stream = Open-Shared $file.FullName
            try {
                # The limits are written with every answer, so the end of the file has the last ones
                $size = [Math]::Min($stream.Length, 1MB)
                $null = $stream.Seek(-$size, [IO.SeekOrigin]::End)
                $text = (New-Object IO.StreamReader($stream, [Text.Encoding]::UTF8)).ReadToEnd()
            } finally { $stream.Dispose() }
            $lines = $text.Split("`n")
            for ($i = $lines.Length - 1; $i -ge 0; --$i) {
                if (!$lines[$i].Contains('"rate_limits":{')) { continue }
                try { $entry = $lines[$i] | ConvertFrom-Json } catch { continue }
                $limits = $entry.payload.rate_limits
                if (!$limits -or ($limits.limit_id -and $limits.limit_id -ne 'codex') -or !($limits.primary -or $limits.secondary)) { continue }
                $at = ([datetime]$entry.timestamp).ToUniversalTime()
                if (!$newest -or $at -gt $newest.at) { $newest = @{ at = $at; limits = $limits } }
                break
            }
        }
        if ($newest) {
            $windows = @(foreach ($limit in @($newest.limits.primary, $newest.limits.secondary)) {
                if ($limit) { @{ used = [double]$limit.used_percent; minutes = [int]$limit.window_minutes; resets = [long]$limit.resets_at } }
            })
            $result.chatgpt = @{ at = [DateTimeOffset]::new($newest.at).ToUnixTimeSeconds(); windows = $windows }
        }
    } catch { }
}

if ($Claude) {
    try {
        $root = if ($env:CLAUDE_CONFIG_DIR) { $env:CLAUDE_CONFIG_DIR } else { Join-Path $env:USERPROFILE '.claude' }
        $folder = Join-Path $root 'projects'
        if ([IO.Directory]::Exists($folder)) {
            $today = [datetime]::Today
            # Days that are over do not change, so they are counted once
            $kept = @{}
            if ($Cache -and [IO.File]::Exists($Cache)) {
                try { foreach ($day in ([IO.File]::ReadAllText($Cache) | ConvertFrom-Json).days) { $kept[[string]$day.day] = [long]$day.tokens } } catch { $kept = @{} }
            }
            $since = $today
            for ($i = 6; $i -ge 1; --$i) {
                if (!$kept.ContainsKey($today.AddDays(-$i).ToString('yyyy-MM-dd'))) { $since = $today.AddDays(-$i); break }
            }
            $recent = [datetime]::UtcNow.AddHours(-5)
            $from = if ($recent -lt $since.ToUniversalTime()) { $recent } else { $since.ToUniversalTime() }
            $first = $from.ToString('yyyy-MM-ddTHH:mm:ss')
            $stamp = [regex]'"timestamp":"([0-9T:-]{19})'
            $message = [regex]'"id":"(msg_[^"]+)"'
            $counts = [regex]'"(input_tokens|output_tokens|cache_creation_input_tokens)":(\d+)'
            $sums = @{}; $times = @{}
            foreach ($file in (Get-Recent $folder $from.ToLocalTime())) {
                $reader = New-Object IO.StreamReader((Open-Shared $file.FullName), [Text.Encoding]::UTF8)
                try {
                    while ($null -ne ($line = $reader.ReadLine())) {
                        if (!$line.Contains('"type":"assistant"')) { continue }
                        $at = $line.LastIndexOf('"usage":{')
                        if ($at -lt 0) { continue }
                        $time = $stamp.Match($line)
                        if (!$time.Success -or [string]::CompareOrdinal($time.Groups[1].Value, $first) -lt 0) { continue }
                        $id = $message.Match($line)
                        if (!$id.Success) { continue }
                        $key = $id.Groups[1].Value
                        $sum = 0; $seen = @{}
                        foreach ($count in $counts.Matches($line, $at)) {
                            $kind = $count.Groups[1].Value
                            if (!$seen[$kind]) { $seen[$kind] = $true; $sum += [long]$count.Groups[2].Value }
                        }
                        # An answer is written once for each of its parts, with the counts so far
                        if (!$sums.ContainsKey($key) -or $sums[$key] -lt $sum) { $sums[$key] = $sum }
                        if (!$times.ContainsKey($key)) { $times[$key] = $time.Groups[1].Value }
                    }
                } finally { $reader.Dispose() }
            }
            $byDay = @{}; $hours = 0
            $style = [Globalization.DateTimeStyles]::AssumeUniversal -bor [Globalization.DateTimeStyles]::AdjustToUniversal
            foreach ($key in $sums.Keys) {
                $utc = [datetime]::ParseExact($times[$key], 'yyyy-MM-ddTHH:mm:ss', [Globalization.CultureInfo]::InvariantCulture, $style)
                if ($utc -ge $recent) { $hours += $sums[$key] }
                $name = $utc.ToLocalTime().ToString('yyyy-MM-dd')
                $byDay[$name] = [long]$byDay[$name] + $sums[$key]
            }
            $days = @(for ($i = 6; $i -ge 0; --$i) {
                $date = $today.AddDays(-$i); $name = $date.ToString('yyyy-MM-dd')
                $tokens = if ($i -gt 0 -and $kept.ContainsKey($name)) { $kept[$name] } else { [long]$byDay[$name] }
                @{ day = $name; weekday = [int]$date.DayOfWeek; tokens = $tokens }
            })
            if ($Cache -and $since -lt $today -or $Cache -and $kept.Count -ne 6) {
                $null = [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($Cache))
                [IO.File]::WriteAllText($Cache, (@{ days = @($days | Select-Object -First 6) } | ConvertTo-Json -Compress -Depth 4))
            }
            $result.claude = @{ tokens = $days[6].tokens; hours = $hours; days = $days }
        }
    } catch { }
}
$result | ConvertTo-Json -Compress -Depth 5
