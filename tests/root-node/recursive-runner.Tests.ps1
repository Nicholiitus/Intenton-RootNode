Import-Module Pester
$ErrorActionPreference = 'Stop'

Describe 'run-recursive.ps1' {
  BeforeAll {
    $repo = Resolve-Path (Join-Path $PSScriptRoot '..' '..')
    $modules = Join-Path $repo 'modules'
    # Create two tiny modules and a plan
    $parent = 'intent:test.parent'
    $child = 'intent:test.child'
    & (Join-Path $repo 'tools' 'scaffold-intents.ps1') -Intents $parent,$child | Out-Null

    # Provide simple executors that pass along payload changes
    $parentSlug = ($parent -replace '^intent:', '') -replace '\.', '-'
    $childSlug = ($child -replace '^intent:', '') -replace '\.', '-'
    $parentExec = Join-Path $modules $parentSlug 'src' 'execute.ps1'
    $childExec = Join-Path $modules $childSlug 'src' 'execute.ps1'
    @'
param([object]$Payload)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
@{ output = @{ from='parent'; data=$Payload } }
'@ | Out-File -FilePath $parentExec -Encoding utf8 -Force
    @'
param([object]$Payload)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
@{ output = @{ from='child'; got=$Payload } }
'@ | Out-File -FilePath $childExec -Encoding utf8 -Force

    $plan = @{ version = '0.1.0'; plans = @(@{ parent = $parent; children = @($child) }) } | ConvertTo-Json -Depth 6
    $planPath = Join-Path $repo 'tests' 'root-node' 'temp.plan.json'
    $plan | Out-File -FilePath $planPath -Encoding utf8 -Force

    Set-Variable -Name testRepo -Value $repo -Scope Script
    Set-Variable -Name testPlan -Value $planPath -Scope Script
    Set-Variable -Name testModules -Value $modules -Scope Script
    Set-Variable -Name parentIntent -Value $parent -Scope Script
  }

  It 'executes parent then child and propagates payload' {
    $runner = Join-Path $testRepo 'root-node' 'run-recursive.ps1'
    $payload = @{ x = 1 }
    $json = & $runner -Intent $parentIntent -Payload $payload -PlanPath $testPlan -ModulesRoot $testModules
    $obj = $json | ConvertFrom-Json
    $obj.name | Should -Be $parentIntent
    $obj.children.Count | Should -Be 1
    $obj.children[0].output.from | Should -Be 'child'
    $obj.children[0].output.got.from | Should -Be 'parent'
  }
}
