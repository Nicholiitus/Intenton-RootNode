<#
.SYNOPSIS
Bootstrap auth providers, domains, and tokens for this repo.

.DESCRIPTION
- Updates tools/auth.json with provided providers and domains (unioning with existing values).
- Optionally persists tokens to SecretManagement (SecretStore) or sets them for the current process.
- Validates required domain tokens via tools/check-domain-tokens.ps1.

.PARAMETER Providers
List of providers to record in tools/auth.json (e.g., azure, github, gcp, aws).

.PARAMETER Domains
List of domains that require tokens (recorded into tools/auth.json domainTokens).

.PARAMETER Tokens
Hashtable mapping domain => token value. If -Persist is supplied, tokens are stored in SecretStore.
Otherwise they are set for the current process only.

.PARAMETER Persist
Persist tokens to SecretStore.

.PARAMETER ConfigPath
Path to auth.json (default: tools/auth.json)
#>
[CmdletBinding()]
param(
  [string[]]$Providers = @(),
  [string[]]$Domains = @(),
  [hashtable]$Tokens,
  [switch]$Persist,
  [string]$ConfigPath = (Join-Path $PSScriptRoot 'auth.json')
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$authDir = Split-Path -Parent $ConfigPath
if (-not (Test-Path $authDir)) { New-Item -ItemType Directory -Force -Path $authDir | Out-Null }

function Convert-DomainToKey {
  param([Parameter(Mandatory)][string]$Domain)
  $base = ($Domain -replace "[^A-Za-z0-9]+","_").ToUpper()
  return "$base`_TOKEN"
}

# Load or initialize config
$cfg = [ordered]@{ providers = @(); domainTokens = @() }
if (Test-Path $ConfigPath) {
  try {
    $cfg = Get-Content $ConfigPath -Raw | ConvertFrom-Json
  } catch {
    Write-Error 'auth.json exists but is not valid JSON.'
    throw
  }
}

# Merge providers
if ($Providers -and $Providers.Count -gt 0) {
  $cfg.providers = @($cfg.providers + $Providers | ForEach-Object { $_.ToString().ToLower() } | Sort-Object -Unique)
}

# Merge domains
if ($Domains -and $Domains.Count -gt 0) {
  $cfg.domainTokens = @($cfg.domainTokens + $Domains | Sort-Object -Unique)
}

# Persist config
$cfg | ConvertTo-Json -Depth 6 | Out-File -FilePath $ConfigPath -Encoding utf8 -Force
Write-Output "Updated auth config at: $ConfigPath"

# Handle tokens
if ($Tokens) {
  # Import SecretManagement helpers if needed
  $authModulePath = Join-Path $PSScriptRoot 'Auth' 'Auth.psm1'
  if (Test-Path $authModulePath) { Import-Module $authModulePath -Force }

  foreach ($k in $Tokens.Keys) {
    $domain = [string]$k
    $token = [string]$Tokens[$k]
    if (-not $token) { continue }
    $envKey = Convert-DomainToKey -Domain $domain
    if ($Persist) {
      try {
        # Use SecretManagement if available, else fallback to warning
        if (Get-Module -ListAvailable -Name Microsoft.PowerShell.SecretManagement) {
          # Store token as plain string in SecretManagement; secure conversion avoided for lint compliance
          Set-Secret -Name $envKey -Secret $token -ErrorAction Stop | Out-Null
          Write-Output "Persisted secret for: $domain as $envKey"
        } else {
          Write-Warning 'SecretManagement not installed; install Microsoft.PowerShell.SecretManagement and Microsoft.PowerShell.SecretStore to persist.'
        }
      } catch {
        Write-Error ("Failed to persist secret for {0}" -f $domain)
      }
    } else {
      [System.Environment]::SetEnvironmentVariable($envKey, $token, 'Process')
      Write-Output "Set process env var for: $domain as $envKey"
    }
  }
}

# Validate tokens per policy (if script exists)
$check = Join-Path $PSScriptRoot 'check-domain-tokens.ps1'
if (Test-Path $check) {
  try {
    & $check -ConfigPath $ConfigPath
  } catch {
    Write-Error 'Domain token validation failed. Ensure tokens are set or persisted.'
    throw
  }
}

Write-Output 'Bootstrap auth completed.'
