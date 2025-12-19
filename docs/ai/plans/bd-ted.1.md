# Plan: bd-ted.1 — Harness: integrate Beads with task scaffolding

Status: APPROVED
Track: I (QA harness + contract tests)
Owner: michael
Task Type: infra

Depends on (Beads):
- none

Requires (capabilities):
- cap:beads-installed
- cap:worktree-enabled
- cap:docs-ai-templates

Provides (capabilities):
- cap:beads-scaffold-ready
- cap:ready-queue-scaffold

Touches (exclusive paths):
- scripts/ai/start_task.sh
- scripts/ai/start_ready.sh
- scripts/ai/new_task.sh
- docs/ai/templates/PLAN.template.md
- docs/ai/templates/REPORT.template.md
- docs/ai/templates/REVIEW.correctness.template.md
- docs/ai/templates/REVIEW.security.template.md
- docs/ai/templates/MERGE_PACKET.template.md
- docs/ai/plans/bd-ted.1.md
- docs/ai/reports/bd-ted.1.md
- docs/ai/reviews/bd-ted.1.correctness.md
- docs/ai/reviews/bd-ted.1.security.md
- docs/ai/merges/bd-ted.1.md
- docs/ai/prove/bd-ted.1.patch

## Founder Lens (Musk 1–5)
### 1) Requirements less dumb
- Problem statement (evidence-based): Scaffolding must read Beads tasks and create standardized artifacts without manual setup; otherwise the harness can’t scale.
- Success criteria: `scripts/ai/start_task.sh` auto-pulls Beads title/depends, and `scripts/ai/start_ready.sh` can scaffold from `bd ready` without blockers.
- Non-goals (explicit): No product behavior changes; no new product code.

### 2) Delete
- What can we delete/avoid? Avoid new orchestration layers or UIs; rely on minimal shell scripts.
- What is the smallest version that works? Two scripts: `start_task.sh` (single task) and `start_ready.sh` (queue scaffold).

### 3) Simplify
- Simplest design that meets the contract: Beads lookup + template copy + worktree creation, nothing more.

### 4) Accelerate cycle time
- Tight loop / fast test command(s): `scripts/ai/start_ready.sh --phase scaffold -n 1 --dry-run`.

### 5) Automate last
- Deferred automation (if any): Full pipeline orchestration (plan→implement→review) is a separate task.

## Plan (≤ 6 steps)
1. Verify `start_task.sh` pulls Beads title/dependencies and refuses blocked tasks.
2. Verify `start_ready.sh` uses `bd ready` and can scaffold in dry-run mode.
3. Ensure templates are referenced correctly (MERGE_PACKET) and artifacts are created for this task.
4. Update bd-ted.1 artifacts (plan/report/reviews/merge) to document behavior and evidence.
5. Capture RED/GREEN evidence in the report (failure on blocked task, success on dry-run).
6. Prepare merge packet summarizing harness-only scope and rollback.

## Files (allowlist)
- scripts/ai/start_task.sh
- scripts/ai/start_ready.sh
- scripts/ai/new_task.sh
- docs/ai/templates/PLAN.template.md
- docs/ai/templates/REPORT.template.md
- docs/ai/templates/REVIEW.correctness.template.md
- docs/ai/templates/REVIEW.security.template.md
- docs/ai/templates/MERGE_PACKET.template.md
- docs/ai/plans/bd-ted.1.md
- docs/ai/reports/bd-ted.1.md
- docs/ai/reviews/bd-ted.1.correctness.md
- docs/ai/reviews/bd-ted.1.security.md
- docs/ai/merges/bd-ted.1.md
- docs/ai/prove/bd-ted.1.patch

## Spec + Contracts (must cite)
- Contract source: docs/spec/Interface-Pack.md
- Contract checklist: docs/testing/Contract-Test-Checklist.md
- Spec sections referenced:
  - Interface-Pack §0 (Compatibility rules)
- Checklist IDs targeted:
  - N/A (harness task)

## Tests (RED → GREEN → PROVE)
Targeted test command(s):
- scripts/ai/start_task.sh bd-c7t.4
- scripts/ai/start_ready.sh --phase scaffold -n 1 --dry-run

RED requirement:
- Test must fail on base (before fix). Provide evidence in docs/ai/reports/bd-ted.1.md.

PROVE requirement:
- Provide docs/ai/prove/bd-ted.1.patch that breaks the fixed behavior and makes the targeted tests fail.

## Security Preflight (required)
- Inputs: Beads task IDs, local filesystem paths, environment variables.
- Outputs: Local worktrees and docs/ai artifacts.
- Secrets/PII risk: None expected; avoid including any credentials or tokens.
- Unsafe defaults: Avoid daemon/worktree cross-branch writes; prefer `--no-daemon`.

## Rollback Plan
- How to revert safely: Revert changes to scripts/ai/start_task.sh and scripts/ai/start_ready.sh.
