<#
.SYNOPSIS
Optionally verifies artifacts/SHA256SUMS.txt.asc if present.

.DESCRIPTION
If gpg is present and artifacts/SHA256SUMS.txt.asc exists, verifies the detached
signature. Public key must be present in the keyring or provided via GPG_PUBLIC_KEY
(ascii-armored or base64). Exits with an error on signature failure; otherwise logs
success. If preconditions are missing, logs a warning and exits without failure.

.EXAMPLE
./tools/verify-signature.ps1
#>
[CmdletBinding()]
param(
  [string] $ArtifactsDir = (Join-Path (Split-Path -Parent $PSScriptRoot) 'artifacts')
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$asc = Join-Path $ArtifactsDir 'SHA256SUMS.txt.asc'
$checksums = Join-Path $ArtifactsDir 'SHA256SUMS.txt'
if (-not (Test-Path $checksums)) { Write-Warning 'No aggregated checksums found. Skipping signature verification.'; return }
if (-not (Test-Path $asc)) { Write-Warning 'No signature file found. Skipping signature verification.'; return }
$gpg = Get-Command gpg -ErrorAction SilentlyContinue
if (-not $gpg) { Write-Warning 'gpg not found on PATH. Skipping signature verification.'; return }

if ($env:GPG_PUBLIC_KEY) {
  $gnupgHome = New-Item -ItemType Directory -Force -Path (Join-Path $ArtifactsDir '.gnupg-verify')
  $env:GNUPGHOME = $gnupgHome.FullName
  $pubFile = Join-Path $gnupgHome.FullName 'public.key'
  try {
    $decoded = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String($env:GPG_PUBLIC_KEY))
    $decoded | Out-File -FilePath $pubFile -Encoding ascii -Force
  } catch {
    $env:GPG_PUBLIC_KEY | Out-File -FilePath $pubFile -Encoding ascii -Force
  }
  & $gpg.Path --batch --yes --import $pubFile
}

Push-Location $ArtifactsDir
try {
  & $gpg.Path --verify 'SHA256SUMS.txt.asc' 'SHA256SUMS.txt'
  if ($LASTEXITCODE -ne 0) { throw 'Signature verification failed.' }
  Write-Output 'Signature verification passed.'
} finally {
  Pop-Location
}
