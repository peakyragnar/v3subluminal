# Correctness Review: bd-c7t.1 — Track I: contract harness skeleton

Verdict: NEEDS_CHANGES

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
1) Missing stdio/process boundary for MCP round-trip (plan deviation)
   - Plan requires a “fake MCP stdio server” and a “client driver … spawn the server process … send a request … read a response”.
   - Implementation uses in-process calls (`MCPClientDriver.Call` directly invokes `FakeMCPServer.HandleRequest`) and does not exercise:
     - JSON encoding/decoding on the wire
     - line framing / stdio semantics
     - subprocess lifecycle
   - Impact: This does not provide the declared capabilities `cap:fake_mcp_server_stdio` / `cap:mcp_client_driver_stdio`, and it will miss a class of contract failures that only show up across stdio boundaries.

2) Minor: misleading comment in JSONL max-size test
   - `pkg/testharness/jsonl_test.go` mentions “smaller limit (64 KiB)” but `MaxLineSize` is 1 MiB.

## Minimal Fix Plan
1. Refactor MCP harness to actually communicate over an io boundary:
   - Add `RunFakeMCPServerStdio(ctx, r, w)` (or similar) that reads newline-delimited JSON-RPC requests and writes JSON-RPC responses.
   - Update `MCPClientDriver` to use io pipes (or `os/exec` with stdin/stdout) instead of direct method calls.
2. Update `pkg/testharness/mcp_test.go` to validate a true stdio round-trip (encode request → server → decode response).
3. Keep existing behavior/shape for tools/list + tools/call echo tool so PROVE remains meaningful.
