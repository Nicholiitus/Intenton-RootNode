<#
.SYNOPSIS
Automates login to configured providers with browser/device flows and loads domain tokens.

.DESCRIPTION
Reads ./auth.json if present or accepts -ConfigPath. Supports providers: azure, github, gcp, aws.
Also supports domainTokens: ["api.example.com","service.foo.local"], which are loaded into
process env as DOMAIN_TOKEN keys if found via env or SecretManagement.
#>
[CmdletBinding()]
param(
  [string]$ConfigPath = (Join-Path $PSScriptRoot 'auth.json')
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

Import-Module (Join-Path $PSScriptRoot 'Auth' 'Auth.psm1') -Force

$cfg = @{ providers = @(); domainTokens = @() }
if (Test-Path $ConfigPath) {
  try { $cfg = Get-Content $ConfigPath -Raw | ConvertFrom-Json } catch { Write-Warning "Invalid auth config JSON: $ConfigPath" }
}

foreach ($p in $cfg.providers) {
  switch ($p.ToString().ToLower()) {
    'azure'  { Connect-Azure } 
    'github' { Connect-GitHub }
    'gcp'    { Connect-GCP }
    'aws'    { Connect-AWS }
    default  { Write-Warning "Unknown provider in auth config: $p" }
  }
}

foreach ($d in $cfg.domainTokens) {
  $tok = Get-DomainToken -Domain $d
  if ($tok) {
    $key = ($d -replace '[^A-Za-z0-9]+','_').ToUpper() + '_TOKEN'
    [System.Environment]::SetEnvironmentVariable($key, $tok, 'Process')
    Write-Output "Loaded token for $d into $key"
  } else {
    Write-Warning "No token available for domain: $d"
  }
}

Write-Output 'Auth login completed.'
