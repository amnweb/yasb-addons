param(
    [ValidateSet('Connectivity', 'Battery', 'Both', 'Tools', 'Hotspot', 'Vpn', 'Clipboard', 'ClipboardShortcut')] [string]$Group = 'Connectivity',
    [ValidateSet('On', 'Off', 'Connect', 'Disconnect')] [string]$Action,
    [guid]$ProfileId,
    [ValidateSet('Keyboard', 'Magnifier', 'Narrator')] [string]$Tool,
    [switch]$IncludeTools,
    [ValidateLength(1, 256)] [string]$ItemId,
    [switch]$Preview
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)

function Wait-WinRT($Operation, [type]$ResultType, [int]$Timeout) {
    Add-Type -AssemblyName System.Runtime.WindowsRuntime
    $asTask = [System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
        $_.Name -eq 'AsTask' -and $_.IsGenericMethodDefinition -and
        $_.GetParameters().Count -eq 1 -and $_.GetGenericArguments().Count -eq 1
    } | Select-Object -First 1
    $task = $asTask.MakeGenericMethod($ResultType).Invoke($null, @($Operation))
    if (!$task.Wait($Timeout)) {
        try { $Operation.Cancel() } catch {}
        throw [TimeoutException]::new()
    }
    return ,$task.Result
}

function Error-Code($Record) {
    return '0x' + $Record.Exception.GetBaseException().HResult.ToString('X8')
}

function Read-Hotspot([string]$Requested = '') {
    $value = @{ state = 'Unknown'; reason = ''; code = ''; error = '' }
    try {
        $network = [Windows.Networking.Connectivity.NetworkInformation,Windows.Networking.Connectivity,ContentType=WindowsRuntime]
        $tethering = [Windows.Networking.NetworkOperators.NetworkOperatorTetheringManager,Windows.Networking.NetworkOperators,ContentType=WindowsRuntime]
        $profile = $network::GetInternetConnectionProfile()
        if (!$profile) {
            $value.reason = 'noConnection'
        } else {
            $capability = [string]$tethering::GetTetheringCapabilityFromConnectionProfile($profile)
            if ($capability -eq 'Enabled') {
                $manager = $tethering::CreateFromConnectionProfile($profile)
                $value.state = [string]$manager.TetheringOperationalState
                if ($Requested -and $value.state -ne $Requested) {
                    if ($value.state -notin 'On', 'Off') {
                        $value.error = 'hotspotUnavailable'
                    } else {
                        $operation = if ($Requested -eq 'On') { $manager.StartTetheringAsync() } else { $manager.StopTetheringAsync() }
                        $type = [Windows.Networking.NetworkOperators.NetworkOperatorTetheringOperationResult,Windows.Networking.NetworkOperators,ContentType=WindowsRuntime]
                        $answer = Wait-WinRT $operation $type 24000
                        if ($answer.Status -ne 'Success') {
                            $value.error = 'hotspotOperationFailed'
                            $value.code = [string]$answer.Status
                        }
                        for ($i = 0; $i -lt 8; $i++) {
                            $value.state = [string]$manager.TetheringOperationalState
                            if ($value.state -eq $Requested -or $value.error) { break }
                            Start-Sleep -Milliseconds 200
                        }
                        if (!$value.error -and $value.state -ne $Requested) { $value.error = 'stateNotConfirmed' }
                    }
                }
            } else {
                $value.reason = 'unsupported'
                $value.code = $capability
            }
        }
    } catch {
        $value.state = 'Unknown'
        $value.code = Error-Code $_
        $value.reason = if ($value.code -eq '0x80070426') { 'serviceInactive' } else { 'unreadable' }
    }
    if ($Requested -and $value.reason -and !$value.error) { $value.error = 'hotspotUnavailable' }
    return $value
}

