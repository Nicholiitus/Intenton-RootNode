param([object]$Payload)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
@{ output = @{ from='parent'; data=$Payload } }
