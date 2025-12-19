# Plan: bd-ted.2 — Harness: add Claude subagents (.claude/agents)

Status: APPROVED
Track: I (QA harness + contract tests)
Owner: michael
Task Type: docs

Depends on (Beads):
- none

Requires (capabilities):
- cap:claude-subagents

Provides (capabilities):
- cap:claude-implementer
- cap:claude-fixer

Touches (exclusive paths):
- .claude/agents/Implementer.md
- .claude/agents/Fixer.md
- docs/ai/plans/bd-ted.2.md
- docs/ai/reports/bd-ted.2.md
- docs/ai/reviews/bd-ted.2.correctness.md
- docs/ai/reviews/bd-ted.2.security.md
- docs/ai/merges/bd-ted.2.md
- docs/ai/prove/bd-ted.2.patch

## Founder Lens (Musk 1–5)
### 1) Requirements less dumb
- Problem statement (evidence-based): Claude needs stable, repo-scoped roles to keep implementation behavior consistent.
- Success criteria: Implementer and Fixer subagents exist under .claude/agents and align to AGENTS.md/CLAUDE.md.
- Non-goals (explicit): No product changes.

### 2) Delete
- What can we delete/avoid? Avoid additional subagents beyond Implementer/Fixer.
- What is the smallest version that works? Two files with minimal non-negotiables.

### 3) Simplify
- Simplest design that meets the contract: Project-scoped subagents committed to the repo.

### 4) Accelerate cycle time
- Tight loop / fast test command(s): N/A (file presence only).

### 5) Automate last
- Deferred automation (if any): Orchestrating Claude sessions is separate.

## Plan (≤ 6 steps)
1. Verify .claude/agents/Implementer.md and .claude/agents/Fixer.md exist on master.
2. Capture evidence in report and note the commit where they landed.
3. Fill reviews and merge packet for bd-ted.2.
4. Close the Beads task.

## Files (allowlist)
- .claude/agents/Implementer.md
- .claude/agents/Fixer.md
- docs/ai/plans/bd-ted.2.md
- docs/ai/reports/bd-ted.2.md
- docs/ai/reviews/bd-ted.2.correctness.md
- docs/ai/reviews/bd-ted.2.security.md
- docs/ai/merges/bd-ted.2.md
- docs/ai/prove/bd-ted.2.patch

## Spec + Contracts (must cite)
- Contract source: docs/spec/Interface-Pack.md
- Contract checklist: docs/testing/Contract-Test-Checklist.md
- Spec sections referenced:
  - Interface-Pack §0 (Compatibility rules)
- Checklist IDs targeted:
  - N/A (harness task)

## Tests (RED → GREEN → PROVE)
Targeted test command(s):
- N/A (file presence only; no runtime behavior)

RED requirement:
- Document rationale in docs/ai/reports/bd-ted.2.md.

PROVE requirement:
- Document rationale in docs/ai/reports/bd-ted.2.md.

## Security Preflight (required)
- Inputs: None (static files only).
- Outputs: .claude/agents files.
- Secrets/PII risk: None.
- Unsafe defaults: None.

## Rollback Plan
- How to revert safely: Remove .claude/agents files or revert the commit that introduced them.