function Read-Vpn {
    $profiles = @()
    $partial = $false
    foreach ($allUsers in @($false, $true)) {
        try {
            $connections = if ($allUsers) { Get-VpnConnection -AllUserConnection } else { Get-VpnConnection }
            foreach ($item in $connections) {
                $id = [guid]::Empty
                if ([guid]::TryParse([string]$item.Guid, [ref]$id) -and $id -ne [guid]::Empty) {
                    $profiles += @{
                        id = $id.ToString('D'); name = [string]$item.Name
                        shared = $allUsers; status = [string]$item.ConnectionStatus
                    }
                }
            }
        } catch { $partial = $true }
    }
    return @{ profiles = $profiles; partial = $partial }
}

function Change-Vpn([guid]$Id, [string]$Requested) {
    $vpn = Read-Vpn
    $entry = @($vpn.profiles | Where-Object id -eq $Id.ToString('D'))
    $operation = @{ error = ''; code = '' }
    if ($entry.Count -ne 1) {
        $operation.error = 'vpnProfileUnavailable'
    } else {
        $profile = $entry[0]
        $connecting = $Requested -eq 'Connect'
        $expected = if ($connecting) { 'Connected' } else { 'Disconnected' }
        if ($profile.status -ne $expected) {
            $sameName = @($vpn.profiles | Where-Object name -eq $profile.name).Count
            $ambiguousDisconnect = !$connecting -and ($vpn.partial -or $sameName -gt 1)
            if ($profile.status -notin 'Connected','Disconnected' -or $profile.name -match '^[/\-]|"' -or $ambiguousDisconnect) {
                $operation.error = 'vpnUseWindows'
            } else {
                $base = if ($profile.shared) { $env:ProgramData } else { $env:APPDATA }
                $book = Join-Path $base 'Microsoft\Network\Connections\Pbk\rasphone.pbk'
                $arguments = '"' + $profile.name + '" '
                $arguments += if ($connecting) { '/phonebook:"' + $book + '"' } else { '/disconnect' }
                $start = [Diagnostics.ProcessStartInfo]::new((Join-Path $env:SystemRoot 'System32\rasdial.exe'), $arguments)
                $start.UseShellExecute = $false
                $start.CreateNoWindow = $true
                $start.RedirectStandardOutput = $true
                $start.RedirectStandardError = $true
                $dial = $null
                try {
                    $dial = [Diagnostics.Process]::Start($start)
                    $null = $dial.StandardOutput.ReadToEndAsync()
                    $null = $dial.StandardError.ReadToEndAsync()
                    if ($dial.WaitForExit(35000)) {
                        $code = $dial.ExitCode
                        if ($code -ne 0) {
                            $operation.error = if ($code -in 691, 703, 798, 812) { 'vpnNeedsCredentials' } else { 'vpnOperationFailed' }
                            $operation.code = [string]$code
                        }
                    } else {
                        $operation.error = 'vpnOperationTimeout'
                        if (!$dial.HasExited) { $dial.Kill() }
                    }
                } catch {
                    $operation.error = 'vpnOperationFailed'
                    $operation.code = Error-Code $_
                } finally {
                    if ($dial) { $dial.Dispose() }
                }
                for ($i = 0; $i -lt 4; $i++) {
                    $vpn = Read-Vpn
                    $actual = $vpn.profiles | Where-Object id -eq $profile.id | Select-Object -First 1
                    if ($actual.status -eq $expected -or $operation.error) { break }
                    Start-Sleep -Milliseconds 250
                }
                if (!$operation.error -and $actual.status -ne $expected) { $operation.error = 'stateNotConfirmed' }
            }
        }
    }
    return @{ vpn = $vpn; operation = $operation }
}

if ($Group -eq 'Hotspot') {
    if ($Action -notin 'On','Off') { throw 'Hotspot requires On or Off.' }
    $hotspot = Read-Hotspot $Action
    @{ hotspot = $hotspot; operation = @{ error = $hotspot.error; code = $hotspot.code } } | ConvertTo-Json -Depth 5 -Compress
    return
}
if ($Group -eq 'Vpn') {
    if ($Action -notin 'Connect','Disconnect') { throw 'Vpn requires Connect or Disconnect.' }
    Change-Vpn $ProfileId $Action | ConvertTo-Json -Depth 5 -Compress
    return
}

