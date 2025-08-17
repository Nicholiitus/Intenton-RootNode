<#
.SYNOPSIS
Packages each intent module into a .zippit, generates a SHA256 sidecar, and writes an artifacts index.

.DESCRIPTION
Finds all module manifests under modules/, archives each module directory into artifacts/, computes a
SHA256 checksum per artifact, and emits artifacts/manifest.json with metadata for downstream verification.
Supports -WhatIf/-Confirm for safe previews.

.PARAMETER ModulesRoot
Root path to search for modules (default: repo modules/).

.PARAMETER ArtifactsDir
Output directory for packaged artifacts (default: repo artifacts/).

.EXAMPLE
./tools/pack.ps1

.EXAMPLE
./tools/pack.ps1 -WhatIf
#>
[CmdletBinding(SupportsShouldProcess=$true, ConfirmImpact='Low')]
param(
  [string] $ModulesRoot = (Join-Path (Split-Path -Parent $PSScriptRoot) "modules"),
  [string] $ArtifactsDir = (Join-Path (Split-Path -Parent $PSScriptRoot) "artifacts")
)
$ErrorActionPreference = "Stop"
Set-StrictMode -Version Latest
if ($PSCmdlet.ShouldProcess($ArtifactsDir, 'Ensure artifacts directory')) {
  New-Item -ItemType Directory -Force -Path $ArtifactsDir | Out-Null
}

$manifests = Get-ChildItem -Path $ModulesRoot -Recurse -Filter "manifest.json"
# index of artifacts for integrity
$index = @()
${aggregateSums} = @()
${buildMeta} = @{
  timestamp = (Get-Date -Format o)
  builder   = $env:USERNAME
  commit    = ''
}
try {
  $git = Get-Command git -ErrorAction Stop
  $commit = (& $git.Path rev-parse HEAD) 2>$null
  if ($LASTEXITCODE -eq 0 -and $commit) { ${buildMeta}.commit = $commit.Trim() }
} catch {
  Write-Verbose 'git not available or commit hash could not be determined.'
}
foreach ($f in $manifests) {
  $json = Get-Content $f.FullName -Raw | ConvertFrom-Json
  $moduleDir = Split-Path -Parent $f.FullName
  $slug = if ($json.slug) { $json.slug } else { ($json.name -replace "^intent:", "") -replace "\.", "-" }
  $artifact = Join-Path $ArtifactsDir ("intent-" + $slug + "-" + $json.version + ".zippit")
  if (Test-Path $artifact) {
    if ($PSCmdlet.ShouldProcess($artifact, 'Remove existing artifact')) { Remove-Item $artifact -Force }
  }
  if ($PSCmdlet.ShouldProcess($artifact, "Create artifact for $slug")) {
    $files = Get-ChildItem -Path $moduleDir -Recurse -File | Sort-Object FullName | Select-Object -ExpandProperty FullName
    Compress-Archive -Path $files -DestinationPath $artifact -Force
  }
  
  # compute checksum and add to index only if artifact exists (handles -WhatIf)
  if (Test-Path $artifact) {
      try {
        $hash = Get-FileHash -Path $artifact -Algorithm SHA256
      } catch {
        Write-Warning "Failed to compute SHA256 for ${artifact}: $($_.Exception.Message)"
      }
    $checksumPath = "$artifact.sha256"
    $line = "{0}  {1}" -f $hash.Hash, ([System.IO.Path]::GetFileName($artifact))
    if ($PSCmdlet.ShouldProcess($checksumPath, 'Write checksum')) {
      $line | Out-File -FilePath $checksumPath -Encoding ascii -Force
    }
    $aggregateSums += $line
    # add to index
    $index += [pscustomobject]@{
      name     = $json.name
      slug     = $slug
      version  = $json.version
      file     = [System.IO.Path]::GetFileName($artifact)
      size     = (Get-Item $artifact).Length
      sha256   = $hash.Hash
    }
    Write-Output "Packaged $artifact"
  } else {
    Write-Output "Skipped packaging (artifact not created): $artifact"
  }
}

# write index manifest
$indexPath = Join-Path $ArtifactsDir 'manifest.json'
if ($PSCmdlet.ShouldProcess($indexPath, 'Write artifacts manifest')) {
  $index | ConvertTo-Json -Depth 4 | Out-File -FilePath $indexPath -Encoding utf8 -Force
}
${buildPath} = Join-Path $ArtifactsDir 'build.json'
if ($PSCmdlet.ShouldProcess($buildPath, 'Write build metadata')) {
  ${buildMeta} | ConvertTo-Json -Depth 4 | Out-File -FilePath $buildPath -Encoding utf8 -Force
}

# write aggregated checksums
$sumsPath = Join-Path $ArtifactsDir 'SHA256SUMS.txt'
if ($PSCmdlet.ShouldProcess($sumsPath, 'Write aggregated checksums')) {
  ($aggregateSums | Sort-Object) | Out-File -FilePath $sumsPath -Encoding ascii -Force
}
