# Plan: <TASK_ID> — <TITLE>

Status: DRAFT
Track: <TRACK> (see docs/policies/Engineering-Rules.md)
Owner: <HUMAN_OWNER>
Task Type: code | docs | infra

Depends on (Beads):
<BD_DEPENDS_LIST>

Requires (capabilities):
- <cap:...>

Provides (capabilities):
- <cap:...>

Touches (exclusive paths):
<TOUCHES_LIST>

## Founder Lens (Musk 1–5)
### 1) Requirements less dumb
- Problem statement (evidence-based):
- Success criteria:
- Non-goals (explicit):

### 2) Delete
- What can we delete/avoid?
- What is the smallest version that works?

### 3) Simplify
- Simplest design that meets the contract:

### 4) Accelerate cycle time
- Tight loop / fast test command(s):

### 5) Automate last
- Deferred automation (if any):

## Plan (≤ 6 steps)
1.
2.
3.
4.
5.
6.

## Files (allowlist)
- <path>

## Spec + Contracts (must cite)
- Contract source: docs/spec/Interface-Pack.md
- Contract checklist: docs/testing/Contract-Test-Checklist.md
- Spec sections referenced:
  - <Interface-Pack §...>
- Checklist IDs targeted:
  - <EVT-... / HASH-... / ...>

## Tests (RED → GREEN → PROVE)
Targeted test command(s):
- <command>

RED requirement:
- Test must fail on base (before fix). Provide evidence in docs/ai/reports/<TASK_ID>.md.

PROVE requirement:
- Provide docs/ai/prove/<TASK_ID>.patch that breaks the fixed behavior and makes the targeted tests fail.

## Security Preflight (required)
- Inputs:
- Outputs:
- Secrets/PII risk:
- Unsafe defaults:

## Rollback Plan
- How to revert safely:
