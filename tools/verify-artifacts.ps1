[CmdletBinding()]
param(
  [string] $ArtifactsDir = (Join-Path (Split-Path -Parent $PSScriptRoot) "artifacts"),
  [string] $ManifestFile = (Join-Path (Join-Path (Split-Path -Parent $PSScriptRoot) "artifacts") 'manifest.json')
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

if (-not (Test-Path $ArtifactsDir)) { throw "Artifacts directory not found: $ArtifactsDir" }
if (-not (Test-Path $ManifestFile)) { throw "Artifacts manifest not found: $ManifestFile" }

$manifest = Get-Content -Path $ManifestFile -Raw | ConvertFrom-Json
if (-not $manifest) { throw "Artifacts manifest is empty or invalid JSON: $ManifestFile" }

$errors = @()
foreach ($item in $manifest) {
  $filePath = Join-Path $ArtifactsDir $item.file
  if (-not (Test-Path $filePath)) {
    $errors += "Missing artifact: $($item.file)"
    continue
  }
  $hash = Get-FileHash -Path $filePath -Algorithm SHA256
  if ($hash.Hash -ne $item.sha256) {
    $errors += "Checksum mismatch: $($item.file) expected=$($item.sha256) actual=$($hash.Hash)"
  }
  $shaSidecar = "$filePath.sha256"
  if (Test-Path $shaSidecar) {
    $line = Get-Content -Path $shaSidecar -Raw
    $parts = $line -split '\s+'
    if ($parts[0] -ne $hash.Hash) {
      $errors += "Sidecar checksum mismatch: $($item.file) sidecar=$($parts[0]) actual=$($hash.Hash)"
    }
  } else {
    $errors += "Missing checksum sidecar: $($item.file).sha256"
  }
}

if ($errors.Count -gt 0) {
  Write-Error "Artifact verification failed:" 
  $errors | ForEach-Object { Write-Error " - $_" }
  throw "Artifact verification failed with $($errors.Count) issue(s)."
}

Write-Output "All artifacts verified successfully ($($manifest.Count) items)."

# Optional: verify aggregated checksums file if present
$sumsPath = Join-Path $ArtifactsDir 'SHA256SUMS.txt'
if (Test-Path $sumsPath) {
  $sums = Get-Content -Path $sumsPath
  $missing = @()
  foreach ($line in $sums) {
    if (-not $line) { continue }
    $parts = $line -split '\s+'
    if ($parts.Count -lt 2) { continue }
    $expected = $parts[0]
    $file = $parts[-1]
    $path = Join-Path $ArtifactsDir $file
    if (-not (Test-Path $path)) { $missing += $file; continue }
    $got = (Get-FileHash -Path $path -Algorithm SHA256).Hash
  if ($got -ne $expected) { throw "Aggregated checksum mismatch for ${file}: expected=$expected actual=$got" }
  }
  if ($missing.Count -gt 0) { throw "Aggregated checksums reference missing files: $($missing -join ', ')" }
  Write-Output 'Aggregated checksums verified.'
}
