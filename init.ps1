[CmdletBinding(SupportsShouldProcess=$true, ConfirmImpact='High')]
param(
  [string[]] $Intents = @(
    "intent:agent.create",
    "intent:agent.orchestrate",
    "intent:agent.observe",
    "intent:agent.learn",
    "intent:agent.interact",
    "intent:deploy.agent",
    "intent:scale.agent",
    "intent:monitor.agent",
    "intent:govern.agent",
    "intent:observe.metrics",
    "intent:trace.execution",
    "intent:log.events",
    "intent:alert.thresholds",
    "intent:agent.register",
    "intent:agent.communicate",
    "intent:agent.coordinate",
    "intent:agent.handoff",
    "intent:agent.collaborate",
    "intent:reason.context",
    "intent:plan.actions",
    "intent:store.memory",
    "intent:retrieve.knowledge",
    "intent:secure.agent",
    "intent:authorize.access",
    "intent:enforce.policy",
    "intent:log.audit"
  )
)

$ErrorActionPreference = "Stop"
$PSDefaultParameterValues['Out-File:Encoding'] = 'utf8'
Set-StrictMode -Version Latest
$root = (Resolve-Path ".").Path

function New-Directory {
  [CmdletBinding(SupportsShouldProcess=$true)]
  param([Parameter(Mandatory)][string]$Path)
  if (-not (Test-Path $Path)) {
    if ($PSCmdlet.ShouldProcess($Path, 'Create directory')) {
      New-Item -ItemType Directory -Force -Path $Path | Out-Null
    }
  }
}
function Write-Text {
  [CmdletBinding(SupportsShouldProcess=$true)]
  param([Parameter(Mandatory)][string]$Path, [Parameter(Mandatory)][string]$Content)
  New-Directory (Split-Path -Parent $Path)
  if ($PSCmdlet.ShouldProcess($Path, 'Write text')) {
    $Content | Out-File -FilePath $Path -Force
  }
}

# Base repo layout
New-Directory "$root\modules"
New-Directory "$root\root-node"
New-Directory "$root\tools"
New-Directory "$root\artifacts"
New-Directory "$root\.github\workflows"
New-Directory "$root\docs"
New-Directory "$root\ops\azure\bicep"
New-Directory "$root\ops\azure\policy"
New-Directory "$root\ops\azure\monitor"
New-Directory "$root\ops\otel"
New-Directory "$root\templates"
New-Directory "$root\.vscode"

# .gitignore (generic)
Write-Text "$root\.gitignore" @'
.vscode/
.DS_Store
Thumbs.db
artifacts/
node_modules/
venv/
__pycache__/
*.zip
*.zippit
*.log
*.user
*.suo
'@

# .editorconfig (optional consistency)
Write-Text "$root\.editorconfig" @'
root = true

[*]
charset = utf-8
end_of_line = lf
insert_final_newline = true
indent_style = space
indent_size = 2
'@

# VS Code recommendations
Write-Text "$root\.vscode\extensions.json" @'
{
  "recommendations": [
    "ms-vscode.powershell",
    "ms-azuretools.vscode-azureterraform",
    "ms-azuretools.vscode-bicep",
    "ms-azuretools.vscode-azurefunctions",
    "ms-azuretools.vscode-docker"
  ]
}
'@

# README
Write-Text "$root\README.md" @'
# Intenton Root Node (Unified Microsoft Components)

A recursive, modular system of agentic intents. Each atomic intent lives as its own module ("zippit" artifact)
with contract, policy, and telemetry.

Key components (Microsoft-aligned):
- Root Node: orchestrates recursion, routing, and guardrails
- Agentic modules: leverage Semantic Kernel / AutoGen patterns (pluggable)
- Ops on Azure: Bicep/ARM blueprints, Azure Policy, Azure Monitor, OpenTelemetry
- CI/CD: GitHub Actions (Windows), artifact packaging (zippit)

Quick start
1) Run bootstrap
   pwsh -NoProfile -ExecutionPolicy Bypass -File .\\init.ps1
2) Re-run accelerator to add new intents or rebuild
   pwsh -File .\\accelerate.ps1 -Intents @("intent:new.example")

Structure
- root-node/registry.json: Root Node metadata and discovered intents
- modules/<slug>/: one folder per atomic intent
- tools/: scaffold, validate, test, pack
- artifacts/: built .zippit artifacts
- ops/azure/: infra & governance placeholders
- docs/: architecture and runbooks
'@

