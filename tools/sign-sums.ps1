<#
.SYNOPSIS
Optionally signs artifacts/SHA256SUMS.txt with GPG if keys are provided.

.DESCRIPTION
If GPG is available and the environment variables GPG_PRIVATE_KEY and GPG_PASSPHRASE
are set, this script imports the private key into a temporary GNUPGHOME and produces
artifacts/SHA256SUMS.txt.asc (armored, detached signature). Otherwise it warns and exits.

.EXAMPLE
./tools/sign-sums.ps1
#>
[CmdletBinding()]
param(
  [string] $ArtifactsDir = (Join-Path (Split-Path -Parent $PSScriptRoot) 'artifacts')
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$checksums = Join-Path $ArtifactsDir 'SHA256SUMS.txt'
if (-not (Test-Path $checksums)) { throw "Aggregated checksums not found: $checksums. Run pack.ps1 first." }

$gpg = Get-Command gpg -ErrorAction SilentlyContinue
if (-not $gpg) { Write-Warning 'gpg not found on PATH. Skipping signing.'; return }
if (-not $env:GPG_PRIVATE_KEY -or -not $env:GPG_PASSPHRASE) { Write-Warning 'GPG_PRIVATE_KEY/PASSPHRASE not provided. Skipping signing.'; return }

$gnupgHome = New-Item -ItemType Directory -Force -Path (Join-Path $ArtifactsDir '.gnupg-temp')
$env:GNUPGHOME = $gnupgHome.FullName
$keyFile = Join-Path $gnupgHome.FullName 'private.key'
# Write the private key content; supports either base64-encoded or ASCII-armored text
try {
  $decoded = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String($env:GPG_PRIVATE_KEY))
  $decoded | Out-File -FilePath $keyFile -Encoding ascii -Force
} catch {
  # Assume plain ASCII-armored key
  $env:GPG_PRIVATE_KEY | Out-File -FilePath $keyFile -Encoding ascii -Force
}

& $gpg.Path --batch --yes --pinentry-mode loopback --passphrase $env:GPG_PASSPHRASE --import $keyFile
if ($LASTEXITCODE -ne 0) { throw 'Failed to import GPG private key.' }

Push-Location $ArtifactsDir
try {
  & $gpg.Path --batch --yes --pinentry-mode loopback --passphrase $env:GPG_PASSPHRASE -a -b -o 'SHA256SUMS.txt.asc' 'SHA256SUMS.txt'
  if ($LASTEXITCODE -ne 0) { throw 'Failed to create detached signature.' }
  Write-Output ("Signature created: {0}" -f (Join-Path $ArtifactsDir 'SHA256SUMS.txt.asc'))
} finally {
  Pop-Location
}
