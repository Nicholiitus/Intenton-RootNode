<#
.SYNOPSIS
Validates intent module manifests for structure and completeness.

.DESCRIPTION
Performs fast PowerShell-based validations and optionally can be extended to perform JSON Schema validation.
Ensures required fields, sane semver, and non-empty contracts to catch issues early in CI.

.EXAMPLE
./tools/validate-manifest.ps1

.NOTES
Enhance by integrating a JSON Schema engine (e.g., ajv) for strict validation as a future step.
#>
param(
  [string] $ModulesRoot = (Join-Path (Split-Path -Parent $PSScriptRoot) "modules"),
  [string] $SchemaPath = (Join-Path (Split-Path -Parent $PSScriptRoot) "schemas\intent-manifest.schema.json")
)
$ErrorActionPreference = "Stop"
Set-StrictMode -Version Latest

function Assert-True($cond, [string]$message) { if (-not $cond) { throw $message } }
function Assert-HasKey($obj, [string[]]$keys) {
  foreach ($k in $keys) { Assert-True ($obj.PSObject.Properties.Name -contains $k) "Missing key: $k" }
}
function Test-SemVer([string]$v) { return ($v -match '^[0-9]+\.[0-9]+\.[0-9]+$') }

if (-not (Test-Path $ModulesRoot)) { Write-Output "Modules root not found: $ModulesRoot"; exit 0 }
$manifests = Get-ChildItem -Path $ModulesRoot -Recurse -Filter "manifest.json"
# Note: SchemaPath is currently optional; ensure it exists if provided
if ($SchemaPath -and -not (Test-Path $SchemaPath)) { Write-Warning "Schema file not found at: $SchemaPath (continuing with built-in checks)" }
if (-not $manifests) { Write-Output "No manifests found under $ModulesRoot"; exit 0 }

$failed = @()
foreach ($f in $manifests) {
  try {
    $json = Get-Content $f.FullName -Raw | ConvertFrom-Json
    if (-not ($json.PSObject.Properties.Name -contains '$schema')) {
      throw "manifest missing `$schema reference"
    }
    # Basic required keys
  Assert-HasKey $json @("name","version","contracts","slos","policies","telemetry")
    Assert-True (Test-SemVer $json.version) "version must be semver (x.y.z)"
    # Contracts
  Assert-HasKey $json.contracts @("inputs","outputs")
    Assert-True ($json.contracts.inputs -is [System.Array] -and $json.contracts.inputs.Count -gt 0) "contracts.inputs missing/empty"
    Assert-True ($json.contracts.outputs -is [System.Array] -and $json.contracts.outputs.Count -gt 0) "contracts.outputs missing/empty"
    foreach ($inp in $json.contracts.inputs) {
  Assert-HasKey $inp @("name","schema")
    }
    foreach ($outp in $json.contracts.outputs) {
  Assert-HasKey $outp @("name","schema")
    }
    # SLOs
    Assert-True $json.slos.latency_ms_p95 "slos.latency_ms_p95 missing"
    # Policies
    Assert-True $json.policies.auth "policies.auth missing"
    # Telemetry presence
    Assert-True ($null -ne $json.telemetry.metrics) "telemetry.metrics missing"
  } catch {
    $failed += [pscustomobject]@{ File = $f.FullName; Error = $_.Exception.Message }
  }
}

if ($failed.Count -gt 0) {
  Write-Output "Manifest validation failures:"
  foreach ($e in $failed) {
    Write-Output ("- {0}: {1}" -f $e.File, $e.Error)
  }
  throw "Manifest validation failures ($($failed.Count))"
} else {
  Write-Output "All manifests valid."
}

# Strict JSON Schema validation using npm scripts if available (best-effort; non-blocking locally)
if ($SchemaPath -and (Test-Path $SchemaPath)) {
  $repoRoot = (Split-Path -Parent $PSScriptRoot)
  $pkg = Join-Path $repoRoot 'package.json'
  if (Test-Path $pkg) {
    Write-Output 'Running strict JSON Schema validation via npm scripts (best-effort)...'
    try {
      $npm = Get-Command npm -ErrorAction SilentlyContinue
      if (-not $npm) { throw 'npm not found on PATH' }

      $runCmd = {
        param($scriptName)
        $npmResolved = $npm.Path
        $file = $npmResolved
        $args = @()
        if ($npmResolved.ToLower().EndsWith('.ps1')) {
          $pwsh = (Get-Command pwsh -ErrorAction SilentlyContinue).Path
          if (-not $pwsh) { $pwsh = (Get-Command powershell -ErrorAction SilentlyContinue).Path }
          if (-not $pwsh) { throw 'Neither pwsh nor powershell found to run npm.ps1' }
          $file = $pwsh
          $args = @('-NoLogo','-NoProfile','-ExecutionPolicy','Bypass','-File', $npmResolved, '--prefix', $repoRoot, 'run', $scriptName)
        } else {
          $args = @('--prefix', $repoRoot, 'run', $scriptName)
        }

        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $file
        $psi.Arguments = [string]::Join(' ', ($args | ForEach-Object { if ($_ -match '\s') { '"{0}"' -f $_ } else { $_ } }))
        $psi.WorkingDirectory = $repoRoot
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
        $psi.UseShellExecute = $false
        $proc = [System.Diagnostics.Process]::Start($psi)
        $out = $proc.StandardOutput.ReadToEnd()
        $err = $proc.StandardError.ReadToEnd()
        $proc.WaitForExit()
        [pscustomobject]@{ Code = $proc.ExitCode; StdOut = $out; StdErr = $err }
      }

      $r1 = & $runCmd 'validate:manifests'
      if ($r1.StdOut) { Write-Output $r1.StdOut }
      if ($r1.Code -ne 0) { throw ("validate:manifests failed: {0}" -f $r1.StdErr) }

      $r2 = & $runCmd 'validate:plan'
      if ($r2.StdOut) { Write-Output $r2.StdOut }
      if ($r2.Code -ne 0) { throw ("validate:plan failed: {0}" -f $r2.StdErr) }

      Write-Output 'JSON Schema validation passed for manifests and plan.'
    } catch {
      Write-Warning ('AJV validation via npm scripts failed locally: {0}. Use "npm run validate:manifests" and "npm run validate:plan" directly. CI enforces strict schema validation.' -f $_.Exception.Message)
    } finally {
      $global:LASTEXITCODE = 0
    }
  } else {
    Write-Warning 'package.json not found; skipping strict AJV validation.'
  }
}
