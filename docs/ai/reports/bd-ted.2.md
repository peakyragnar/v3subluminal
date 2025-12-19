# Report: bd-ted.2 — Harness: add Claude subagents (.claude/agents)

## Summary
- What changed: Claude subagents already exist in master (`.claude/agents/Implementer.md`, `.claude/agents/Fixer.md`).
- Why: Provide stable Implementer/Fixer roles aligned to AGENTS.md/CLAUDE.md.

## Files Changed
- docs/ai/plans/bd-ted.2.md
- docs/ai/reports/bd-ted.2.md
- docs/ai/reviews/bd-ted.2.correctness.md
- docs/ai/reviews/bd-ted.2.security.md
- docs/ai/merges/bd-ted.2.md
- docs/ai/prove/bd-ted.2.patch

## Evidence: RED → GREEN → PROVE (required)

### RED (must fail before the fix)
Command:
```bash
N/A (subagent files already present on base branch; see commit 8ab06fc)
```

Exit code: N/A

Output:
```text
N/A
```

### GREEN (must pass after the fix)
Command:
```bash
ls .claude/agents
```

Exit code: 0

Output:
```text
Fixer.md
Implementer.md
```

### PROVE (negative control: intentionally break behavior, tests must fail)
What I broke (must target the intended behavior, not an unrelated panic):
- N/A (no runtime behavior)

Prove patch file:
- docs/ai/prove/bd-ted.2.patch

Command:
```bash
N/A
```

Exit code: N/A

Output:
```text
N/A
```

## Notes
- Flakiness/determinism: N/A
- Anything surprising: N/A
