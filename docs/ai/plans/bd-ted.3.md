# Plan: bd-ted.3 — Harness: add CI workflow for ai_gate

Status: APPROVED
Track: I (QA harness + contract tests)
Owner: michael
Task Type: infra

Depends on (Beads):
- none

Requires (capabilities):
- cap:ci-workflow
- cap:ai-gate-script

Provides (capabilities):
- cap:ai-gate-ci

Touches (exclusive paths):
- .github/workflows/ai_gate.yml
- scripts/ci/ai_gate.sh
- docs/ai/plans/bd-ted.3.md
- docs/ai/reports/bd-ted.3.md
- docs/ai/reviews/bd-ted.3.correctness.md
- docs/ai/reviews/bd-ted.3.security.md
- docs/ai/merges/bd-ted.3.md
- docs/ai/prove/bd-ted.3.patch

## Founder Lens (Musk 1–5)
### 1) Requirements less dumb
- Problem statement (evidence-based): We need CI to enforce harness artifacts; otherwise plans/reports/reviews can drift.
- Success criteria: CI runs scripts/ci/ai_gate.sh on ai/* branches and fails on missing artifacts.
- Non-goals (explicit): No product build/test gates yet.

### 2) Delete
- What can we delete/avoid? Avoid running full test suites or formatting gates at this stage.
- What is the smallest version that works? Single workflow running ai_gate on PRs and pushes.

### 3) Simplify
- Simplest design that meets the contract: Branch-name parsing to set TASK_ID when possible; skip otherwise.

### 4) Accelerate cycle time
- Tight loop / fast test command(s): scripts/ci/ai_gate.sh --task <TASK_ID> --strict

### 5) Automate last
- Deferred automation (if any): Add gofmt/go test/gosec once product code lands.

## Plan (≤ 6 steps)
1. Add .github/workflows/ai_gate.yml with checkout + ai_gate run.
2. Parse branch name to pass TASK_ID when branch starts with ai/.
3. Skip gracefully when not on ai/* branch to avoid false failures.
4. Document CI run in report and update reviews/merge packet.

## Files (allowlist)
- .github/workflows/ai_gate.yml
- docs/ai/plans/bd-ted.3.md
- docs/ai/reports/bd-ted.3.md
- docs/ai/reviews/bd-ted.3.correctness.md
- docs/ai/reviews/bd-ted.3.security.md
- docs/ai/merges/bd-ted.3.md
- docs/ai/prove/bd-ted.3.patch

## Spec + Contracts (must cite)
- Contract source: docs/spec/Interface-Pack.md
- Contract checklist: docs/testing/Contract-Test-Checklist.md
- Spec sections referenced:
  - Interface-Pack §0 (Compatibility rules)
- Checklist IDs targeted:
  - N/A (harness task)

## Tests (RED → GREEN → PROVE)
Targeted test command(s):
- scripts/ci/ai_gate.sh --task <TASK_ID> --strict

RED requirement:
- Demonstrate ai_gate fails when required artifacts are missing (report only).

PROVE requirement:
- Provide docs/ai/prove/bd-ted.3.patch that breaks the workflow invocation.

## Security Preflight (required)
- Inputs: GitHub Actions environment variables, repo files.
- Outputs: CI logs only.
- Secrets/PII risk: None (no secrets echoed).
- Unsafe defaults: Avoid running untrusted commands; pin to repo scripts.

## Rollback Plan
- How to revert safely: Remove the workflow file.
