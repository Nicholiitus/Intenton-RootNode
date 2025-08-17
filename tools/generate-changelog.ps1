<#
.SYNOPSIS
Generates a CHANGELOG.md using conventional commits if Node tooling is available.

.DESCRIPTION
If npx and conventional-changelog are available, generates/updates CHANGELOG.md.
If not available, creates a minimal placeholder with instructions.
#>
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$changelog = Join-Path $PSScriptRoot '..' 'CHANGELOG.md'
function Resolve-Tool([string]$name) {
  $cmd = Get-Command ("{0}.cmd" -f $name) -ErrorAction SilentlyContinue
  if ($cmd) { return $cmd.Path }
  $exe = Get-Command ("{0}.exe" -f $name) -ErrorAction SilentlyContinue
  if ($exe) { return $exe.Path }
  $any = Get-Command $name -ErrorAction SilentlyContinue
  if ($any) { return $any.Path }
  return $null
}

$npxPath = Resolve-Tool 'npx'
$npmPath = Resolve-Tool 'npm'

if (-not $npxPath -and -not $npmPath) {
  if (-not (Test-Path $changelog)) {
    @(
      '# Changelog',
      '',
      'Install Node.js and run conventional-changelog to generate release notes.',
      '',
      'Example:',
      'npx --yes conventional-changelog-cli -p conventionalcommits -i CHANGELOG.md -s'
    ) | Out-File -FilePath $changelog -Encoding utf8 -Force
  }
  Write-Warning 'Neither npx nor npm found; wrote/kept placeholder CHANGELOG.md.'
  return
}

try {
  if ($npxPath) {
    $args = @('--yes', 'conventional-changelog-cli', '-p', 'conventionalcommits', '-i', 'CHANGELOG.md', '-s')
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $file = $npxPath
    $argList = $args
    if ($npxPath.ToLower().EndsWith('.ps1')) {
      $pwsh = (Get-Command pwsh -ErrorAction SilentlyContinue).Path
      if (-not $pwsh) { $pwsh = (Get-Command powershell -ErrorAction SilentlyContinue).Path }
      if (-not $pwsh) { throw 'Neither pwsh nor powershell found to run npx.ps1' }
      $file = $pwsh
      $argList = @('-NoLogo','-NoProfile','-ExecutionPolicy','Bypass','-File', $npxPath) + $args
    }
    $psi.FileName = $file
    $psi.Arguments = [string]::Join(' ', ($argList | ForEach-Object { if ($_ -match '\s') { '"{0}"' -f $_ } else { $_ } }))
    $psi.WorkingDirectory = (Split-Path -Parent $PSScriptRoot)
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.UseShellExecute = $false
    $proc = [System.Diagnostics.Process]::Start($psi)
    $stdout = $proc.StandardOutput.ReadToEnd()
    $stderr = $proc.StandardError.ReadToEnd()
    $proc.WaitForExit()
    if ($proc.ExitCode -ne 0) { throw "conventional-changelog via npx failed: $stderr" }
    if ($stdout) { Write-Output $stdout }
  } elseif ($npmPath) {
    # Fallback: npm exec (Node 16+)
    & $npmPath 'exec' '--yes' 'conventional-changelog-cli' '--' '-p' 'conventionalcommits' '-i' 'CHANGELOG.md' '-s'
    if ($LASTEXITCODE -ne 0) { throw 'conventional-changelog via npm exec failed' }
  }
  Write-Output 'CHANGELOG.md updated.'
} catch {
  Write-Warning ("conventional-changelog failed; keeping existing or placeholder CHANGELOG.md. Details: {0}" -f $_.Exception.Message)
}
