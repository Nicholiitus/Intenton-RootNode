param(
  [string] $ModulesRoot = (Join-Path (Split-Path -Parent $PSScriptRoot) "modules")
)
$ErrorActionPreference = "Stop"
Set-StrictMode -Version Latest

$moduleDirs = Get-ChildItem -Directory -Path $ModulesRoot
foreach ($dir in $moduleDirs) {
  $smoke = Join-Path $dir.FullName "tests\contract-smoke.ps1"
  if (Test-Path $smoke) {
  & $smoke -ModuleDir $dir.FullName
  } else {
    Write-Warning "No smoke test: $($dir.Name)"
  }
}
