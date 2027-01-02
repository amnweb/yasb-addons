# What is left of the Claude plan, as Claude Code itself reports it for its /usage command. No model is asked, so it uses nothing up.
# Claude Code keeps its own sign-in: this script reads no sign-in file, and only numbers leave it.
param([switch]$SignIn)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false)
function Write-State([string]$State, $Limits = @()) {
    @{ state = $State; at = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds(); limits = @($Limits) } | ConvertTo-Json -Compress -Depth 4
    exit 0
}
$places = @(
    "$env:LOCALAPPDATA\Microsoft\WinGet\Links\claude.exe",
    "$env:USERPROFILE\.local\bin\claude.exe"
) + @([IO.Directory]::GetDirectories("$env:LOCALAPPDATA\Microsoft", 'WinGet') | ForEach-Object {
    if ([IO.Directory]::Exists("$_\Packages")) { [IO.Directory]::GetDirectories("$_\Packages", 'Anthropic.ClaudeCode_*') | ForEach-Object { "$_\claude.exe" } }
})
# There can be more than one. Only a recent one knows how to report the limits, so the newest is asked.
$claude = $places | Where-Object { [IO.File]::Exists($_) } | Sort-Object -Descending {
    $version = [version]'0.0'
    $null = [version]::TryParse([Diagnostics.FileVersionInfo]::GetVersionInfo($_).FileVersion, [ref]$version)
    $version
} | Select-Object -First 1
if (!$claude) { $claude = (Get-Command claude.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1).Source }
if (!$claude) { Write-State 'missing' }
if ($SignIn) {
    Start-Process -FilePath $claude -ArgumentList 'auth', 'login' -WorkingDirectory $env:USERPROFILE
    Write-State 'signin'
}

$start = New-Object Diagnostics.ProcessStartInfo $claude
# Without the user's hooks, tools and servers, and without leaving a conversation behind
$start.Arguments = '-p /usage --output-format stream-json --verbose --no-session-persistence --strict-mcp-config --settings "{\"disableAllHooks\":true}"'
$start.WorkingDirectory = [IO.Path]::GetTempPath()
$start.UseShellExecute = $false; $start.CreateNoWindow = $true
$start.RedirectStandardOutput = $true; $start.RedirectStandardError = $true; $start.RedirectStandardInput = $true
$start.StandardOutputEncoding = [Text.Encoding]::UTF8
$run = [Diagnostics.Process]::Start($start)
$run.StandardInput.Close()
$errors = $run.StandardError.ReadToEndAsync()
$output = $run.StandardOutput.ReadToEndAsync()
if (!$run.WaitForExit(30000)) { $run.Kill(); Write-State 'failed' }
foreach ($line in $output.Result.Split("`n")) {
    if (!$line.Contains('"usage_report"')) { continue }
    try { $entry = $line | ConvertFrom-Json } catch { continue }
    $report = if ($entry.usage_report) { $entry.usage_report } else { $entry.message.usage_report }
    if (!$report.rate_limits.limits) { continue }
    # The five hours and the week. A limit of one model alone is left out.
    $limits = @(foreach ($limit in $report.rate_limits.limits) {
        if ($limit.kind -ne 'session' -and $limit.kind -ne 'weekly_all') { continue }
        $resets = 0
        if ($limit.resets_at) {
            $time = if ($limit.resets_at -is [datetime]) { [DateTimeOffset]$limit.resets_at } else { [DateTimeOffset]::Parse($limit.resets_at, [Globalization.CultureInfo]::InvariantCulture) }
            $resets = $time.ToUnixTimeSeconds()
        }
        @{ used = [double]$limit.percent; minutes = $(if ($limit.kind -eq 'session') { 300 } else { 10080 }); resets = $resets }
    })
    if ($limits.Count) { Write-State 'ok' $limits }
}
# Without a sign-in the answer just has no limits
$ErrorActionPreference = 'Continue'
$signed = (& $claude auth status 2>$null | Out-String) -match '"loggedIn":\s*true'
Write-State $(if ($signed) { 'failed' } else { 'signedout' })
