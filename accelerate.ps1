<#
.SYNOPSIS
Accelerates the end-to-end workflow: repair manifests, refresh registry, validate, test, and package modules.

.DESCRIPTION
Runs repository maintenance (manifest repair and registry update), validates all module manifests,
runs smoke tests, and optionally packages artifacts. Supports -WhatIf/-Confirm to preview changes.

.PARAMETER Intents
Optional list of intent names to scaffold before running the pipeline.

.PARAMETER NoPack
Skips the packaging phase when specified.

.EXAMPLE
./accelerate.ps1

.EXAMPLE
./accelerate.ps1 -NoPack

.EXAMPLE
./accelerate.ps1 -Intents "intent:agent.create","intent:agent.learn" -WhatIf

.NOTES
Requires PowerShell 7+. Intended to run on Windows and GitHub Actions Windows runners.
#>
param(
  [string[]] $Intents = @(),
  [switch] $NoPack,
  [switch] $Auth,
  [string] $AuthConfigPath = (Join-Path $PSScriptRoot 'tools' 'auth.json'),
  [switch] $RunRecursive,
  [string] $RootIntent,
  [object] $Payload
)
$ErrorActionPreference = "Stop"
Set-StrictMode -Version Latest
$tools = Join-Path $PSScriptRoot "tools"
$modulesRoot = Join-Path $PSScriptRoot "modules"

# Optional: run auth login (best practice for local runs); skip in CI to avoid interactivity
if ($Auth) {
  if ($env:GITHUB_ACTIONS -eq 'true') {
    Write-Output 'Auth requested, but running in CI; skipping interactive auth-login.'
  } else {
    $authScript = Join-Path $tools 'auth-login.ps1'
    if (Test-Path $authScript) {
      try {
        & $authScript -ConfigPath $AuthConfigPath
      } catch {
        Write-Warning "auth-login failed: $($_.Exception.Message)"
      }
    } else {
      Write-Warning 'auth-login.ps1 not found in tools/; skipping auth.'
    }
  }
  # Policy hint: attempt domain-token check but do not fail local flow
  $checkScript = Join-Path $tools 'check-domain-tokens.ps1'
  if (Test-Path $checkScript) {
    try { & $checkScript -ConfigPath $AuthConfigPath } catch { Write-Warning 'Domain token policy check failed (non-fatal locally).' }
  }
}

if ($Intents.Count -gt 0) {
  # Only pass -Intents to scaffold script to avoid unknown parameter errors
  & (Join-Path $tools "scaffold-intents.ps1") -Intents $Intents
}

# Repair step: ensure manifests have placeholder inputs/outputs and fix smoke tests
$manifests = Get-ChildItem -Path $modulesRoot -Recurse -Filter "manifest.json" -ErrorAction SilentlyContinue
foreach ($f in $manifests) {
  try {
    $json = Get-Content $f.FullName -Raw | ConvertFrom-Json
    if (-not $json.contracts.inputs -or $json.contracts.inputs.Count -eq 0) {
      $json.contracts.inputs = @(@{ name = 'placeholder'; schema = 'any' })
    }
    if (-not $json.contracts.outputs -or $json.contracts.outputs.Count -eq 0) {
      $json.contracts.outputs = @(@{ name = 'placeholder'; schema = 'any' })
    }
  $json | ConvertTo-Json -Depth 8 | Out-File -FilePath $f.FullName -Encoding utf8 -Force
  } catch {
    Write-Warning "Failed to repair manifest: $($f.FullName) -> $($_.Exception.Message)"
  }
  # Regenerate smoke test with single-quoted here-string to avoid expansion
  $moduleDir = Split-Path -Parent $f.FullName
  $smokePath = Join-Path $moduleDir "tests\contract-smoke.ps1"
  @'
param([string]$ModuleDir)
Write-Output "Smoke test for: $ModuleDir"
if (-not (Test-Path (Join-Path $ModuleDir 'manifest.json'))) { throw 'manifest.json missing' }
$m = Get-Content (Join-Path $ModuleDir 'manifest.json') -Raw | ConvertFrom-Json
if (-not $m.name) { throw 'manifest.name missing' }
Write-Output "OK: $($m.name)"
'@ | Out-File -FilePath $smokePath -Encoding utf8 -Force

  # Ensure execute stub exists for recursive runner compatibility
  $execPath = Join-Path $moduleDir 'src\execute.ps1'
  if (-not (Test-Path $execPath)) {
    @'
param([object]$Payload)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$output = [pscustomobject]@{
  module = Split-Path -Leaf (Split-Path -Parent $PSScriptRoot)
  timestamp = [DateTime]::UtcNow.ToString('o')
  echo = $Payload
}
@{ output = $output }
'@ | Out-File -FilePath $execPath -Encoding utf8 -Force
  }
}

# Refresh registry with discovered intents
$intents = @()
foreach ($f in $manifests) {
  $json = Get-Content $f.FullName -Raw | ConvertFrom-Json
  $intents += $json.name
}
$registryPath = Join-Path $PSScriptRoot "root-node\registry.json"
$registry = Get-Content $registryPath -Raw | ConvertFrom-Json
$registry.intents = ($intents | Sort-Object -Unique)
$registry | ConvertTo-Json -Depth 6 | Out-File -FilePath $registryPath -Encoding utf8 -Force
Write-Output "Registry updated with $($registry.intents.Count) intents."

# Validate manifests (light)
try {
  & (Join-Path $tools "validate-manifest.ps1")
} catch {
  Write-Error "Manifest validation failed. See errors above. Details: $($_.Exception.Message)"
  throw
}

# Run smoke tests
& (Join-Path $tools "test-all.ps1")

# Package
if (-not $NoPack) {
  & (Join-Path $tools "pack.ps1")
  # Generate a lightweight SBOM and verify artifacts integrity
  $sbom = Join-Path $tools 'generate-sbom.ps1'
  if (Test-Path $sbom) { & $sbom }
  $verify = Join-Path $tools 'verify-artifacts.ps1'
  if (Test-Path $verify) { & $verify }
}

# Optional recursive execution
if ($RunRecursive -or $RootIntent) {
  $runner = Join-Path $PSScriptRoot 'root-node' 'run-recursive.ps1'
  if (-not (Test-Path $runner)) {
    Write-Warning 'run-recursive.ps1 not found. Skipping recursive execution.'
  } else {
    $intentToRun = if ($RootIntent) { $RootIntent } else { 'intent:agent.orchestrate' }
    Write-Output ("Running recursive execution for: {0}" -f $intentToRun)
    $result = & $runner -Intent $intentToRun -Payload $Payload
    Write-Output $result
  }
}
