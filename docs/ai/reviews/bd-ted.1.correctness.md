# Correctness Review: bd-ted.1 — Harness: integrate Beads with task scaffolding

Verdict: PASS

## Scope + Allowlist
- Plan file: docs/ai/plans/bd-ted.1.md
- Files changed (from diff):
  - scripts/ai/start_task.sh
  - scripts/ai/start_ready.sh
  - docs/ai/plans/bd-ted.1.md
  - docs/ai/reports/bd-ted.1.md
  - docs/ai/prove/bd-ted.1.patch
- Files allowlisted (from plan): yes (all changed files are allowlisted)
- Allowlist compliance: yes

## Spec/Test Mapping Audit
- Interface Pack sections cited and relevant: yes (Interface-Pack §0 for harness-only task)
- Checklist IDs cited and implemented: yes (N/A noted)
- Goldens handled correctly (if applicable): N/A

## Evidence Audit (Report)
- RED evidence present and meaningful: yes (blocked task fails)
- GREEN evidence present: yes (dry-run scaffold succeeds)
- PROVE evidence present and meaningful: yes (forced failure via prove patch)

## Findings (actionable only)
- None.

## Minimal Fix Plan
1. N/A
