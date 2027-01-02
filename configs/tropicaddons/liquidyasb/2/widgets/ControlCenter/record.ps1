# Records the default microphone until the stop file appears, then saves a WAV file. Windows' own MCI does the work.
param([Parameter(Mandatory)][string]$Folder, [Parameter(Mandatory)][string]$StopFile, [switch]$Probe)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false)
function Say($Value) { [Console]::Out.WriteLine(($Value | ConvertTo-Json -Compress)); [Console]::Out.Flush() }
try {
    Add-Type -Namespace Liquid -Name Mci -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("winmm.dll", CharSet = System.Runtime.InteropServices.CharSet.Unicode, EntryPoint = "mciSendStringW")]
public static extern int Send(string command, System.Text.StringBuilder answer, int size, System.IntPtr window);
'@
    function Send-Mci([string]$Command) {
        $code = [Liquid.Mci]::Send($Command, $null, 0, [IntPtr]::Zero)
        if ($code) { throw "MCI $code" }
    }
    $null = [IO.Directory]::CreateDirectory($Folder)
    if ([IO.File]::Exists($StopFile)) { [IO.File]::Delete($StopFile) }
    Send-Mci 'open new type waveaudio alias memo'
    Send-Mci 'set memo time format ms bitspersample 16 channels 1 samplespersec 44100 bytespersec 88200 alignment 2'
    if ($Probe) { Send-Mci 'close memo'; Say @{ status = 'probe' }; exit 0 }
    Send-Mci 'record memo'
    Say @{ status = 'recording' }
    # Four hours are over a gigabyte, a forgotten recording ends there
    $end = [datetime]::UtcNow.AddHours(4)
    while (![IO.File]::Exists($StopFile) -and [datetime]::UtcNow -lt $end) { Start-Sleep -Milliseconds 120 }
    Send-Mci 'stop memo'
    $file = Join-Path $Folder ([datetime]::Now.ToString('yyyy-MM-dd HH.mm.ss') + '.wav')
    Send-Mci "save memo `"$file`""
    Send-Mci 'close memo'
    if ([IO.File]::Exists($StopFile)) { [IO.File]::Delete($StopFile) }
    Say @{ status = 'saved'; file = $file }
} catch {
    Say @{ status = 'failed'; error = $_.Exception.Message }
    exit 1
}
