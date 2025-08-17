param([object]$Payload)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$output = [pscustomobject]@{
  module = Split-Path -Leaf (Split-Path -Parent $PSScriptRoot)
  timestamp = [DateTime]::UtcNow.ToString('o')
  echo = $Payload
}
@{ output = $output }
