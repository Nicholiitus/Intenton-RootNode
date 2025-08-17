# Unified Microsoft Components (Mapping)

This repo aligns recursive agent modules to modern Microsoft components:

- Identity & Access: Microsoft Entra ID, RBAC, workload identities
- Deployment: Azure Resource Manager/Bicep; optional Azure Arc for hybrid
- Policy & Governance: Azure Policy (deny/append/audit), tagging baselines, Purview for data
- Observability: OpenTelemetry -> Azure Monitor (App Insights/Logs), optional Prometheus/Grafana
- CI/CD: GitHub Actions; SBOM/signing to be added; canary + rollback strategies
- Data & Memory: Azure AI Search (vector), Cosmos DB (graph/NoSQL), Azure PostgreSQL (pgvector)
- Runtime options: Azure Functions, AKS, Container Apps depending on module needs

Each `modules/<slug>` can declare bindings to these components via its manifest and `ops/` blueprints.
