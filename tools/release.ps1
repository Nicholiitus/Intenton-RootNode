<#!
.SYNOPSIS
Orchestrates a production release: optional version bump, validate, test, package, verify, SBOM, and changelog.

.DESCRIPTION
Runs the full pipeline with guardrails. Use -WhatIf to preview changes. Designed for local and CI usage.

.PARAMETER Part
Optional semver part to bump across module manifests: major|minor|patch. If omitted, no version bump occurs.

.EXAMPLE
./tools/release.ps1 -Part patch
#>
[CmdletBinding(SupportsShouldProcess=$true, ConfirmImpact='Medium')]
param(
  [ValidateSet('major','minor','patch')][string]$Part,
  [switch]$Auth,
  [switch]$SkipBump,
  [switch]$Publish,
  [string]$Tag,
  [switch]$Draft,
  [switch]$Prerelease
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$root = Split-Path -Parent $PSScriptRoot

if ($Part -and -not $SkipBump) {
  & (Join-Path $PSScriptRoot 'bump-version.ps1') -Part $Part
}

# Validate and test (best-effort AJV locally, strict in CI)
& (Join-Path $root 'tools' 'validate-manifest.ps1')
& (Join-Path $root 'tools' 'test-all.ps1')

# Package and verify
& (Join-Path $root 'tools' 'pack.ps1')
& (Join-Path $root 'tools' 'verify-artifacts.ps1')
& (Join-Path $root 'tools' 'generate-sbom.ps1')

# Generate/update changelog (best effort)
& (Join-Path $root 'tools' 'generate-changelog.ps1')

if ($Publish) {
  & (Join-Path $root 'tools' 'publish.ps1') -Tag $Tag -Draft:$Draft -Prerelease:$Prerelease
}

Write-Output 'Release complete. Artifacts, checksums, and SBOM are in artifacts/.'
