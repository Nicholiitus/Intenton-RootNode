[CmdletBinding(SupportsShouldProcess=$false)]
param(
  [string] $ModulesRoot = (Join-Path (Split-Path -Parent $PSScriptRoot) 'modules'),
  [string] $RegistryPath = (Join-Path (Split-Path -Parent $PSScriptRoot) 'root-node\registry.json'),
  [string] $PlanPath = (Join-Path (Split-Path -Parent $PSScriptRoot) 'root-node\decomposition.plan.json'),
  [int] $MaxDepth = 3
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

function Get-Manifest($dir) {
  $p = Join-Path $dir 'manifest.json'
  if (-not (Test-Path $p)) { return $null }
  return (Get-Content $p -Raw | ConvertFrom-Json)
}

if (-not (Test-Path $PlanPath)) { Write-Output "No decomposition plan found at $PlanPath"; exit 0 }
$plan = Get-Content $PlanPath -Raw | ConvertFrom-Json
$edges = @{}
foreach ($entry in $plan.plans) {
  $edges[$entry.parent] = $entry.children
}

# Build adjacency and collect required intents
$required = New-Object System.Collections.Generic.HashSet[string]
$queue = New-Object System.Collections.Generic.Queue[object]
$rootReg = Get-Content $RegistryPath -Raw | ConvertFrom-Json
foreach ($i in $rootReg.intents) { $required.Add($i) | Out-Null }

# BFS to requested depth
foreach ($root in $rootReg.intents) { $queue.Enqueue([pscustomobject]@{ intent=$root; depth=0 }) }
while ($queue.Count -gt 0) {
  $item = $queue.Dequeue()
  $intent = $item.intent; $d = $item.depth
  if ($d -ge $MaxDepth) { continue }
  if ($edges.ContainsKey($intent)) {
    foreach ($child in $edges[$intent]) {
      if (-not $required.Contains($child)) { $required.Add($child) | Out-Null; $queue.Enqueue([pscustomobject]@{ intent=$child; depth=$d+1 }) }
    }
  }
}

# Scaffold any missing children
$missing = @()
foreach ($i in $required) {
  $slug = ($i -replace '^intent:', '') -replace '\.', '-'
  $dir = Join-Path $ModulesRoot $slug
  if (-not (Test-Path $dir)) { $missing += $i }
}
if ($missing.Count -gt 0) {
  & (Join-Path $PSScriptRoot 'scaffold-intents.ps1') -Intents $missing
}

# Refresh registry and validate (no pack); abort if it fails
try {
  & (Join-Path (Split-Path -Parent $PSScriptRoot) 'accelerate.ps1') -NoPack:$true
} catch {
  Write-Error "Pre-pack accelerate step failed. Aborting recursive build. Details: $($_.Exception.Message)"
  throw
}

# Validate, test, and pack (will fail-fast if validation fails)
& (Join-Path (Split-Path -Parent $PSScriptRoot) 'accelerate.ps1')
