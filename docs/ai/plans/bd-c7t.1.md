# Plan: bd-c7t.1 — Track I: contract harness skeleton

Status: APPROVED
Track: I (contract tests / harness)
Owner: Michael
Task Type: code

Requires (capabilities):
- cap:docs_canonical

Provides (capabilities):
- cap:go_module
- cap:contract_harness_skeleton
- cap:fake_mcp_server_stdio
- cap:mcp_client_driver_stdio
- cap:event_sink_jsonl

## Founder Lens (Musk 1–5)
### 1) Requirements less dumb
- Problem statement (evidence-based): We need a deterministic, local contract-test harness so parallel agents can prove compliance with docs/spec/Interface-Pack.md instead of “it seems right”.
- Success criteria:
  - `go test ./...` runs locally without network.
  - We can spin up a fake MCP stdio tool server and round-trip a JSON-RPC tools/call using a driver.
  - We can parse JSONL event streams and (at minimum) detect invalid multi-line events; optional envelope validation helper exists for downstream contract tests.
- Non-goals (explicit):
  - No shim implementation (Track A1).
  - No policy engine (Track B+).
  - No ledger ingestion/UI.
  - No full MCP spec coverage beyond what contract tests need.

### 2) Delete
- What can we delete/avoid?
- What is the smallest version that works?
  - Avoid implementing “real” tools; a single echo tool is enough.
  - Avoid concurrency/stress features; this is a skeleton to unblock later contract tests.

### 3) Simplify
- Simplest design that meets the contract:
  - Implement a tiny stdio JSON-RPC loop for the fake MCP server with:
    - tools/list
    - tools/call (one deterministic tool)
  - Implement a client driver that can:
    - spawn the server process
    - send a request
    - read a response
  - Implement an event sink that parses JSONL into `map[string]any` (or a minimal struct), with an explicit “single-line JSON” constraint.

### 4) Accelerate cycle time
- Tight loop / fast test command(s):
  - `go test ./pkg/testharness -run Test -count=1`

### 5) Automate last
- Deferred automation (if any):
  - CI enforcement of RED-only commit + PROVE patch application (later harness hardening).

## Plan (≤ 6 steps)
1. Initialize a Go module (no external deps) and add `pkg/testharness` package skeleton.
2. RED: add failing unit tests for (a) MCP server round-trip and (b) JSONL single-line parsing (tests compile but fail for intended reasons).
3. GREEN: implement the minimal fake MCP stdio server + client driver + event sink until tests pass.
4. PROVE: add `docs/ai/prove/bd-c7t.1.patch` that breaks JSONL parsing or MCP round-trip and demonstrate tests fail, then revert.
5. Update `docs/ai/reports/bd-c7t.1.md` with full command outputs for RED/GREEN/PROVE (exit codes included).
6. Keep changes within allowlist; if new paths are needed, update this plan and re-approve.

## Files (allowlist)
- `go.mod`
- `go.sum` (only if needed)
- `pkg/testharness/**`
- `test/contract/**` (skeleton only; no full contract suite yet)
- `docs/ai/reports/bd-c7t.1.md`
- `docs/ai/prove/bd-c7t.1.patch`

## Spec + Contracts (must cite)
- Contract source: docs/spec/Interface-Pack.md
- Contract checklist: docs/testing/Contract-Test-Checklist.md
- Spec sections referenced:
  - Interface-Pack §1.1 (JSONL single-line events)
  - Interface-Pack §1.3 (common envelope fields) (validation helper only; emission tested later)
- Checklist IDs targeted:
  - EVT-001 (JSONL single-line events)
  - EVT-002 (required envelope fields) (helper only)

## Tests (RED → GREEN → PROVE)
Targeted test command(s):
- `go test ./pkg/testharness -count=1`

RED requirement:
- Test must fail on base (before fix). Provide evidence in docs/ai/reports/bd-c7t.1.md.

PROVE requirement:
- Provide docs/ai/prove/bd-c7t.1.patch that breaks the fixed behavior and makes the targeted tests fail.

## Security Preflight (required)
- Inputs: untrusted JSON-RPC and JSONL from local processes (stdio).
- Outputs: parsed events in-memory for tests; test logs.
- Secrets/PII risk: none expected; ensure harness never prints environment variables or file contents by default.
- Unsafe defaults: avoid unbounded reads; set explicit max line size for JSONL parsing (aligned with Interface Pack inspect limits later).

## Rollback Plan
- How to revert safely:
  - `git revert` the task branch commits; no migrations/stateful data.