# Root Node registry (seed)
Write-Text "$root\root-node\registry.json" @'
{
  "name": "intent:orchestrate.microsoft.global.recursive",
  "pa_id": "TODO",
  "domain": "TODO",
  "scope": "TODO",
  "recursion_limits": { "depth_max": 3, "fanout_max": 5, "budget_max_usd": 50 },
  "routing": { "strategy": "semantic", "fallback": "round_robin" },
  "modules_path": "../modules",
  "intents": []
}
'@

# Root Node constitution (doc)
Write-Text "$root\docs\ROOT_NODE_CONSTITUTION.md" @'
# Root Node Constitution

- Identity (PA ID): TODO
- Domain: TODO
- Scope: TODO
- Orchestration Strategy: semantic routing with safe fallbacks
- Recursion Guardrails: depth=3, fanout=5, budget=$50, timeouts per intent
- SLOs: define per intent; aggregate at Root Node
- Policy: Entra ID, RBAC, data boundary = confidential by default
- Telemetry: OpenTelemetry for traces/metrics/logs; Azure Monitor ingestion
- Change Management: versioned zippits; canary and rollback rules
'@

# Zippit manifest schema (lightweight placeholder)
Write-Text "$root\templates\zippit.manifest.schema.json" @'
{
  "$schema": "http://json-schema.org/draft-07/schema#",
  "title": "Zippit Manifest",
  "type": "object",
  "required": ["name", "version", "contracts", "slos", "policies", "telemetry"],
  "properties": {
    "name": {"type": "string"},
    "slug": {"type": "string"},
    "version": {"type": "string"},
    "description": {"type": "string"},
    "contracts": {
      "type": "object",
      "required": ["inputs", "outputs"],
      "properties": {
        "inputs": {"type": "array"},
        "outputs": {"type": "array"},
        "preconditions": {"type": "array"},
        "postconditions": {"type": "array"},
        "effects": {"type": "array"}
      }
    },
    "slos": {
      "type": "object",
      "properties": {
        "latency_ms_p95": {"type": "number"},
        "availability": {"type": "string"},
        "cost_per_call_max": {"type": "number"}
      }
    },
    "policies": {
      "type": "object",
      "properties": {
        "auth": {"type": "string"},
        "data_boundary": {"type": "string"},
        "allowed_tools": {"type": "array"}
      }
    },
    "telemetry": {
      "type": "object",
      "properties": {
        "metrics": {"type": "array"},
        "traces": {"type": "array"},
        "logs": {"type": "array"}
      }
    },
    "failure_modes": {"type": "array"},
    "tests": {"type": "array"}
  }
}
'@

# Azure ops placeholders
Write-Text "$root\ops\azure\bicep\main.bicep" @'
// Placeholder Bicep template for deploying shared resources
targetScope = 'subscription'

@description('Name prefix')
param namePrefix string

// Example: resource group (for illustration only)
resource rg 'Microsoft.Resources/resourceGroups@2021-04-01' = {
  name: '${namePrefix}-agents-rg'
  location: resourceGroup().location
  tags: {
    'owner': 'root-node'
    'purpose': 'agents'
  }
}
'@

Write-Text "$root\ops\azure\policy\policyset.json" @'
{
  "name": "recursive-governance-baseline",
  "policies": [
    { "policyDefinitionId": "Deny-Resource-Locations", "parameters": { "listOfAllowedLocations": ["eastus","westeurope"] } },
    { "policyDefinitionId": "Enforce-Tag-Owner", "parameters": { "tagName": "owner" } }
  ]
}
'@

Write-Text "$root\ops\azure\monitor\workbook.json" @'
{
  "version": "Notebook/1.0",
  "items": [
    { "type": 1, "content": { "json": "Intent Root Overview" } },
    { "type": 9, "content": { "version": "KqlItem/1.0", "query": "// Add KQL for traces/logs" } }
  ]
}
'@

Write-Text "$root\ops\otel\otel-collector.default.yaml" @'
receivers:
  otlp:
    protocols:
      http:

exporters:
  logging:
    loglevel: info