function Get-AccessibilityTool([string]$Name) {
    $processName = @{ Keyboard = 'osk'; Magnifier = 'Magnify'; Narrator = 'Narrator' }[$Name]
    $path = Join-Path $env:SystemRoot "System32\$processName.exe"
    if (![IO.File]::Exists($path)) { return @{ state = 'Unavailable' } }
    $session = [Diagnostics.Process]::GetCurrentProcess().SessionId
    $candidates = @(Get-Process -Name $processName -ErrorAction SilentlyContinue | Where-Object SessionId -eq $session)
    $tools = @($candidates | Where-Object { $_.Path -eq $path })
    $state = if ($tools.Count) { 'On' } elseif (@($candidates | Where-Object { !$_.Path }).Count) { 'Unknown' } else { 'Off' }
    return @{ state = $state; instances = $tools; path = $path }
}

function Read-Tools {
    $states = @{}
    foreach ($name in 'Keyboard','Magnifier','Narrator') { $states[$name] = (Get-AccessibilityTool $name).state }
    return $states
}

function Close-AccessibilityTool($Process) {
    if (!$Process.MainWindowHandle) { return }
    try {
        Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
        $window = [Windows.Automation.AutomationElement]::FromHandle($Process.MainWindowHandle)
        $pattern = $null
        if ($window.TryGetCurrentPattern([Windows.Automation.WindowPattern]::Pattern, [ref]$pattern)) {
            $pattern.Close()
            return
        }
    } catch {}
    $null = $Process.CloseMainWindow()
}

function Send-WindowsShortcut([string]$Shortcut) {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Threading;

public static class YasbSystemShortcut {
    [DllImport("user32.dll")] private static extern short GetAsyncKeyState(int key);
    [DllImport("user32.dll")] private static extern void keybd_event(byte key, byte scan, uint flags, UIntPtr extra);

    public static bool Send(byte[] keys) {
        foreach (int key in new[] { 0x10, 0x11, 0x12, 0x5B, 0x5C }) {
            if (GetAsyncKeyState(key) < 0)
                return false;
        }
        if (GetAsyncKeyState(keys[keys.Length - 1]) < 0)
            return false;

        int held = 0;
        try {
            for (; held < keys.Length; held++) {
                keybd_event(keys[held], 0, 0, UIntPtr.Zero);
                Thread.Sleep(35);
            }
        } finally {
            while (held > 0)
                keybd_event(keys[--held], 0, 2, UIntPtr.Zero);
        }
        return true;
    }
}
'@
    $keys = switch ($Shortcut) {
        'Narrator' { 0x5B, 0x11, 0x0D }
        'Clipboard' { 0x5B, 0x56 }
    }
    return [YasbSystemShortcut]::Send([byte[]]$keys)
}

function Change-AccessibilityTool([string]$Name, [string]$Requested) {
    $operation = @{ error = ''; code = '' }
    $toolState = Get-AccessibilityTool $Name
    if ($toolState.state -notin 'On','Off') {
        $operation.error = 'accessibilityUnavailable'
    } elseif ($toolState.state -ne $Requested) {
        try {
            if ($Requested -eq 'On') {
                Start-Process -FilePath $toolState.path
            } elseif ($Name -eq 'Narrator') {
                # Its window can close without stopping speech; the system shortcut targets Narrator itself.
                if (!(Send-WindowsShortcut 'Narrator')) {
                    foreach ($process in $toolState.instances) { Close-AccessibilityTool $process }
                }
            } else {
                foreach ($process in $toolState.instances) { Close-AccessibilityTool $process }
            }
            for ($i = 0; $i -lt 16; $i++) {
                $toolState = Get-AccessibilityTool $Name
                if ($toolState.state -eq $Requested) { break }
                Start-Sleep -Milliseconds 200
            }
            if ($toolState.state -ne $Requested) { $operation.error = 'stateNotConfirmed' }
        } catch {
            $operation.error = 'accessibilityUnavailable'
            $operation.code = Error-Code $_
        }
    }
    return @{ tools = Read-Tools; operation = $operation }
}

