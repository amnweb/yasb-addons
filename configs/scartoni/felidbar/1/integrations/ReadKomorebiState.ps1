param([Parameter(Mandatory)][string]$Komorebic)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8

# A missing daemon is normal during login and on PCs without Komorebi.
if (-not (Get-Process -Name komorebi -ErrorAction SilentlyContinue)) {
    '{}'
    exit
}

& $Komorebic state
exit $LASTEXITCODE
