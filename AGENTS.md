# Subluminal Agent Harness (Single Source of Truth)

This file governs ALL agents working in this repo.

- Codex (Planner/Reviewer/Security) reads AGENTS.md by convention and supports project instruction files. 
- Claude Code (Implementer) must import this file from CLAUDE.md.

## Prime Directive: Founder Lens (Musk 5-Step)
For every task:
1) Make requirements less dumb (question every requirement; name a human owner).
2) Delete parts/process steps (delete until it breaks; add back ~10%).
3) Simplify/optimize only after deletion.
4) Accelerate cycle time only after 1–3.
5) Automate last.

## Roles (Two-Brain Architecture)
### Codex = Control Plane
- Planner: writes the smallest plan (no code).
- Reviewer: diff review + correctness review.
- Security Reviewer: threat model, unsafe defaults, input/output hazards.
- Integrator: merge queue ordering.

### Claude Code = Data Plane
- Implementer: executes the approved plan in a worktree; tests-first; minimal patch.
- Fixer: addresses review findings; stabilizes tests.

## Work Unit = Task (Parallelizable)
Each task ID (prefer Beads IDs like bd-a1b2, including hierarchical ids like bd-a3f8.1) has: 
- Branch: ai/<TASK_ID>
- Worktree: worktrees/<TASK_ID>
- Plan: docs/ai/plans/<TASK_ID>.md
- Report: docs/ai/reports/<TASK_ID>.md
- Reviews:
  - Correctness: docs/ai/reviews/<TASK_ID>.correctness.md
  - Security: docs/ai/reviews/<TASK_ID>.security.md
- Merge Packet: docs/ai/merges/<TASK_ID>.md
- Prove Patch: docs/ai/prove/<TASK_ID>.patch

## Non-negotiable Production Loop (Per Task)
0) Create Plan + Report + Review files from templates.
1) Codex writes Plan (smallest plan ≤ 6 steps) and marks `Status: APPROVED`.
2) Claude implements:
   - RED: write spec-derived test; run; must fail; log evidence.
   - GREEN: minimal code to pass; log evidence.
   - PROVE: intentionally break behavior; tests must fail; revert; log evidence.
3) Codex Reviewer writes correctness review + verdict into docs/ai/reviews/<ID>.correctness.md.
4) Codex Security Reviewer writes security review + verdict into docs/ai/reviews/<ID>.security.md.
5) Claude fixes findings.
6) Codex Integrator writes merge packet + recommendation into docs/ai/merges/<ID>.md.
7) CI gate must pass.

## Ensure Tests Are Excellent (Required)
- Tests derived from spec (docs/spec/Interface-Pack.md)
- RED → GREEN required
- PROVE required (break behavior; tests catch it)
- Golden values where applicable (docs/spec/Test-Manifest.md)
- Contract checklist mapping (docs/testing/Contract-Test-Checklist.md)
- Mutation testing later (optional hardening)

## Security (Required)
Automation (CI):
- govulncheck (Go vulnerability scanning) 
- gosec (Go static security checks) 

Human review (Codex):
- Threat model inputs/outputs
- Unsafe defaults
- Secrets/PII logging
- Path traversal, command injection, parsing hazards
