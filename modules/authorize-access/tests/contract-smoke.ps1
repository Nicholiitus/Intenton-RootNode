param([string]$ModuleDir)
Write-Output "Smoke test for: $ModuleDir"
if (-not (Test-Path (Join-Path $ModuleDir 'manifest.json'))) { throw 'manifest.json missing' }
$m = Get-Content (Join-Path $ModuleDir 'manifest.json') -Raw | ConvertFrom-Json
if (-not $m.name) { throw 'manifest.name missing' }
Write-Output "OK: $($m.name)"
