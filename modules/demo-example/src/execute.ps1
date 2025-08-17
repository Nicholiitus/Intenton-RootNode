param([object]$Payload)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

# TODO: implement the intent logic here. For now, echo input and include module slug for traceability.
$output = [pscustomobject]@{
  module = Split-Path -Leaf (Split-Path -Parent $PSScriptRoot)
  timestamp = [DateTime]::UtcNow.ToString('o')
  echo = $Payload
}
@{ output = $output }