service:
  pipelines:
    traces:
      receivers: [otlp]
      exporters: [logging]
    metrics:
      receivers: [otlp]
      exporters: [logging]
    logs:
      receivers: [otlp]
      exporters: [logging]
'@

# Tools: scaffold-intents.ps1
Write-Text "$root\tools\scaffold-intents.ps1" @'
param(
  [Parameter(Mandatory=$true)][string[]] $Intents,
  [string] $ModulesRoot = (Join-Path (Split-Path -Parent $PSScriptRoot) "modules")
)

$ErrorActionPreference = "Stop"

function New-Module([string]$intent) {
  # slug: intent:agent.create -> agent-create
  $name = $intent
  $slug = ($intent -replace "^intent:", "") -replace "\.", "-"
  $moduleDir = Join-Path $ModulesRoot $slug
  New-Item -ItemType Directory -Force -Path $moduleDir | Out-Null
  @("src","tests","docs","o11y","pipelines") | ForEach-Object {
    New-Item -ItemType Directory -Force -Path (Join-Path $moduleDir $_) | Out-Null
  }

  # manifest.json
  $manifest = @"
{
  "name": "$name",
  "slug": "$slug",
  "version": "0.1.0",
  "description": "Atomic intent module for $name",
  "contracts": {
    "inputs": [],
    "outputs": [],
    "preconditions": [],
    "postconditions": [],
    "effects": []
  },
  "slos": {
    "latency_ms_p95": 1000,
    "availability": "99.5%",
    "cost_per_call_max": 0.01
  },
  "policies": {
    "auth": "required",
    "data_boundary": "confidential",
    "allowed_tools": []
  },
  "telemetry": {
    "metrics": ["calls_total","errors_total","latency_ms_p95"],
    "traces": ["intent.exec"],
    "logs": ["events","errors"]
  },
  "failure_modes": [
    { "code": "VALIDATION_ERROR", "retry": "none" },
    { "code": "TRANSIENT_ERROR", "retry": "exponential" }
  ],
  "tests": [
    { "name": "contract_smoke", "type": "contract" }
  ]
}
"@
  $manifest | Out-File -FilePath (Join-Path $moduleDir "manifest.json") -Encoding utf8 -Force

  # docs
  @"
# $name

Purpose: TODO  
Atomic Intent: $name

Interface:
- Inputs: TODO
- Outputs: TODO
SLOs: TODO
Policies: TODO
"@ | Out-File -FilePath (Join-Path $moduleDir "docs\README.md") -Encoding utf8 -Force

  # o11y (otel collector placeholder)
  Get-Content (Join-Path (Split-Path -Parent $PSScriptRoot) "ops\otel\otel-collector.default.yaml") -Raw |
    Out-File -FilePath (Join-Path $moduleDir "o11y\otel-collector.yaml") -Encoding utf8 -Force

  # placeholder test
  @"
param([string]$ModuleDir)
Write-Output "Smoke test for: $ModuleDir"
if (-not (Test-Path (Join-Path $ModuleDir 'manifest.json'))) { throw 'manifest.json missing' }
$m = Get-Content (Join-Path $ModuleDir 'manifest.json') -Raw | ConvertFrom-Json
if (-not $m.name) { throw 'manifest.name missing' }
Write-Output "OK: $($m.name)"
"@ | Out-File -FilePath (Join-Path $moduleDir "tests\contract-smoke.ps1") -Encoding utf8 -Force

  # placeholder src
  "placeholder" | Out-File -FilePath (Join-Path $moduleDir "src\placeholder.txt") -Encoding utf8 -Force
}

$Intents | ForEach-Object { New-Module $_ }
'@

# Tools: validate-manifest.ps1
Write-Text "$root\tools\validate-manifest.ps1" @'
param(
  [string] $ModulesRoot = (Join-Path (Split-Path -Parent $PSScriptRoot) "modules")
)
$ErrorActionPreference = "Stop"

$manifests = Get-ChildItem -Path $ModulesRoot -Recurse -Filter "manifest.json"
if (-not $manifests) { Write-Output "No manifests found under $ModulesRoot"; exit 0 }

