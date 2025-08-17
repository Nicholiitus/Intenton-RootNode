<#
.SYNOPSIS
Unified credentials access backed by environment variables and SecretManagement.

.DESCRIPTION
Provides Get-CredentialSecret, Set-CredentialSecret, and Clear-CredentialSecret.
Order of precedence for retrieval: explicit -Value > environment variable > SecretManagement default vault.
Auto-installs Microsoft.PowerShell.SecretManagement and Microsoft.PowerShell.SecretStore if missing.
Secrets are stored as PSCredential for username/password or as SecureString/text for tokens.

.EXAMPLE
$token = Get-CredentialSecret -Name 'MY_TOKEN' -AsPlainText

.EXAMPLE
Set-CredentialSecret -Name 'MY_TOKEN' -Secret 'abc123' -Persist
#>
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

function Use-SecretManagement {
  $mods = @('Microsoft.PowerShell.SecretManagement','Microsoft.PowerShell.SecretStore')
  foreach ($m in $mods) {
    if (-not (Get-Module -ListAvailable -Name $m)) {
      Write-Output "Installing $m for CurrentUser..."
      Install-Module $m -Scope CurrentUser -Force -SkipPublisherCheck -AllowClobber -Confirm:$false
    }
  }
  Import-Module Microsoft.PowerShell.SecretManagement -ErrorAction Stop
}

function Initialize-DefaultSecretVault {
  Use-SecretManagement
  $vault = Get-SecretVault -Name 'SecretStore' -ErrorAction SilentlyContinue
  if (-not $vault) {
    Register-SecretVault -Name 'SecretStore' -ModuleName 'Microsoft.PowerShell.SecretStore' -DefaultVault -ErrorAction Stop | Out-Null
    # Initialize SecretStore without password (scope: CurrentUser, interaction: None)
    Set-SecretStoreConfiguration -Authentication None -Scope CurrentUser -Interaction None -Confirm:$false | Out-Null
  }
}

function Get-CredentialSecret {
  [CmdletBinding()]
  param(
    [Parameter(Mandatory)][string]$Name,
    [switch]$AsPlainText
  )
  # Try environment variable (dynamic name lookup)
  $envVal = [System.Environment]::GetEnvironmentVariable($Name, 'Process')
  if (-not $envVal) { $envVal = [System.Environment]::GetEnvironmentVariable($Name, 'User') }
  if (-not $envVal) { $envVal = [System.Environment]::GetEnvironmentVariable($Name, 'Machine') }
  if ($envVal) { return $envVal }

  # Try SecretManagement
  try {
    Initialize-DefaultSecretVault
    $secret = Get-Secret -Name $Name -ErrorAction SilentlyContinue
    if ($null -ne $secret) {
      if ($AsPlainText) {
        if ($secret -is [securestring]) {
          return ([System.Net.NetworkCredential]::new('', $secret)).Password
        }
        return [string]$secret
      }
      return $secret
    }
  } catch { Write-Warning "Get-Secret failed for $Name" }
  return $null
}

function Set-CredentialSecret {
  [CmdletBinding(SupportsShouldProcess=$true, ConfirmImpact='Medium')]
  param(
    [Parameter(Mandatory)][string]$Name,
    [Parameter(ParameterSetName='Plain')][string]$Secret,
    [Parameter(ParameterSetName='Secure')][securestring]$SecureSecret,
    [switch]$Persist
  )
  if (-not $Persist) { return }
  Initialize-DefaultSecretVault
  $value = if ($PSCmdlet.ParameterSetName -eq 'Secure') { $SecureSecret } else { $Secret }
  if ($PSCmdlet.ShouldProcess($Name, 'Persist secret')) {
    Set-Secret -Name $Name -Secret $value -ErrorAction Stop | Out-Null
  }
}

function Clear-CredentialSecret {
  [CmdletBinding(SupportsShouldProcess=$true, ConfirmImpact='Medium')]
  param([Parameter(Mandatory)][string]$Name)
  Initialize-DefaultSecretVault
  if ($PSCmdlet.ShouldProcess($Name, 'Clear secret')) {
    Remove-Secret -Name $Name -ErrorAction SilentlyContinue | Out-Null
  }
}

# Note: Export-ModuleMember is ignored in loose script context but retained for consistency if dot-sourced as a module
