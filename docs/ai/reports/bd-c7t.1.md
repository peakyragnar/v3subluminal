# Report: bd-c7t.1 — Track I: contract harness skeleton

## Summary
- What changed:
- Why:

## Files Changed
- <path>

## Evidence: RED → GREEN → PROVE (required)

### RED (must fail before the fix)
Command:
```bash
<command>
```

Exit code: <non-zero>

Output:
```text
<paste full failing output>
```

### GREEN (must pass after the fix)
Command:
```bash
<command>
```

Exit code: 0

Output:
```text
<paste full passing output>
```

### PROVE (negative control: intentionally break behavior, tests must fail)
What I broke (must target the intended behavior, not an unrelated panic):
- <explain>

Prove patch file:
- docs/ai/prove/bd-c7t.1.patch

Command:
```bash
<command>
```

Exit code: <non-zero>

Output:
```text
<paste full failing output>
```

## Notes
- Flakiness/determinism:
- Anything surprising:

