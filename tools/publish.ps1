<#
.SYNOPSIS
Publishes release artifacts to a GitHub Release when gh is available, otherwise writes upload instructions.

.DESCRIPTION
Reads artifacts/manifest.json to determine a release version tag. If GitHub CLI (gh) is installed and the
current directory is a git repository with a remote, creates a release and uploads all artifacts (.zippit and .sha256).
If gh is not available, writes artifacts/RELEASE_UPLOAD_INSTRUCTIONS.txt with exact commands to run.

.PARAMETER ArtifactsDir
Directory containing packaged artifacts and manifest.json (default: artifacts/)

.PARAMETER Tag
Optional explicit tag name. If omitted, the script derives a tag from artifacts manifest (e.g., v0.1.2).

.PARAMETER Title
Optional release title. Defaults to "Root Node <Tag>".

.PARAMETER Draft
Create a draft release (default: $false).

.PARAMETER Prerelease
Mark as prerelease (default: $false).

.EXAMPLE
./tools/publish.ps1 -Draft
#>
[CmdletBinding(SupportsShouldProcess=$true, ConfirmImpact='Medium')]
param(
  [string]$ArtifactsDir = (Join-Path (Split-Path -Parent $PSScriptRoot) 'artifacts'),
  [string]$Tag,
  [string]$Title,
  [switch]$Draft,
  [switch]$Prerelease
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

if (-not (Test-Path $ArtifactsDir)) { throw "Artifacts directory not found: $ArtifactsDir" }
$manifestPath = Join-Path $ArtifactsDir 'manifest.json'
if (-not (Test-Path $manifestPath)) { throw "Artifacts manifest not found: $manifestPath" }
$items = Get-Content $manifestPath -Raw | ConvertFrom-Json

function Get-HighestSemVer([object[]]$list) {
  $versions = @($list | ForEach-Object { $_.version } | Sort-Object {[Version]$_} -Descending -Unique)
  if ($versions.Length -gt 0) { return $versions[0] } else { return $null }
}

if (-not $Tag) {
  $ver = Get-HighestSemVer $items
  if (-not $ver) { throw 'Could not determine version from artifacts manifest.' }
  $Tag = "v$ver"
}
if (-not $Title) { $Title = "Root Node $Tag" }

[string[]]$assets = @(
  Get-ChildItem -Path $ArtifactsDir -File |
    Where-Object { $_.Name -like '*.zippit' -or $_.Name -like '*.zippit.sha256' } |
    Select-Object -ExpandProperty FullName
)
if ($assets.Length -eq 0) { throw "No artifacts found in $ArtifactsDir" }

function Resolve-Tool([string]$name) {
  $cmd = Get-Command ("{0}.cmd" -f $name) -ErrorAction SilentlyContinue
  if ($cmd) { return $cmd.Path }
  $exe = Get-Command ("{0}.exe" -f $name) -ErrorAction SilentlyContinue
  if ($exe) { return $exe.Path }
  $any = Get-Command $name -ErrorAction SilentlyContinue
  if ($any) { return $any.Path }
  return $null
}

$ghPath = Resolve-Tool 'gh'
$repoRoot = (Split-Path -Parent $PSScriptRoot)
$isGitRepo = Test-Path (Join-Path $repoRoot '.git')

# Prepare a minimal notes file for both gh and manual instructions
$notesFile = Join-Path $ArtifactsDir "RELEASE_NOTES_${Tag}.txt"
@(
  "# $Title",
  "",
  "Artifacts:",
  ($assets | ForEach-Object { "- $(Split-Path $_ -Leaf)" })
) | Out-File -FilePath $notesFile -Encoding utf8 -Force

if ($ghPath -and $isGitRepo) {
  $ghArgs = @('release','create', $Tag)
  if ($Draft) { $ghArgs += '--draft' }
  if ($Prerelease) { $ghArgs += '--prerelease' }
  $ghArgs += @('--title', $Title)
  $ghArgs += @('--notes-file', $notesFile)
  $ghArgs += $assets

  if ($PSCmdlet.ShouldProcess("GitHub Release $Tag", 'Create/Upload')) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
  $psi.FileName = $ghPath
  $psi.Arguments = [string]::Join(' ', ($ghArgs | ForEach-Object { if ($_ -match '\s') { '"{0}"' -f $_ } else { $_ } }))
  $psi.WorkingDirectory = $repoRoot
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.UseShellExecute = $false
    $p = [System.Diagnostics.Process]::Start($psi)
    $out = $p.StandardOutput.ReadToEnd()
    $err = $p.StandardError.ReadToEnd()
    $p.WaitForExit()
    if ($out) { Write-Output $out }
    if ($p.ExitCode -ne 0) { Write-Warning "gh release failed: $err" } else { Write-Output "Published GitHub Release $Tag" }
  }
} else {
  $instructions = @()
  $instructions += "GitHub CLI not found or not a git repo. To publish manually with gh, run:"
  $cmd = "gh release create ${Tag} --title `"$Title`" --notes-file `"artifacts/RELEASE_NOTES_${Tag}.txt`" " + (($assets | ForEach-Object { '"' + (Split-Path $_ -Leaf) + '"' }) -join ' ')
  $instructions += "  $cmd"
  $instructions += ""
  $instructions += "Alternatively, upload the following assets to a release tagged ${Tag}:"
  $instructions += ($assets | ForEach-Object { "  - $(Split-Path $_ -Leaf)" })
  $file = Join-Path $ArtifactsDir 'RELEASE_UPLOAD_INSTRUCTIONS.txt'
  $instructions | Out-File -FilePath $file -Encoding utf8 -Force
  Write-Warning "gh not available or repo not initialized. Wrote: $file"
}

Write-Output ("Publish step complete for tag {0}." -f $Tag)
