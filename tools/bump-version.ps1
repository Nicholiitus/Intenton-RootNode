[CmdletBinding(SupportsShouldProcess=$true, ConfirmImpact='Low')]
param(
  [Parameter(Mandatory=$true)][ValidateSet('major','minor','patch')] [string] $Part,
  [string] $ModulesRoot = (Join-Path (Split-Path -Parent $PSScriptRoot) 'modules')
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$manifests = Get-ChildItem -Path $ModulesRoot -Recurse -Filter 'manifest.json'
foreach ($f in $manifests) {
  $json = Get-Content $f.FullName -Raw | ConvertFrom-Json
  if ($json.version -notmatch '^(\d+)\.(\d+)\.(\d+)$') { Write-Warning "Skipping non-semver: $($f.FullName)"; continue }
  $maj = [int]$Matches[1]; $min = [int]$Matches[2]; $pat = [int]$Matches[3]
  switch ($Part) {
    'major' { $maj++; $min = 0; $pat = 0 }
    'minor' { $min++; $pat = 0 }
    'patch' { $pat++ }
  }
  $newVersion = "$maj.$min.$pat"
  $json.version = $newVersion
  if ($PSCmdlet.ShouldProcess($f.FullName, "Write bumped version $newVersion")) {
    $json | ConvertTo-Json -Depth 8 | Out-File -FilePath $f.FullName -Encoding utf8 -Force
  }
  Write-Output "Bumped $($json.name) -> $newVersion"
}
