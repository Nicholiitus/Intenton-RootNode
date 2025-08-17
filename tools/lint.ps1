param(
  [string] $Path = (Split-Path -Parent $PSScriptRoot)
)
$ErrorActionPreference = 'Stop'
if (-not (Get-Module -ListAvailable -Name PSScriptAnalyzer)) {
  Write-Output 'PSScriptAnalyzer not found. Installing locally...'
  Install-Module PSScriptAnalyzer -Scope CurrentUser -Force -SkipPublisherCheck
}
$results = Invoke-ScriptAnalyzer -Path $Path -Recurse -Severity @('Warning','Error') -Settings @{ Rules = @{ PSUseApprovedVerbs = @{ Severity = 'Warning' } } }
if ($results) {
  foreach ($r in $results) {
    Write-Output ("{0} {1} {2}:{3} - {4}" -f $r.Severity, $r.RuleName, $r.ScriptName, $r.Line, $r.Message)
  }
  $counts = $results | Group-Object Severity | ForEach-Object { "{0} = {1}" -f $_.Name, $_.Count }
  Write-Output ("{0} rule violations found. Severity distribution: {1}" -f $results.Count, ($counts -join ', '))
} else {
  Write-Output 'No lint issues found.'
}
