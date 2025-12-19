# Merge Packet: bd-ted.3 — Harness: add CI workflow for ai_gate

## Decision
- Plan status: APPROVED (Codex)
- Correctness review verdict: PASS
- Security review verdict: PASS
- Integrator recommendation: RECOMMEND_MERGE (adds CI harness gate)
- Human merge approval: PENDING | APPROVED | REJECTED (Michael)

## Links (required)
- Plan: docs/ai/plans/bd-ted.3.md
- Report (RED/GREEN/PROVE evidence): docs/ai/reports/bd-ted.3.md
- Correctness review: docs/ai/reviews/bd-ted.3.correctness.md
- Security review: docs/ai/reviews/bd-ted.3.security.md
- Prove patch: docs/ai/prove/bd-ted.3.patch

## Scope
- Branch: ai/bd-ted.3
- Worktree: worktrees/bd-ted.3
- Track: I (QA harness + contract tests)
- Dependencies (Beads): none
- Touches (exclusive paths): .github/workflows/ai_gate.yml, docs/ai/*
- Files changed:
  - .github/workflows/ai_gate.yml
  - docs/ai/plans/bd-ted.3.md
  - docs/ai/reports/bd-ted.3.md
  - docs/ai/reviews/bd-ted.3.correctness.md
  - docs/ai/reviews/bd-ted.3.security.md
  - docs/ai/merges/bd-ted.3.md
  - docs/ai/prove/bd-ted.3.patch

## CI / Gates
- Commands run:
  - scripts/ci/ai_gate.sh --task bd-ted.3 --strict
- Result: NOT_RUN
- Artifacts/logs: docs/ai/reports/bd-ted.3.md

## Risk + Rollback
- Risk level: low
- Rollback steps: remove .github/workflows/ai_gate.yml.
