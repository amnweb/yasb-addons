param([Parameter(Mandatory)][string]$ConfigHome)

$ErrorActionPreference = 'Stop'
if (!(Test-Path -LiteralPath (Join-Path $ConfigHome 'whkdrc') -PathType Leaf)) {
    throw 'whkdrc was not found.'
}

$sessionId = (Get-Process -Id $PID).SessionId
$instances = @(Get-Process -Name whkd -ErrorAction SilentlyContinue | Where-Object SessionId -eq $sessionId)
if ($instances.Count -gt 1) {
    throw 'More than one whkd process is running in this session.'
}

$previous = $instances | Select-Object -First 1
$executable = if ($previous -and $previous.Path) {
    $previous.Path
} else {
    (Get-Command whkd.exe -CommandType Application).Source
}
if (!(Test-Path -LiteralPath $executable -PathType Leaf)) {
    throw 'whkd.exe was not found.'
}

$env:WHKD_CONFIG_HOME = $ConfigHome
if ($previous -and !$previous.HasExited) {
    Stop-Process -InputObject $previous
    if (!$previous.WaitForExit(3000)) {
        throw 'The previous whkd process did not stop.'
    }
}

$replacement = Start-Process -FilePath $executable -WindowStyle Hidden -PassThru
if ($replacement.WaitForExit(750)) {
    throw 'whkd exited immediately after restarting.'
}
