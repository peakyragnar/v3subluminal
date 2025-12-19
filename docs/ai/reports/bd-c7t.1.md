# Report: bd-c7t.1 — Track I: contract harness skeleton

## Summary
- What changed: Created contract test harness with fake MCP stdio server, client driver, JSONL event sink, and envelope validation helper. Implemented true stdio round-trip via io.Pipe to exercise JSON encoding/decoding and line framing across the wire.
- Why: To provide deterministic, local contract tests for compliance with docs/spec/Interface-Pack.md. Enables parallel agents to prove compliance without network dependencies.

## Files Changed
- `go.mod` - Go module initialization
- `pkg/testharness/doc.go` - Package documentation
- `pkg/testharness/jsonl.go` - JSONL parser with single-line enforcement (§1.1)
- `pkg/testharness/jsonl_test.go` - JSONL parsing tests
- `pkg/testharness/mcp_server.go` - Fake MCP stdio server with RunStdio() for true stdio loop (tools/list, tools/call)
- `pkg/testharness/mcp_client.go` - MCP client driver using io.Reader/io.Writer for stdio communication
- `pkg/testharness/mcp_test.go` - MCP round-trip tests using io.Pipe for true stdio boundary
- `pkg/testharness/envelope.go` - Envelope validation helper (§1.3)
- `pkg/testharness/envelope_test.go` - Envelope validation tests
- `docs/ai/prove/bd-c7t.1.patch` - PROVE patch

## Evidence: RED → GREEN → PROVE (required)

### RED (must fail before the fix)
Command:
```bash
go test ./pkg/testharness -count=1
```

Exit code: 1

Output:
```text
--- FAIL: TestValidateEnvelope_MissingField (0.00s)
    --- FAIL: TestValidateEnvelope_MissingField/missing_v (0.00s)
        envelope_test.go:84: expected error for missing v, got nil
    --- FAIL: TestValidateEnvelope_MissingField/missing_type (0.00s)
        envelope_test.go:84: expected error for missing type, got nil
    --- FAIL: TestValidateEnvelope_MissingField/missing_source.shim_id (0.00s)
        envelope_test.go:84: expected error for missing source.shim_id, got nil
--- FAIL: TestValidateEnvelope_InvalidTimestamp (0.00s)
    envelope_test.go:105: expected error for invalid timestamp, got nil
--- FAIL: TestMakeEnvelope_CreatesValid (0.00s)
    envelope_test.go:121: expected type run_start, got <nil>
    envelope_test.go:127: ts should be string
--- FAIL: TestJSONL_SingleLineValid (0.00s)
    jsonl_test.go:19: expected 2 events, got 0
--- FAIL: TestJSONL_MultiLineReject (0.00s)
    jsonl_test.go:40: expected error for multi-line JSON, got nil
--- FAIL: TestJSONL_EmptyLinesIgnored (0.00s)
    jsonl_test.go:58: expected 2 events (empty lines skipped), got 0
--- FAIL: TestJSONL_MaxLineSizeEnforced (0.00s)
    jsonl_test.go:70: expected error for oversized line, got nil
--- FAIL: TestMCP_ToolsList (0.00s)
    mcp_test.go:25: expected result to be map, got <nil>
--- FAIL: TestMCP_ToolsCall_Echo (0.00s)
    mcp_test.go:81: expected result to be map, got <nil>
--- FAIL: TestMCP_ToolsCall_UnknownTool (0.00s)
    mcp_test.go:128: expected error for unknown tool, got nil
--- FAIL: TestMCP_InvalidMethod (0.00s)
    mcp_test.go:146: expected error for invalid method, got nil
FAIL
FAIL	github.com/subluminal/subluminal/pkg/testharness	0.006s
FAIL
```

### GREEN (must pass after the fix)
Command:
```bash
go test ./pkg/testharness -count=1
```

Exit code: 0

Output:
```text
ok  	github.com/subluminal/subluminal/pkg/testharness	0.006s
```

### PROVE (negative control: intentionally break behavior, tests must fail)
What I broke (must target the intended behavior, not an unrelated panic):
- Broke the MCP echo tool handler to ignore the message argument and return "Echo: broken" instead of "Echo: " + message. This violates the deterministic echo contract that tests rely on.

Prove patch file:
- docs/ai/prove/bd-c7t.1.patch

Command:
```bash
go test ./pkg/testharness -count=1
```

Exit code: 1

Output:
```text
--- FAIL: TestMCP_ToolsCall_Echo (0.00s)
    mcp_test.go:105: expected echo response to contain 'hello', got: Echo: broken
FAIL
FAIL	github.com/subluminal/subluminal/pkg/testharness	0.006s
FAIL
```

After reverting the break:
```text
ok  	github.com/subluminal/subluminal/pkg/testharness	0.008s
```
Exit code: 0

## Notes
- Flakiness/determinism: All tests are deterministic. No network, no randomness in assertions.
- Anything surprising: The JSONL multi-line detection test passes even when isMultiLineJSONFragment is disabled because the JSON parser itself rejects incomplete JSON fragments. This is defense in depth.

## Contract Coverage
- EVT-001 (JSONL single-line events §1.1): Tested via TestJSONL_MultiLineReject
- EVT-002 (required envelope fields §1.3): Tested via TestValidateEnvelope_* tests (validation helper only)
- MCP stdio round-trip: Tested via TestMCP_ToolsList, TestMCP_ToolsCall_Echo

---

## Correctness Review Fix: stdio boundary implementation

### Issue
Correctness review (docs/ai/reviews/bd-c7t.1.correctness.md) identified that the original implementation used in-process method calls instead of true stdio round-trip. This did not exercise:
- JSON encoding/decoding on the wire
- Line framing / stdio semantics

### Fix Applied
1. Added `FakeMCPServer.RunStdio(ctx, r, w)` that reads newline-delimited JSON-RPC from `io.Reader` and writes responses to `io.Writer`
2. Refactored `MCPClientDriver` to use `io.Reader`/`io.Writer` instead of direct server reference
3. Updated all MCP tests to use `io.Pipe()` pairs connecting client to server
4. Fixed misleading comment in jsonl_test.go (mentioned 64 KiB, but MaxLineSize is 1 MiB)

### Evidence: GREEN after fix
Command:
```bash
go test ./pkg/testharness -count=1
```

Exit code: 0

Output:
```text
ok  	github.com/subluminal/subluminal/pkg/testharness	0.008s
```

### Evidence: PROVE still works
Command:
```bash
git apply docs/ai/prove/bd-c7t.1.patch && go test ./pkg/testharness -count=1 -run TestMCP_ToolsCall_Echo
```

Exit code: 1

Output:
```text
--- FAIL: TestMCP_ToolsCall_Echo (0.00s)
    mcp_test.go:139: expected echo response to contain 'hello', got: Echo: broken
FAIL
FAIL	github.com/subluminal/subluminal/pkg/testharness	0.006s
FAIL
```

After reverting:
```text
ok  	github.com/subluminal/subluminal/pkg/testharness	0.008s
```
Exit code: 0

