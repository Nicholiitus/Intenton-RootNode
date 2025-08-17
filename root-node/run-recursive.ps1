<#
.SYNOPSIS
Executes an intent recursively using the decomposition plan and module execute stubs.

.DESCRIPTION
Given a root intent and an optional input payload, resolves children from root-node/decomposition.plan.json
and executes each child depth-first up to recursion_limits.depth_max and fanout_max. Each module should
expose src/execute.ps1 which accepts -Input and returns an object with Output and optionally Children overrides.

.PARAMETER Intent
The root intent name to execute.

.PARAMETER Input
Arbitrary JSON or hashtable representing the input for the intent.
#>
[CmdletBinding()]
param(
  [Parameter(Mandatory)][string]$Intent,
  [Parameter()][object]$Payload,
  [string]$PlanPath,
  [string]$ModulesRoot
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$repoRoot = Split-Path -Parent $PSScriptRoot
$registry = Get-Content (Join-Path $PSScriptRoot 'registry.json') -Raw | ConvertFrom-Json
$planPath = if ($PlanPath) { $PlanPath } else { (Join-Path $PSScriptRoot 'decomposition.plan.json') }
$plan = if (Test-Path $planPath) { Get-Content $planPath -Raw | ConvertFrom-Json } else { @{ plans = @() } }
$modulesRoot = if ($ModulesRoot) { Resolve-Path $ModulesRoot } else { Resolve-Path (Join-Path $repoRoot 'modules') }
$limits = $registry.recursion_limits

function Get-Child($name) {
  foreach ($p in $plan.plans) {
    if ($p.parent -eq $name) { return @($p.children) }
  }
  return @()
}

function Invoke-Intent([string]$name, [object]$payload, [int]$depth) {
  if ($depth -gt $limits.depth_max) { return @{ name=$name; skipped=$true; reason='depth_max' } }
  # locate module dir using slug
  $slug = ($name -replace '^intent:', '') -replace '\.', '-'
  $moduleDir = Join-Path $modulesRoot $slug
  $exec = Join-Path $moduleDir 'src' 'execute.ps1'
  $result = $null
  if (Test-Path $exec) {
    $inputObj = $payload
    $result = & $exec -Payload $inputObj
  } else {
    $result = @{ name=$name; output=$payload; note='no execute.ps1, passthrough' }
  }
  $children = @(Get-Child $name)
  if ($children.Count -gt $limits.fanout_max) { $children = $children[0..($limits.fanout_max-1)] }
  $childResults = @()
  foreach ($c in $children) {
    $childResults += Invoke-Intent -name $c -payload $result.output -depth ($depth+1)
  }
  return @{ name=$name; output=$result.output; children=$childResults }
}

$root = Invoke-Intent -name $Intent -payload $Payload -depth 1
$root | ConvertTo-Json -Depth 12
