# Intenton Root Node (Unified Microsoft Components)

A recursive, modular system of agentic intents. Each atomic intent lives as its own module ("zippit" artifact)
with contract, policy, and telemetry.

Key components (Microsoft-aligned):
- Root Node: orchestrates recursion, routing, and guardrails
- Agentic modules: leverage Semantic Kernel / AutoGen patterns (pluggable)
- Ops on Azure: Bicep/ARM blueprints, Azure Policy, Azure Monitor, OpenTelemetry
- CI/CD: GitHub Actions (Windows), artifact packaging (zippit)

Quick start
1) Run bootstrap
   pwsh -NoProfile -ExecutionPolicy Bypass -File .\\init.ps1
2) Re-run accelerator to add new intents or rebuild
   pwsh -File .\\accelerate.ps1 -Intents @("intent:new.example")
   
   Optional: install AJV locally and validate JSON before committing
   pwsh -File .\\tools\\install-ajv.ps1
   npm run validate:manifests
   npm run validate:plan
3) Run an intent recursively (depth-first) using the Root Node
   pwsh -File .\\accelerate.ps1 -RunRecursive -RootIntent "intent:agent.orchestrate" -Payload @{ demo = 'true' }

4) Ship a release (local)

    - Bump patch/minor/major and build artifacts:
       pwsh -File .\\tools\\release.ps1 -Part patch

    - Optional publish (requires GitHub CLI 'gh' and a git repo). If unavailable, a manual instructions file is written:
       pwsh -File .\\tools\\release.ps1 -Publish

Notes

- JSON Schema validation via AJV runs locally best-effort and is enforced in CI.
- CHANGELOG generation requires a git repository with conventional commits; a placeholder is kept otherwise.

Structure

- root-node/registry.json: Root Node metadata and discovered intents
- root-node/run-recursive.ps1: Depth-first recursive executor for intents
- modules/\<slug\>/: one folder per atomic intent
- tools/: scaffold, validate, test, pack
- artifacts/: built .zippit artifacts
- ops/azure/: infra & governance placeholders
- docs/: architecture and runbooks
