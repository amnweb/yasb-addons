param([switch]$Toggle)

$ErrorActionPreference = 'Stop'
$path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\CloudStore\Store\DefaultAccount\Current\default$windows.data.bluelightreduction.bluelightreductionstate\windows.data.bluelightreduction.bluelightreductionstate'

[byte[]]$state = Get-ItemPropertyValue -LiteralPath $path -Name Data -ErrorAction SilentlyContinue
$hex = if ($state) { [BitConverter]::ToString($state).Replace('-', '') } else { '' }

# This is a Windows-internal format. Match the version and shape observed on Windows 11 before writing.
$header = '^434201000A0201002A06(?:[89A-F][0-9A-F]){4}[0-7][0-9A-F]2A2B0E'
$enabled = $state.Length -eq 43 -and $hex -match "${header}15434201001000D00A02C614"
$disabled = $state.Length -eq 41 -and $hex -match "${header}1343420100D00A02C614"
$available = $enabled -or $disabled

if ($Toggle -and $available) {
    if ($enabled) {
        [byte[]]$updated = $state[0..22] + $state[25..42]
        $updated[18] = 0x13
    } else {
        [byte[]]$updated = $state[0..22] + @(0x10, 0x00) + $state[23..40]
        $updated[18] = 0x15
    }

    # Increment the variable-length version stamp, preserving its continuation bits.
    for ($index = 10; $index -le 14; $index++) {
        if (($updated[$index] -band 0x7F) -lt 0x7F) {
            $updated[$index]++
            break
        }
        if ($index -eq 14) {
            throw 'Night Light state version exceeds the supported format.'
        }
        $updated[$index] = 0x80
    }

    # The separate .settings key contains the schedule and strength. Do not modify it.
    Set-ItemProperty -LiteralPath $path -Name Data -Value $updated
    $enabled = -not $enabled
}

[pscustomobject]@{ available = $available; enabled = $enabled } | ConvertTo-Json -Compress
