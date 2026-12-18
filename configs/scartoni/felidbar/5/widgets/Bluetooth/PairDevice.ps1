[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidatePattern('^[0-9A-Fa-f]{12}$')]
    [string] $Address
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
$runtime = [Runtime.InteropServices.RuntimeEnvironment]::GetRuntimeDirectory()
$metadata = Join-Path $env:WINDIR 'System32\WinMetadata'
$options = New-Object CodeDom.Compiler.CompilerParameters
$options.GenerateInMemory = $true
$options.ReferencedAssemblies.AddRange([string[]] @(
    (Join-Path $metadata 'Windows.Devices.winmd'),
    (Join-Path $metadata 'Windows.Foundation.winmd'),
    (Join-Path $metadata 'Windows.Security.winmd'),
    (Join-Path $runtime 'System.Runtime.dll'),
    (Join-Path $runtime 'System.Runtime.WindowsRuntime.dll'),
    (Join-Path $runtime 'System.Runtime.InteropServices.WindowsRuntime.dll'),
    'System.dll',
    'System.Core.dll',
    'System.Web.Extensions.dll'
))

$compiler = New-Object Microsoft.CSharp.CSharpCodeProvider
try {
    $source = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'PairDevice.cs'))
    $result = $compiler.CompileAssemblyFromSource($options, $source)
    if ($result.Errors.HasErrors) { throw ($result.Errors | Out-String) }
    $null = $result.CompiledAssembly
    [YasbBluetoothPairing]::Run($Address)
} catch {
    [Console]::Error.WriteLine($_.Exception.Message)
    exit 1
} finally {
    $compiler.Dispose()
}
