<#
.SYNOPSIS
Unified auth login helpers using device/browser flows for common providers.

.DESCRIPTION
Provides Login-Azure, Login-GitHub, Login-GCP, Login-AWS wrappers that prefer device/browser auth.
If CLIs are not installed, functions warn and return without failing pipeline.
#>
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

function Connect-Azure {
  [CmdletBinding()]
  param([string]$TenantId,[string]$SubscriptionId)
  $az = Get-Command az -ErrorAction SilentlyContinue
  if (-not $az) { Write-Warning 'Azure CLI (az) not found.'; return }
  & $az.Path login --use-device-code | Out-Null
  if ($SubscriptionId) { & $az.Path account set --subscription $SubscriptionId | Out-Null }
  if ($TenantId) { & $az.Path account tenant set --tenant $TenantId | Out-Null }
}

function Connect-GitHub {
  [CmdletBinding()]
  param()
  $gh = Get-Command gh -ErrorAction SilentlyContinue
  if (-not $gh) { Write-Warning 'GitHub CLI (gh) not found.'; return }
  & $gh.Path auth login --web --git-protocol https --hostname github.com | Out-Null
}

function Connect-GCP {
  [CmdletBinding()]
  param([string]$ProjectId)
  $gcloud = Get-Command gcloud -ErrorAction SilentlyContinue
  if (-not $gcloud) { Write-Warning 'Google Cloud CLI (gcloud) not found.'; return }
  & $gcloud.Path auth login --brief --activate --format none | Out-Null
  if ($ProjectId) { & $gcloud.Path config set project $ProjectId | Out-Null }
}

function Connect-AWS {
  [CmdletBinding()]
  param([string]$ProfileName)
  $aws = Get-Command aws -ErrorAction SilentlyContinue
  if (-not $aws) { Write-Warning 'AWS CLI (aws) not found.'; return }
  if ($ProfileName) { $env:AWS_PROFILE = $ProfileName }
  & $aws.Path sso login | Out-Null
}

Export-ModuleMember -Function Connect-Azure,Connect-GitHub,Connect-GCP,Connect-AWS