if ($Group -eq 'Tools' -and $Action) {
    if (!$Tool -or $Action -notin 'On','Off') { throw 'Tools requires a tool and On or Off.' }
    Change-AccessibilityTool $Tool $Action | ConvertTo-Json -Depth 5 -Compress
    return
}

function Read-ClipboardHistory {
    try {
        $clipboard = [Windows.ApplicationModel.DataTransfer.Clipboard,Windows.ApplicationModel.DataTransfer,ContentType=WindowsRuntime]
        if (!$clipboard::IsHistoryEnabled()) { return @{ status = 'ClipboardHistoryDisabled' } }
        $type = [Windows.ApplicationModel.DataTransfer.ClipboardHistoryItemsResult,Windows.ApplicationModel.DataTransfer,ContentType=WindowsRuntime]
        $history = Wait-WinRT ($clipboard::GetHistoryItemsAsync()) $type 2300
        if ($history.Status -ne 'Success') { return @{ status = [string]$history.Status } }
        if ($ItemId) {
            $selected = $history.Items | Where-Object Id -CEQ $ItemId | Select-Object -First 1
            if (!$selected) { return @{ status = 'ItemDeleted' } }
            return @{ status = [string]$clipboard::SetHistoryItemAsContent($selected) }
        }

        $items = @(foreach ($item in $history.Items) {
            $content = $item.Content
            $kind = if ($content.Contains('Text')) { 'text' } elseif ($content.Contains('Bitmap')) { 'image' } else { 'other' }
            $sample = ''
            if ($Preview -and $kind -eq 'text') {
                try {
                    $text = Wait-WinRT ($content.GetTextAsync()) ([string]) 450
                    $sample = [regex]::Replace($text, '[\s\p{Cc}\p{Cf}]+', ' ').Trim()
                    if ($sample.Length -gt 100) {
                        $length = 100 - [int][char]::IsHighSurrogate($sample[99])
                        $sample = $sample.Substring(0, $length) + [char]0x2026
                    }
                } catch {}
            }
            @{ id = $item.Id; kind = $kind; time = $item.Timestamp.ToString('o'); preview = $sample }
        })
        return @{ status = 'Success'; items = $items }
    } catch {
        return @{ status = 'Error' }
    }
}

if ($Group -eq 'Clipboard') {
    Read-ClipboardHistory | ConvertTo-Json -Depth 5 -Compress
    return
}
if ($Group -eq 'ClipboardShortcut') {
    $sent = $false
    try { $sent = Send-WindowsShortcut 'Clipboard' } catch {}
    $operation = if ($sent) { @{ requested = $true } } else { @{ error = 'clipboardShortcutFailed' } }
    @{ operation = $operation } | ConvertTo-Json -Compress
    return
}

function Read-Connectivity($Result) {
    $Result.airplane = $null
    # Radio presence is independent of whether that radio is currently on.
    try {
        $radio = [Windows.Devices.Radios.Radio,Windows.System.Devices,ContentType=WindowsRuntime]
        $radios = Wait-WinRT ($radio::GetRadiosAsync()) ([System.Collections.Generic.IReadOnlyList[Windows.Devices.Radios.Radio]]) 2200
        $kinds = @($radios | ForEach-Object { [string]$_.Kind })
        $Result.airplane = 'WiFi' -in $kinds -or 'Bluetooth' -in $kinds -or 'MobileBroadband' -in $kinds
    } catch {}
    $Result.hotspot = Read-Hotspot
    $Result.vpn = Read-Vpn
}

$result = @{}
if ($Group -in 'Connectivity','Both') { Read-Connectivity $result }
if ($Group -in 'Battery','Both') {
    try {
        $power = [Windows.System.Power.PowerManager,Windows.System.Power,ContentType=WindowsRuntime]
        $result.batterySaver = [string]$power::EnergySaverStatus
    } catch {
        $result.batterySaver = $null
    }
}
if ($Group -eq 'Tools' -or $IncludeTools) { $result.tools = Read-Tools }
$result | ConvertTo-Json -Depth 5 -Compress
