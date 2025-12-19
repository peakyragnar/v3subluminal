# Correctness Review: bd-c7t.1 — Track I: contract harness skeleton

Verdict: PASS

## Scope + Allowlist
- Plan file: docs/ai/plans/bd-c7t.1.md
- Files changed (from diff):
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
- Files allowlisted (from plan): go.mod; pkg/testharness/**; docs/ai/reports/bd-c7t.1.md; docs/ai/prove/bd-c7t.1.patch
- Allowlist compliance: yes (all non-doc changes are allowlisted; docs/ai/* is exempted by gate)

## Spec/Test Mapping Audit
- Interface Pack sections cited and relevant: yes (JSONL §1.1; envelope helper §1.3; max line size §1.10)
- Checklist IDs cited and implemented: partial
  - EVT-001 (JSONL single-line events): yes (ParseJSONL + tests)
  - EVT-002 (required envelope fields): helper implemented + tested (no emission yet, per plan)
- Goldens handled correctly (if applicable): n/a (no golden fixtures yet)

## Evidence Audit (Report)
- RED evidence present and meaningful: yes (tests compiled and failed for intended missing behavior)
- GREEN evidence present: yes (`go test ./pkg/testharness -count=1` passes)
- PROVE evidence present and meaningful: yes (patch breaks echo behavior; tests fail; revert passes)

## Findings (actionable only)
No blocking findings.

Resolved in follow-up fix:
- MCP stdio/io-boundary is now exercised via `FakeMCPServer.RunStdio(ctx, r, w)` + `MCPClientDriver` using `io.Reader`/`io.Writer`, with tests wired through `io.Pipe()` (encode → wire → decode).
- JSONL max-size test comment now matches `MaxLineSize` (1 MiB).

## Minimal Fix Plan
n/a