$failed = @()
foreach ($f in $manifests) {
  try {
    $json = Get-Content $f.FullName -Raw | ConvertFrom-Json
    $required = @("name","version","contracts","slos","policies","telemetry")
    foreach ($k in $required) {
      if (-not ($json.PSObject.Properties.Name -contains $k)) { throw "Missing key: $k" }
    }
    if (-not $json.contracts.inputs) { throw "contracts.inputs missing/empty" }
    if (-not $json.contracts.outputs) { throw "contracts.outputs missing/empty" }
    if (-not $json.slos.latency_ms_p95) { throw "slos.latency_ms_p95 missing" }
    if (-not $json.policies.auth) { throw "policies.auth missing" }
  } catch {
    $failed += [pscustomobject]@{ File = $f.FullName; Error = $_.Exception.Message }
  }
}

if ($failed.Count -gt 0) {
  Write-Output "Manifest validation failures:"
  $failed | Format-Table -AutoSize
  exit 1
} else {
  Write-Output "All manifests valid."
}
'@

# Tools: test-all.ps1
Write-Text "$root\tools\test-all.ps1" @'
param(
  [string] $ModulesRoot = (Join-Path (Split-Path -Parent $PSScriptRoot) "modules")
)
$ErrorActionPreference = "Stop"

$moduleDirs = Get-ChildItem -Directory -Path $ModulesRoot
foreach ($dir in $moduleDirs) {
  $smoke = Join-Path $dir.FullName "tests\contract-smoke.ps1"
  if (Test-Path $smoke) {
    & $smoke -ModuleDir $dir.FullName
  } else {
    Write-Warning "No smoke test: $($dir.Name)"
  }
}
'@

# Tools: pack.ps1
Write-Text "$root\tools\pack.ps1" @'
param(
  [string] $ModulesRoot = (Join-Path (Split-Path -Parent $PSScriptRoot) "modules"),
  [string] $ArtifactsDir = (Join-Path (Split-Path -Parent $PSScriptRoot) "artifacts")
)
$ErrorActionPreference = "Stop"
New-Item -ItemType Directory -Force -Path $ArtifactsDir | Out-Null

$manifests = Get-ChildItem -Path $ModulesRoot -Recurse -Filter "manifest.json"
foreach ($f in $manifests) {
  $json = Get-Content $f.FullName -Raw | ConvertFrom-Json
  $moduleDir = Split-Path -Parent $f.FullName
  $slug = if ($json.slug) { $json.slug } else { ($json.name -replace "^intent:", "") -replace "\.", "-" }
  $artifact = Join-Path $ArtifactsDir ("intent-" + $slug + "-" + $json.version + ".zippit")
  if (Test-Path $artifact) { Remove-Item $artifact -Force }
  Compress-Archive -Path (Join-Path $moduleDir "*") -DestinationPath $artifact -Force
  Write-Output "Packaged $artifact"
}
'@

# Accelerate script: scaffold -> validate -> test -> pack -> update registry
Write-Text "$root\accelerate.ps1" @'
param(
  [string[]] $Intents = @(),
  [switch] $NoPack
)
$ErrorActionPreference = "Stop"
$tools = Join-Path $PSScriptRoot "tools"

if ($Intents.Count -gt 0) {
  & (Join-Path $tools "scaffold-intents.ps1") -Intents $Intents
}

# Refresh registry with discovered intents
$modulesRoot = Join-Path $PSScriptRoot "modules"
$manifests = Get-ChildItem -Path $modulesRoot -Recurse -Filter "manifest.json"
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
& (Join-Path $tools "validate-manifest.ps1")

# Run smoke tests
& (Join-Path $tools "test-all.ps1")

# Package
if (-not $NoPack) {
  & (Join-Path $tools "pack.ps1")
}
'@

# CI workflow (Windows runner)
Write-Text "$root\.github\workflows\ci.yml" @'
name: zippit-ci

on:
  push:
    branches: [ main, master ]
  pull_request:

jobs:
  build:
    runs-on: windows-latest
    steps:
      - uses: actions/checkout@v4
      - name: Validate, test, and pack
        shell: pwsh
        run: |
          ./accelerate.ps1
      - name: Upload artifacts
        uses: actions/upload-artifact@v4
        with:
          name: zippits
          path: artifacts/*.zippit
'@

# Initial scaffold of all intents
& "$root\tools\scaffold-intents.ps1" -Intents $Intents

# Update registry, validate, test, pack
& "$root\accelerate.ps1" -NoPack:$false

Write-Output "`nBootstrap complete. Artifacts under: $root\artifacts"
