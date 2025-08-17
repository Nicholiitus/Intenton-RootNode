[CmdletBinding(SupportsShouldProcess=$true)]
param(
  [string] $ModulesRoot = (Join-Path (Split-Path -Parent $PSScriptRoot) 'modules'),
  [string] $SchemaRelative = '../../schemas/intent-manifest.schema.json'
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

if (-not (Test-Path $ModulesRoot)) { Write-Output "Modules root not found: $ModulesRoot"; exit 0 }

$updated = 0
Get-ChildItem -Path $ModulesRoot -Recurse -Filter 'manifest.json' | ForEach-Object {
  $path = $_.FullName
  $json = Get-Content $path -Raw | ConvertFrom-Json
  if (-not ($json.PSObject.Properties.Name -contains '$schema')) {
    $json | Add-Member -NotePropertyName '$schema' -NotePropertyValue $SchemaRelative
    if ($PSCmdlet.ShouldProcess($path, 'Insert $schema reference')) {
      $json | ConvertTo-Json -Depth 10 | Out-File -FilePath $path -Encoding utf8 -Force
    }
    $updated++
  }
}

Write-Output ("Updated {0} manifest(s) with `$schema." -f $updated)
