[CmdletBinding()]
param(
  [switch] $CI
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

function Use-PesterV5 {
  $minVersion = [Version]'5.0.0'
  $available = Get-Module -ListAvailable -Name Pester | Sort-Object Version -Descending | Select-Object -First 1
  if (-not $available -or $available.Version -lt $minVersion) {
    Write-Output "Installing Pester >= $minVersion for local user..."
    Install-Module Pester -Scope CurrentUser -Force -SkipPublisherCheck -AllowClobber -MinimumVersion $minVersion -Confirm:$false
  }
  Import-Module Pester -MinimumVersion $minVersion -ErrorAction Stop -Force
}

Use-PesterV5

$config = New-PesterConfiguration
$config.Run.Path = (Join-Path $PSScriptRoot '..' 'tests')
$inCI = [bool]$CI.IsPresent
$config.Output.Verbosity = if ($inCI) { 'Detailed' } else { 'Normal' }
if ($inCI) {
  $config.TestResult.Enabled = $true
  $artifactsDir = (Join-Path $PSScriptRoot '..' 'artifacts')
  if (-not (Test-Path $artifactsDir)) { New-Item -ItemType Directory -Path $artifactsDir | Out-Null }
  $config.TestResult.OutputPath = (Join-Path $artifactsDir 'pester-results.xml')
}

Invoke-Pester -Configuration $config
