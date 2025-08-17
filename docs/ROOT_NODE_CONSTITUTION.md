# Root Node Constitution

- Identity (PA ID): TODO
- Domain: TODO
- Scope: TODO
- Orchestration Strategy: semantic routing with safe fallbacks
- Recursion Guardrails: depth=3, fanout=5, budget=$50, timeouts per intent
- SLOs: define per intent; aggregate at Root Node
- Policy: Entra ID, RBAC, data boundary = confidential by default
- Telemetry: OpenTelemetry for traces/metrics/logs; Azure Monitor ingestion
- Change Management: versioned zippits; canary and rollback rules
