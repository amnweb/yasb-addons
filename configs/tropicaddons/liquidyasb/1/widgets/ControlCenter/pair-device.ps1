param([string]$Address, [switch]$Probe)
$ErrorActionPreference='Stop'
[Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false)
try {
    Add-Type -AssemblyName System.Runtime.WindowsRuntime
    $null=[Windows.Devices.Enumeration.DeviceInformation, Windows.Devices.Enumeration, ContentType=WindowsRuntime]
    $null=[Windows.Devices.Enumeration.DeviceInformationCollection, Windows.Devices.Enumeration, ContentType=WindowsRuntime]
    $null=[Windows.Devices.Enumeration.DevicePairingResult, Windows.Devices.Enumeration, ContentType=WindowsRuntime]
    $null=[Windows.Devices.Bluetooth.BluetoothDevice, Windows.Devices.Bluetooth, ContentType=WindowsRuntime]
    $null=[Windows.Devices.Bluetooth.BluetoothLEDevice, Windows.Devices.Bluetooth, ContentType=WindowsRuntime]
    $asTask=[System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
        $_.Name -eq 'AsTask' -and $_.IsGenericMethodDefinition -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1'
    } | Select-Object -First 1
    if(!$asTask){throw 'WinRT task bridge unavailable'}
    function Await-Operation($Operation,[type]$ResultType,[int]$Timeout=15000) {
        $task=$asTask.MakeGenericMethod($ResultType).Invoke($null,@($Operation))
        if(!$task.Wait($Timeout)){throw 'Windows operation timed out'}
        return ,$task.Result
    }
    if($Probe){
        $q=[Windows.Devices.Bluetooth.BluetoothDevice]::GetDeviceSelectorFromPairingState($true)
        $list=Await-Operation ([Windows.Devices.Enumeration.DeviceInformation]::FindAllAsync($q)) ([Windows.Devices.Enumeration.DeviceInformationCollection])
        @{ok=$true;count=$list.Count;status='Probe'} | ConvertTo-Json -Compress
        exit 0
    }
    if($Address -notmatch '^[0-9A-Fa-f:-]{12,17}$'){throw 'Invalid Bluetooth address'}
    $hex=$Address -replace '[:-]',''
    if($hex -notmatch '^[0-9A-Fa-f]{12}$'){throw 'Invalid Bluetooth address'}
    $n=[Convert]::ToUInt64($hex,16)
    $selectors=@(
        [Windows.Devices.Bluetooth.BluetoothDevice]::GetDeviceSelectorFromBluetoothAddress($n),
        [Windows.Devices.Bluetooth.BluetoothLEDevice]::GetDeviceSelectorFromBluetoothAddress($n)
    )
    foreach($q in $selectors){
        $list=Await-Operation ([Windows.Devices.Enumeration.DeviceInformation]::FindAllAsync($q)) ([Windows.Devices.Enumeration.DeviceInformationCollection]) 12000
        foreach($d in $list){
            if($d.Pairing.IsPaired){@{ok=$true;status='AlreadyPaired'} | ConvertTo-Json -Compress;exit 0}
            if(!$d.Pairing.CanPair){continue}
            # Basic pairing leaves consent and PIN verification with Windows.
            $result=Await-Operation ($d.Pairing.PairAsync()) ([Windows.Devices.Enumeration.DevicePairingResult]) 55000
            $status=$result.Status.ToString()
            @{ok=($status -in @('Paired','AlreadyPaired'));status=$status} | ConvertTo-Json -Compress
            exit 0
        }
    }
    @{ok=$false;status='NotFoundOrNotPairable'} | ConvertTo-Json -Compress
}catch{
    @{ok=$false;status='Error';error=$_.Exception.Message} | ConvertTo-Json -Compress
}