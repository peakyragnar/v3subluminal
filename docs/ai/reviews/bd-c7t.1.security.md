# Security Review: bd-c7t.1 — Track I: contract harness skeleton

Verdict: PASS

## Threat Model (short)
- Entry points: `ParseJSONL(io.Reader)` parses untrusted JSONL; `FakeMCPServer.RunStdio(ctx, r, w)` parses untrusted newline-delimited JSON-RPC and emits JSON-RPC responses.
- Trust boundaries: io boundary (pipes/stdio framing); intended subprocess boundary is deferred (not required for this skeleton).
- Sensitive data (secrets/PII): none expected; report contains only test output.
- Worst-case failures: local DoS via oversized lines / unbounded reads; parse-time panics from unexpected types.

## Findings (ranked)
- Critical: none
- High: none
- Medium: none
- Low:
  - JSONL and MCP stdio parsing are bounded at 1 MiB via `bufio.Scanner` max token size; keep this invariant if refactoring to `bufio.Reader`.
  - If/when MCP subprocess spawning is added, ensure:
    - no shell invocation (use `exec.Command` directly)
    - bounded reads/writes + context timeouts
    - no environment/secret leakage in logs

## Mitigations (minimal)
- Maintain the `MaxLineSize` cap and avoid printing env/FS contents in errors by default.

## Logging + Secrets Audit
- No secrets in logs/events/errors: yes (only deterministic test output)
- Redaction/truncation behavior matches contract: n/a (no logging subsystem yet)
