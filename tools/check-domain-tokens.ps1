<#
.SYNOPSIS
Policy check: ensure required domain tokens are available via env or SecretManagement.

.DESCRIPTION
Reads tools/auth.json (if present) for a domainTokens array. For each domain,
attempts to resolve a token using Get-DomainToken (env DOMAIN_TOKEN or SecretStore).
Fails with non-zero exit if any required token is missing. No-op success if no config.
#>
[CmdletBinding()]
param(
  [string]$ConfigPath = (Join-Path $PSScriptRoot 'auth.json')
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

Import-Module (Join-Path $PSScriptRoot 'Auth' 'Auth.psm1') -Force

if (-not (Test-Path $ConfigPath)) {
  Write-Output "No auth.json found. Skipping domain token policy check"
  return
}

try {
  $cfg = Get-Content $ConfigPath -Raw | ConvertFrom-Json
} catch {
  Write-Error 'Invalid JSON in auth config file'
  exit 1
}

$domains = @($cfg.domainTokens)
if (-not $domains -or $domains.Count -eq 0) {
  Write-Output 'No domainTokens defined. Skipping policy check'
  return
}

$missing = @()
foreach ($d in $domains) {
  if (-not $d) { continue }
  $tok = Get-DomainToken -Domain $d
  if (-not $tok) { $missing += $d }
}

if ($missing.Count -gt 0) {
  $list = ($missing -join ', ')
  throw ("Missing required domain tokens -> {0}. Define env vars or secrets using DOMAIN_TOKEN naming convention." -f $list)
}

Write-Output ("All required domain tokens present ({0})" -f $domains.Count)
