Set-StrictMode -Version Latest
Import-Module Pester -ErrorAction Stop

Describe 'validate-manifest.ps1' {
  It 'runs without error on current repo' {
    { & (Join-Path $PSScriptRoot '..' 'tools' 'validate-manifest.ps1') } | Should -Not -Throw
  }
}

Describe 'pack.ps1' {
  It 'creates artifacts and checksums' {
    & (Join-Path $PSScriptRoot '..' 'tools' 'pack.ps1')
    $artifacts = Get-ChildItem -Path (Join-Path $PSScriptRoot '..' 'artifacts') -Filter '*.zippit'
    $artifacts.Count | Should -BeGreaterThan 0
    foreach ($a in $artifacts) { Test-Path "$($a.FullName).sha256" | Should -BeTrue }
  }
}

Describe 'verify-artifacts.ps1' {
  It 'validates artifact integrity' {
    { & (Join-Path $PSScriptRoot '..' 'tools' 'verify-artifacts.ps1') } | Should -Not -Throw
  }
}

Describe 'generate-sbom.ps1' {
  It 'produces CycloneDX SBOM with matching component count' {
    & (Join-Path $PSScriptRoot '..' 'tools' 'generate-sbom.ps1')
    $sbomPath = Join-Path $PSScriptRoot '..' 'artifacts' 'sbom.cdx.json'
    Test-Path $sbomPath | Should -BeTrue
    $sbom = Get-Content $sbomPath -Raw | ConvertFrom-Json
    $index = Get-Content (Join-Path $PSScriptRoot '..' 'artifacts' 'manifest.json') -Raw | ConvertFrom-Json
    $sbom.components.Count | Should -Be $index.Count
  }
}

Describe 'Auth modules' {
  It 'loads Auth module and exposes functions' {
    Import-Module (Join-Path $PSScriptRoot '..' 'tools' 'Auth' 'Auth.psm1') -Force
    (Get-Command Get-CredentialSecret) | Should -Not -BeNullOrEmpty
    (Get-Command Connect-Azure) | Should -Not -BeNullOrEmpty
  }
}
