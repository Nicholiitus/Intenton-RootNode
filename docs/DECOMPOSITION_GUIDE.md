# Decomposition Guide (Atomic Intents)

Use this loop for every component:

1. Purpose & outcomes
2. Capabilities (3–7)
3. Candidate intents (verb.noun)
4. Contract per intent (inputs/outputs, pre/post, effects, SLOs, policy, telemetry, failure modes)
5. Atomicity check (single success criterion, bounded side effects, testable, idempotent/compensate)
6. Boundary choice (cohesion, diverging SLO/policy/ownership cadence)
7. Register in Root Node; scaffold module; add tests and telemetry

Stop criteria: each intent is independent, testable with a small fixture, and has clear SLO/policy.
