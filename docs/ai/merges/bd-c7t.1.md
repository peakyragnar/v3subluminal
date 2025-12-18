# Merge Packet: bd-c7t.1 — Track I: contract harness skeleton

## Decision
- Plan status: APPROVED (Codex)
- Correctness review verdict: NEEDS_CHANGES
- Security review verdict: PASS
- Integrator recommendation: BLOCK (missing stdio/process boundary for MCP round-trip; see correctness review)
- Human merge approval: PENDING (Michael)

## Links (required)
- Plan: docs/ai/plans/bd-c7t.1.md
- Report (RED/GREEN/PROVE evidence): docs/ai/reports/bd-c7t.1.md
- Correctness review: docs/ai/reviews/bd-c7t.1.correctness.md
- Security review: docs/ai/reviews/bd-c7t.1.security.md
- Prove patch: docs/ai/prove/bd-c7t.1.patch

## Scope
- Branch: ai/bd-c7t.1
- Worktree: worktrees/bd-c7t.1
- Track: I (contract tests / harness)
- Files changed:
  - go.mod
  - pkg/testharness/doc.go
  - pkg/testharness/envelope.go
  - pkg/testharness/envelope_test.go
  - pkg/testharness/jsonl.go
  - pkg/testharness/jsonl_test.go
  - pkg/testharness/mcp_client.go
  - pkg/testharness/mcp_server.go
  - pkg/testharness/mcp_test.go
  - docs/ai/reports/bd-c7t.1.md
  - docs/ai/prove/bd-c7t.1.patch
  - docs/ai/reviews/bd-c7t.1.correctness.md
  - docs/ai/reviews/bd-c7t.1.security.md
  - docs/ai/merges/bd-c7t.1.md

## CI / Gates
- Commands run:
  - `go test ./pkg/testharness -count=1`
  - `go test ./... -count=1`
- Result: PASS
- Artifacts/logs: docs/ai/reports/bd-c7t.1.md

Notes:
- `scripts/ci/ai_gate.sh --base master` currently errors on macOS `awk` (reserved word `in`); fix in harness task before relying on it in CI.

## Risk + Rollback
- Risk level: low (test-only harness code)
- Rollback steps: revert the task branch commits; no stateful data/migrations.
