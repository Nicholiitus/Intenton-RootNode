# Contributing

Thanks for your interest in contributing!

## Prerequisites

- PowerShell 7.2+
- Windows (local) or GitHub Actions (CI)

## Workflow

- Fork and branch from main.
- Use Conventional Commits (feat:, fix:, docs:, chore:, etc.).
- Run `./tools/lint.ps1` and `./accelerate.ps1 -NoPack` locally before pushing.
- Open a PR; CI must pass.

## Code Style

- Prefer `Set-StrictMode -Version Latest` and `CmdletBinding(SupportsShouldProcess)`.
- Avoid `Write-Host`; use `Write-Output`/`Write-Information`.

## Security

- Do not commit secrets. Report vulnerabilities via SECURITY.md.
