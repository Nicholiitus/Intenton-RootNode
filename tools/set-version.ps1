[CmdletBinding(SupportsShouldProcess=$true, ConfirmImpact='Low')]
param(
  [Parameter(Mandatory=$true)][ValidatePattern('^\d+\.\d+\.\d+$')] [string] $Version,
  [string] $ModulesRoot = (Join-Path (Split-Path -Parent $PSScriptRoot) 'modules')
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

if (-not (Test-Path $ModulesRoot)) { throw "Modules root not found: $ModulesRoot" }
$manifests = Get-ChildItem -Path $ModulesRoot -Recurse -Filter 'manifest.json'
foreach ($f in $manifests) {
  $json = Get-Content $f.FullName -Raw | ConvertFrom-Json
  $old = $json.version
  $json.version = $Version
  if ($PSCmdlet.ShouldProcess($f.FullName, "Set version $old -> $Version")) {
    $json | ConvertTo-Json -Depth 8 | Out-File -FilePath $f.FullName -Encoding utf8 -Force
  }
  Write-Output "Set $($json.name) -> $Version"
}
