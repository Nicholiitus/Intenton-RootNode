<#
.SYNOPSIS
Installs and runs PSScriptAnalyzer across the repository.

.DESCRIPTION
Ensures PSScriptAnalyzer is available for CurrentUser, then analyzes .ps1/.psm1 files
excluding common artifact and third-party folders. Fails (exit 1) on Errors.
#>
[CmdletBinding(SupportsShouldProcess=$true, ConfirmImpact='Low')]
param(
  [string]$Path = (Split-Path -Parent $PSScriptRoot),
  [string[]]$Exclude = @('artifacts','node_modules','templates','schemas','tests','.git','.github')
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

function Install-PSScriptAnalyzerIfNeeded {
  [CmdletBinding(SupportsShouldProcess=$true)]
  param()
  if (-not (Get-Module -ListAvailable -Name PSScriptAnalyzer)) {
    if ($PSCmdlet.ShouldProcess('PSScriptAnalyzer', 'Install-Module (CurrentUser)')) {
      Install-Module PSScriptAnalyzer -Scope CurrentUser -Force -SkipPublisherCheck -Confirm:$false
    }
  }
  Import-Module PSScriptAnalyzer -ErrorAction Stop
}

Install-PSScriptAnalyzerIfNeeded

# Build include/exclude filters
$excludeSet = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
$Exclude | ForEach-Object { if ($_ -and $_.Trim()) { [void]$excludeSet.Add($_) } }

function Test-IsExcluded([string]$fullPath) {
  foreach ($ex in $excludeSet) {
    if ($fullPath -match "\\$([regex]::Escape($ex))(\\|$)" -or $fullPath -match "(^|\\)$([regex]::Escape($ex))(\\|$)") { return $true }
  }
  return $false
}

$files = @(Get-ChildItem -Path $Path -Recurse -File -Filter *.ps1) + @(Get-ChildItem -Path $Path -Recurse -File -Filter *.psm1)
$files = $files | Where-Object { -not (Test-IsExcluded $_.FullName) }

if ($files.Count -eq 0) {
  Write-Output 'No PowerShell files found to analyze.'
  return
}

Write-Output ("Analyzing {0} PowerShell files…" -f $files.Count)
$all = @()
foreach ($f in $files) {
  try {
    $r = Invoke-ScriptAnalyzer -Path $f.FullName -Severity Error,Warning -Verbose:$false
    if ($r) { $all += $r }
  } catch {
    Write-Warning ("Analyzer failed on {0}: {1}" -f $f.FullName, $_.Exception.Message)
    # Treat as error
    $all += [pscustomobject]@{ RuleName='AnalyzerFailure'; Severity='Error'; ScriptName=$f.FullName; Message=$_.Exception.Message }
  }
}

if ($all.Count -gt 0) {
  $errors = @($all | Where-Object { $_.Severity -eq 'Error' })
  $warnings = @($all | Where-Object { $_.Severity -eq 'Warning' })
  Write-Output ("PSScriptAnalyzer: {0} error(s), {1} warning(s)" -f $errors.Count, $warnings.Count)
  if ($errors.Count -gt 0) { exit 1 }
}

Write-Output 'PSScriptAnalyzer completed without errors.'
