# Merge Packet: bd-ted.1 — Harness: integrate Beads with task scaffolding

## Decision
- Plan status: APPROVED (Codex)
- Correctness review verdict: PASS
- Security review verdict: PASS
- Integrator recommendation: RECOMMEND_MERGE (harness-only script hardening + docs)
- Human merge approval: PENDING | APPROVED | REJECTED (Michael)

## Links (required)
- Plan: docs/ai/plans/bd-ted.1.md
- Report (RED/GREEN/PROVE evidence): docs/ai/reports/bd-ted.1.md
- Correctness review: docs/ai/reviews/bd-ted.1.correctness.md
- Security review: docs/ai/reviews/bd-ted.1.security.md
- Prove patch: docs/ai/prove/bd-ted.1.patch

## Scope
- Branch: ai/bd-ted.1
- Worktree: worktrees/bd-ted.1
- Track: I (QA harness + contract tests)
- Dependencies (Beads): none
- Touches (exclusive paths): scripts/ai/start_task.sh, scripts/ai/start_ready.sh, docs/ai/templates/*, docs/ai/plans/bd-ted.1.md
- Files changed:
  - scripts/ai/start_task.sh
  - scripts/ai/start_ready.sh
  - docs/ai/plans/bd-ted.1.md
  - docs/ai/reports/bd-ted.1.md
  - docs/ai/reviews/bd-ted.1.correctness.md
  - docs/ai/reviews/bd-ted.1.security.md
  - docs/ai/merges/bd-ted.1.md
  - docs/ai/prove/bd-ted.1.patch

## CI / Gates
- Commands run:
  - scripts/ai/start_task.sh bd-c7t.4 (expected failure)
  - scripts/ai/start_ready.sh --phase scaffold -n 1 --dry-run
- Result: NOT_RUN
- Artifacts/logs: docs/ai/reports/bd-ted.1.md

## Risk + Rollback
- Risk level: low
- Rollback steps: revert changes to scripts/ai/start_task.sh and scripts/ai/start_ready.sh.
