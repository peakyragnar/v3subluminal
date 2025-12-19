# Plan: bd-ted.5 — Harness: status + queue visibility

Status: APPROVED
Track: I (QA harness + contract tests)
Owner: michael
Task Type: infra

Depends on (Beads):
- none

Requires (capabilities):
- cap:beads-installed
- cap:python-available

Provides (capabilities):
- cap:harness-status

Touches (exclusive paths):
- scripts/ai/status.sh
- flow.md
- docs/agent/Implementation-Plan.md
- docs/ai/plans/bd-ted.5.md
- docs/ai/reports/bd-ted.5.md
- docs/ai/reviews/bd-ted.5.correctness.md
- docs/ai/reviews/bd-ted.5.security.md
- docs/ai/merges/bd-ted.5.md
- docs/ai/prove/bd-ted.5.patch

## Founder Lens (Musk 1–5)
### 1) Requirements less dumb
- Problem statement (evidence-based): Operators need a quick view of queue readiness and artifact completeness.
- Success criteria: One command prints ready queue and artifact status per task.
- Non-goals (explicit): Full dashboard UI.

### 2) Delete
- What can we delete/avoid? Avoid external dependencies or dashboards.
- What is the smallest version that works? Shell script summarizing Beads + artifact presence.

### 3) Simplify
- Simplest design that meets the contract: `bd list --json` + file existence checks.

### 4) Accelerate cycle time
- Tight loop / fast test command(s): scripts/ai/status.sh

### 5) Automate last
- Deferred automation (if any): Rich UI can be added later.

## Plan (≤ 6 steps)
1. Add scripts/ai/status.sh to report ready queue + artifact completeness.
2. Default Beads calls to --no-daemon in worktrees.
3. Update flow.md and Implementation-Plan.md to reference status command.
4. Capture RED/GREEN evidence and provide a prove patch.

## Files (allowlist)
- scripts/ai/status.sh
- flow.md
- docs/agent/Implementation-Plan.md
- docs/ai/plans/bd-ted.5.md
- docs/ai/reports/bd-ted.5.md
- docs/ai/reviews/bd-ted.5.correctness.md
- docs/ai/reviews/bd-ted.5.security.md
- docs/ai/merges/bd-ted.5.md
- docs/ai/prove/bd-ted.5.patch

## Spec + Contracts (must cite)
- Contract source: docs/spec/Interface-Pack.md
- Contract checklist: docs/testing/Contract-Test-Checklist.md
- Spec sections referenced:
  - Interface-Pack §0 (Compatibility rules)
- Checklist IDs targeted:
  - N/A (harness task)

## Tests (RED → GREEN → PROVE)
Targeted test command(s):
- scripts/ai/status.sh

RED requirement:
- Demonstrate usage error on missing command or invalid args.

PROVE requirement:
- Provide docs/ai/prove/bd-ted.5.patch that breaks the status script.

## Security Preflight (required)
- Inputs: Beads JSON, local filesystem.
- Outputs: Console status only.
- Secrets/PII risk: None.
- Unsafe defaults: Avoid daemon/worktree risk (prefer --no-daemon).

## Rollback Plan
- How to revert safely: Remove scripts/ai/status.sh and doc references.
