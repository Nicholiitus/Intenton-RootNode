<#
.SYNOPSIS
Generates a lightweight CycloneDX SBOM from artifacts/manifest.json.

.DESCRIPTION
Reads artifacts/manifest.json (produced by pack.ps1) and emits a minimal
CycloneDX 1.5 JSON SBOM listing each packaged artifact as a component with
its name, version, and sha-256 hash. Intended for local/dev use; CI/release
may also generate an additional full SBOM via a dedicated action.

.PARAMETER ArtifactsDir
The directory containing artifacts and manifest.json (default: repo artifacts/).

.EXAMPLE
./tools/generate-sbom.ps1
#>
[CmdletBinding()]
param(
  [string] $ArtifactsDir = (Join-Path (Split-Path -Parent $PSScriptRoot) 'artifacts')
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$manifestPath = Join-Path $ArtifactsDir 'manifest.json'
if (-not (Test-Path $manifestPath)) { throw "Artifacts index not found: $manifestPath. Run pack.ps1 first." }
$index = Get-Content $manifestPath -Raw | ConvertFrom-Json

$now = (Get-Date).ToUniversalTime().ToString('o')
$bom = [ordered]@{
  bomFormat   = 'CycloneDX'
  specVersion = '1.5'
  serialNumber = ('urn:uuid:' + [guid]::NewGuid().ToString())
  version     = 1
  metadata    = @{ timestamp = $now }
  components  = @()
}

foreach ($item in $index) {
  $bom.components += [ordered]@{
    type    = 'file'
    name    = $item.file
    group   = 'intent'
    version = $item.version
    purl    = $null
    hashes  = @(@{ alg = 'SHA-256'; content = $item.sha256 })
  }
}

$outPath = Join-Path $ArtifactsDir 'sbom.cdx.json'
$bom | ConvertTo-Json -Depth 8 | Out-File -FilePath $outPath -Encoding utf8 -Force
Write-Output "SBOM generated: $outPath (components=$($bom.components.Count))"
