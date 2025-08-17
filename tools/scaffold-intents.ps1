<#
.SYNOPSIS
Scaffolds one or more intent modules following the repository’s module layout and conventions.

.DESCRIPTION
Creates a module directory, manifest, docs, observability, tests, and placeholders for code/config.
Honors -WhatIf/-Confirm to preview filesystem changes safely.

.PARAMETER Intents
List of intent names (e.g., intent:agent.create) to scaffold.

.PARAMETER ModulesRoot
Root path where modules are created (default: repo modules/).

.EXAMPLE
./tools/scaffold-intents.ps1 -Intents "intent:agent.create","intent:agent.learn"

.EXAMPLE
./tools/scaffold-intents.ps1 -Intents intent:agent.observe -WhatIf
#>
[CmdletBinding(SupportsShouldProcess=$true, ConfirmImpact='Medium')]
param(
  [Parameter(Mandatory=$true)][string[]] $Intents,
  [string] $ModulesRoot = (Join-Path (Split-Path -Parent $PSScriptRoot) "modules")
)

$ErrorActionPreference = "Stop"
Set-StrictMode -Version Latest

# Ensure ModulesRoot exists
if (-not (Test-Path $ModulesRoot)) { New-Item -ItemType Directory -Force -Path $ModulesRoot | Out-Null }

function New-IntentModule {
  [CmdletBinding(SupportsShouldProcess=$true, ConfirmImpact='Medium')]
  param([Parameter(Mandatory)] [string] $Intent)
  # slug: intent:agent.create -> agent-create
  $name = $Intent
  $slug = ($Intent -replace "^intent:", "") -replace "\.", "-"
  $moduleDir = Join-Path $ModulesRoot $slug
  if ($PSCmdlet.ShouldProcess($moduleDir, 'Create module directory')) {
    New-Item -ItemType Directory -Force -Path $moduleDir | Out-Null
  }
  @("src","tests","docs","o11y","pipelines") | ForEach-Object {
    $dirPath = Join-Path $moduleDir $_
    if ($PSCmdlet.ShouldProcess($dirPath, 'Create subdirectory')) {
      New-Item -ItemType Directory -Force -Path $dirPath | Out-Null
    }
  }

  # manifest.json
  $manifest = @"
{
  "`$schema": "../../schemas/intent-manifest.schema.json",
  "name": "$name",
  "slug": "$slug",
  "version": "0.1.0",
  "description": "Atomic intent module for $name",
  "contracts": {
    "inputs": [ { "name": "placeholder", "schema": "any" } ],
    "outputs": [ { "name": "placeholder", "schema": "any" } ],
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
  $manifestPath = Join-Path $moduleDir "manifest.json"
  if ($PSCmdlet.ShouldProcess($manifestPath, 'Write manifest')) {
    $manifest | Out-File -FilePath $manifestPath -Encoding utf8 -Force
  }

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

Auth & Tokens:
- If this intent calls external domains, add them to tools/auth.json under domainTokens and run ./tools/auth-login.ps1 locally.
- Tokens resolve from ENV or SecretManagement using the pattern: <DOMAIN> => ENV KEY: UPPERCASE_NONALNUM_AS_UNDERSCORE + _TOKEN (e.g., api.example.com -> API_EXAMPLE_COM_TOKEN).
"@ | ForEach-Object {
    $docPath = Join-Path $moduleDir "docs\README.md"
    if ($PSCmdlet.ShouldProcess($docPath, 'Write module README')) { $_ | Out-File -FilePath $docPath -Encoding utf8 -Force }
  }

  # o11y (otel collector placeholder)
  $otelSrc = Join-Path (Split-Path -Parent $PSScriptRoot) "ops\otel\otel-collector.default.yaml"
  $otelDest = Join-Path $moduleDir "o11y\otel-collector.yaml"
  if ($PSCmdlet.ShouldProcess($otelDest, 'Write otel collector config')) {
    Get-Content $otelSrc -Raw | Out-File -FilePath $otelDest -Encoding utf8 -Force
  }

  # placeholder test
  @'
param([string]$ModuleDir)
Write-Output "Smoke test for: $ModuleDir"
if (-not (Test-Path (Join-Path $ModuleDir 'manifest.json'))) { throw 'manifest.json missing' }
$m = Get-Content (Join-Path $ModuleDir 'manifest.json') -Raw | ConvertFrom-Json
if (-not $m.name) { throw 'manifest.name missing' }
Write-Output "OK: $($m.name)"
'@ | Out-File -FilePath (Join-Path $moduleDir "tests\contract-smoke.ps1") -Encoding utf8 -Force

  # placeholder src
  $phPath = Join-Path $moduleDir "src\placeholder.txt"
  if ($PSCmdlet.ShouldProcess($phPath, 'Write placeholder src')) {
    "placeholder" | Out-File -FilePath $phPath -Encoding utf8 -Force
  }

  # execution stub
  $execPath = Join-Path $moduleDir 'src\execute.ps1'
  if ($PSCmdlet.ShouldProcess($execPath, 'Write execute stub')) {
@'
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
'@ | Out-File -FilePath $execPath -Encoding utf8 -Force
  }
}

$Intents | ForEach-Object { New-IntentModule -Intent $_ }
