# The countries whose public holidays are known, named in the language of Windows, and the one that is set in Windows.
# Runs once when the setting is looked at, and ends.
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
$list = [IO.File]::ReadAllText("$PSScriptRoot\Holidays.js", [Text.Encoding]::UTF8)
$countries = foreach ($found in [regex]::Matches($list, '"([A-Z]{2})":"[^"|]*\|[^"]')) {
    $code = $found.Groups[1].Value
    try { @{ code = $code; name = [Globalization.RegionInfo]::new($code).DisplayName } } catch { }
}
$here = (Get-ItemProperty -LiteralPath 'HKCU:\Control Panel\International\Geo' -ErrorAction SilentlyContinue).Name
ConvertTo-Json -Compress @{ here = "$here"; countries = @($countries | Sort-Object { $_.name }) }
