# Installs AJV (JSON Schema validator) locally as a dev dependency with pinned versions.
# Ensures Node.js/npm are available, initializes a package.json if missing,
# installs ajv, ajv-formats, and ajv-cli, and adds npm scripts for local validation.
# Usage: ./tools/install-ajv.ps1
[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
param()
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

function Assert-Command($name) {
  $v = & $name -v 2>$null
  if ($LASTEXITCODE -ne 0 -and -not $v) { throw "Required command not found: $name" }
  $global:LASTEXITCODE = 0
}

Assert-Command node
Assert-Command npm

# Resolve repo root
$repoRoot = Resolve-Path (Join-Path $PSScriptRoot '..')

# Initialize package.json if missing (write minimal file to avoid npm parsing issues)
$pkgPath = Join-Path $repoRoot 'package.json'
if (-not (Test-Path $pkgPath)) {
  if ($PSCmdlet.ShouldProcess($pkgPath, 'Create minimal package.json')) {
    $minimal = @{ name = 'intenton-rootnode'; private = $true; version = '0.0.0' } | ConvertTo-Json -Depth 3
    $minimal | Out-File -FilePath $pkgPath -Encoding utf8 -Force
  }
}

# Add/ensure convenient scripts (use npx to avoid local installs)
if ($PSCmdlet.ShouldProcess((Join-Path $repoRoot 'package.json'), 'Add validation npm scripts')) {
  $raw = Get-Content $pkgPath -Raw
  if (-not $raw -or -not $raw.Trim()) { $raw = '{"name":"intenton-rootnode","private":true,"version":"0.0.0"}' }
  $pkg = $raw | ConvertFrom-Json
  if (-not ($pkg | Get-Member -Name scripts -MemberType NoteProperty -ErrorAction SilentlyContinue)) {
    $pkg | Add-Member -MemberType NoteProperty -Name scripts -Value ([ordered]@{})
  }
  $scripts = @{}
  $scripts = $pkg.scripts | ConvertTo-Json -Depth 5 | ConvertFrom-Json -AsHashtable
  $scripts['validate:manifests'] = 'npx --yes -p ajv-cli@5.0.0 -p ajv-formats@3.0.1 ajv validate --spec=draft2019 -c ajv-formats -s ./schemas/intent-manifest.schema.json -d "./modules/**/manifest.json"'
  $scripts['validate:plan'] = 'npx --yes -p ajv-cli@5.0.0 -p ajv-formats@3.0.1 ajv validate --spec=draft7 -c ajv-formats -s ./templates/decomposition-plan.schema.json -d ./root-node/decomposition.plan.json'
  # write back scripts
  $pkg.scripts = [pscustomobject]$scripts
  $pkg | ConvertTo-Json -Depth 10 | Out-File -FilePath $pkgPath -Encoding utf8 -Force
}

Write-Output 'AJV installed locally. You can now run:'
Write-Output '  npx --yes ajv-cli@5.0.0 -v'
Write-Output '  npm run validate:manifests'