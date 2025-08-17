<#
.SYNOPSIS
Unified credentials access backed by environment variables and SecretManagement.
#>
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

function Enable-SecretManagement {
  $mods = @('Microsoft.PowerShell.SecretManagement','Microsoft.PowerShell.SecretStore')
  foreach ($m in $mods) {
    if (-not (Get-Module -ListAvailable -Name $m)) {
      Write-Output "Installing $m for CurrentUser..."
      Install-Module $m -Scope CurrentUser -Force -SkipPublisherCheck -AllowClobber -Confirm:$false
    }
  }
  Import-Module Microsoft.PowerShell.SecretManagement -ErrorAction Stop
}

function Register-DefaultSecretVault {
  Enable-SecretManagement
  $vault = Get-SecretVault -Name 'SecretStore' -ErrorAction SilentlyContinue
  if (-not $vault) {
    Register-SecretVault -Name 'SecretStore' -ModuleName 'Microsoft.PowerShell.SecretStore' -DefaultVault -ErrorAction Stop | Out-Null
    Set-SecretStoreConfiguration -Authentication None -Scope CurrentUser -Interaction None -Confirm:$false | Out-Null
  }
}

function Get-CredentialSecret {
  [CmdletBinding()]
  param(
    [Parameter(Mandatory)][string]$Name,
    [switch]$AsPlainText
  )
  $envVal = [System.Environment]::GetEnvironmentVariable($Name, 'Process')
  if (-not $envVal) { $envVal = [System.Environment]::GetEnvironmentVariable($Name, 'User') }
  if (-not $envVal) { $envVal = [System.Environment]::GetEnvironmentVariable($Name, 'Machine') }
  if ($envVal) {
    if ($AsPlainText) { return $envVal }
    # Prefer returning plain string for env-backed secrets when secure form is not strictly required
    return $envVal
  }
  try {
    Register-DefaultSecretVault
    $secret = Get-Secret -Name $Name -ErrorAction SilentlyContinue
    if ($null -ne $secret) {
      if ($AsPlainText) {
        if ($secret -is [securestring]) { return ([System.Net.NetworkCredential]::new('', $secret)).Password }
        return [string]$secret
      }
      return $secret
    }
  } catch { Write-Warning "Get-CredentialSecret failed" }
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
  Register-DefaultSecretVault
  $value = if ($PSCmdlet.ParameterSetName -eq 'Secure') { $SecureSecret } else { $Secret }
  if ($PSCmdlet.ShouldProcess($Name, 'Persist secret')) {
    try {
      Set-Secret -Name $Name -Secret $value -ErrorAction Stop | Out-Null
    } catch { Write-Error ("Failed to persist secret: {0}" -f $Name) }
  }
}

function Clear-CredentialSecret {
  [CmdletBinding()]
  param([Parameter(Mandatory)][string]$Name)
  Register-DefaultSecretVault
  Remove-Secret -Name $Name -ErrorAction SilentlyContinue | Out-Null
}

Export-ModuleMember -Function Get-CredentialSecret,Set-CredentialSecret,Clear-CredentialSecret

function Get-DomainToken {
  <#
  .SYNOPSIS
  Retrieves a token for a given domain using a naming convention.

  .DESCRIPTION
  Converts a domain (e.g., api.example.com) to an environment variable key
  like API_EXAMPLE_COM_TOKEN and returns the value if present, else attempts
  to fetch a SecretManagement key with the same name. Returns null if not found.

  .PARAMETER Domain
  The domain name (host) to retrieve a token for.

  .EXAMPLE
  Get-DomainToken -Domain 'api.example.com'
  #>
  [CmdletBinding()]
  param([Parameter(Mandatory)][string]$Domain)
  $key = ($Domain -replace '[^A-Za-z0-9]+','_').ToUpper() + '_TOKEN'
  # try env
  $val = [System.Environment]::GetEnvironmentVariable($key, 'Process')
  if (-not $val) { $val = [System.Environment]::GetEnvironmentVariable($key, 'User') }
  if (-not $val) { $val = [System.Environment]::GetEnvironmentVariable($key, 'Machine') }
  if ($val) { return $val }
  # try secret store
  try {
    Register-DefaultSecretVault
    $s = Get-Secret -Name $key -ErrorAction SilentlyContinue
    if ($s) {
  if ($s -is [securestring]) { return ([System.Net.NetworkCredential]::new('', $s)).Password }
      return [string]$s
    }
  } catch { Write-Warning "Get-DomainToken secret store lookup failed" }
  return $null
}

Export-ModuleMember -Function Get-DomainToken -ErrorAction SilentlyContinue
