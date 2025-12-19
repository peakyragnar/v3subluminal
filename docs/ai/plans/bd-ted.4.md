# Plan: bd-ted.4 — Harness: orchestrate plan→implement→review pipeline

Status: APPROVED
Track: I (QA harness + contract tests)
Owner: michael
Task Type: infra

Depends on (Beads):
- none

Requires (capabilities):
- cap:codex-runner
- cap:claude-launch

Provides (capabilities):
- cap:orchestrator-script

Touches (exclusive paths):
- scripts/ai/orchestrate.sh
- flow.md
- docs/agent/Implementation-Plan.md
- docs/ai/plans/bd-ted.4.md
- docs/ai/reports/bd-ted.4.md
- docs/ai/reviews/bd-ted.4.correctness.md
- docs/ai/reviews/bd-ted.4.security.md
- docs/ai/merges/bd-ted.4.md
- docs/ai/prove/bd-ted.4.patch

## Founder Lens (Musk 1–5)
### 1) Requirements less dumb
- Problem statement (evidence-based): Running plan→implement→review is still manual; we need a single entrypoint.
- Success criteria: A script can run Codex plan/review/merge and launch Claude implementers with safe defaults.
- Non-goals (explicit): Full auto-merge or CI gating.

### 2) Delete
- What can we delete/avoid? Avoid complex schedulers; keep to one script.
- What is the smallest version that works? Orchestrator wrapper around start_task.sh + run_codex.sh.

### 3) Simplify
- Simplest design that meets the contract: Subcommands/phase flag with dry-run support.

### 4) Accelerate cycle time
- Tight loop / fast test command(s): scripts/ai/orchestrate.sh <TASK_ID> --phase plan --dry-run

### 5) Automate last
- Deferred automation (if any): Parallel queue runner and status UI.

## Plan (≤ 6 steps)
1. Add scripts/ai/orchestrate.sh to wrap start_task + run_codex.
2. Support phases (plan/implement/review/merge) and dry-run output.
3. Document new entrypoint in flow.md and Implementation-Plan.md.
4. Capture RED/GREEN evidence and provide a prove patch.

## Files (allowlist)
- scripts/ai/orchestrate.sh
- flow.md
- docs/agent/Implementation-Plan.md
- docs/ai/plans/bd-ted.4.md
- docs/ai/reports/bd-ted.4.md
- docs/ai/reviews/bd-ted.4.correctness.md
- docs/ai/reviews/bd-ted.4.security.md
- docs/ai/merges/bd-ted.4.md
- docs/ai/prove/bd-ted.4.patch

## Spec + Contracts (must cite)
- Contract source: docs/spec/Interface-Pack.md
- Contract checklist: docs/testing/Contract-Test-Checklist.md
- Spec sections referenced:
  - Interface-Pack §0 (Compatibility rules)
- Checklist IDs targeted:
  - N/A (harness task)

## Tests (RED → GREEN → PROVE)
Targeted test command(s):
- scripts/ai/orchestrate.sh <TASK_ID> --phase plan --dry-run

RED requirement:
- Demonstrate usage error on missing TASK_ID.

PROVE requirement:
- Provide docs/ai/prove/bd-ted.4.patch that breaks the orchestrator command.

## Security Preflight (required)
- Inputs: Task IDs, local files, env vars.
- Outputs: Shell commands executed locally.
- Secrets/PII risk: None.
- Unsafe defaults: Keep default permission mode explicit.

## Rollback Plan
- How to revert safely: Remove scripts/ai/orchestrate.sh and doc references.
