# Report: <TASK_ID> — <TITLE>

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
- docs/ai/prove/<TASK_ID>.patch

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

