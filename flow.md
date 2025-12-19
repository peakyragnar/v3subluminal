# Subluminal Agent Harness — Operating Flow (Bootstrap → Per‑Task Loop)

This is the practical “how we run it” reference for the harness.

## Standardized Setup (Reusable on Any Repo)

1) **Create canonical documents**
   - Product definition, spec/contracts, testing checklist, and policies.
2) **Add AGENTS.md + CLAUDE.md**
   - `AGENTS.md` is the single source of truth.
   - `CLAUDE.md` must import `AGENTS.md`.
3) **Build agent roles**
   - Claude subagents in `.claude/agents/` (Implementer, Fixer).
   - Codex profiles in `.codex/config.toml` (repo-local; scripts set `CODEX_HOME`).
   - Claude project settings in `.claude/settings.json` (repo-local; scripts set `CLAUDE_CONFIG_DIR`).
4) **Install and initialize Beads**
   - `bd init`
5) **Add automation scripts**
   - `scripts/ai/start_task.sh`, `scripts/ai/start_ready.sh`, `scripts/ai/run_codex.sh`
   - `scripts/ai/orchestrate.sh`, `scripts/ai/status.sh`
6) **Organize Beads by dependencies**
   - Create epics + child tasks.
   - Add dependencies so `bd ready` is the source of truth.
7) **Launch and automate**
   - Plan → implement → review → merge loop runs through scripts.
   - You approve merges via merge packets only.

## A) Bootstrap (once per repo)

1) **Write the spec backbone (canonical docs)**
   - Product: `docs/product/…`
   - Contracts/spec: `docs/spec/…` (esp. `docs/spec/Interface-Pack.md`)
   - Test mapping: `docs/testing/…` (esp. `docs/testing/Contract-Test-Checklist.md`)
   - Policies/rules: `docs/policies/…` (CI gating + engineering rules)

2) **Add governance instructions**
   - `AGENTS.md` (single source of truth for all agents)
   - `CLAUDE.md` (Claude operator rules; must align with/import `AGENTS.md`)

3) **Add per-task artifact templates + gates**
   - Templates: `docs/ai/templates/*` (Plan/Report/Reviews/Merge Packet)
   - Gate script: `scripts/ci/ai_gate.sh` (checks required artifacts + basic allowlist enforcement)

4) **Initialize Beads**
   - `bd init`

5) **Seed Beads epics/tasks + dependencies**
   - Use Beads dependencies as the *source of truth* for sequencing:
     - “Requires X first” ⇒ `bd dep add <task> <prereq>`

6) **(Optional) Add automation scripts**
   - `scripts/ai/start_task.sh` (Beads → worktree → artifacts)
   - `scripts/ai/start_ready.sh` (queue runner for `bd ready`)
   - `scripts/ai/run_codex.sh` (standardized Codex plan/review/security/merge)
   - `scripts/ai/orchestrate.sh` (single-task orchestration entrypoint)
   - `scripts/ai/status.sh` (queue + artifact visibility)

## B) Execution (repeat per task)

1) **Select only unblocked work**
   - `bd ready --label task`

2) **Scaffold the task**
   - `scripts/ai/start_task.sh <TASK_ID>`
   - Creates/ensures:
     - Branch `ai/<TASK_ID>`
     - Worktree `worktrees/<TASK_ID>`
     - Artifacts from templates under `worktrees/<TASK_ID>/docs/ai/...`

3) **Plan (Codex control plane)**
   - Fill `docs/ai/plans/<TASK_ID>.md` and set `Status: APPROVED`.
   - Suggested: `scripts/ai/run_codex.sh plan <TASK_ID> --profile planner`
   - Must include (for parallelism + correct ordering):
     - `Depends on (Beads):` (must match Beads blockers)
     - `Touches (exclusive paths):` (prevents concurrent tasks colliding)
     - `Files (allowlist):` (hard boundary for implementation)

4) **Implement (Claude data plane)**
   - Work only in `worktrees/<TASK_ID>`.
   - Follow the approved plan allowlist.
   - Produce trustworthy evidence in `docs/ai/reports/<TASK_ID>.md`:
     - **RED**: tests compile and fail for intended reasons (capture full output + exit code)
     - **GREEN**: minimal change to pass (capture output + exit code)
     - **PROVE**: intentionally break behavior, confirm tests fail, save patch to `docs/ai/prove/<TASK_ID>.patch`, revert, confirm pass

5) **Review (Codex correctness + security)**
   - Write verdicts into:
     - `docs/ai/reviews/<TASK_ID>.correctness.md`
     - `docs/ai/reviews/<TASK_ID>.security.md`
   - Suggested: `scripts/ai/run_codex.sh review <TASK_ID> --profile reviewer`
   - Suggested: `scripts/ai/run_codex.sh security <TASK_ID> --profile security`
   - Update `docs/ai/merges/<TASK_ID>.md` with an integrator recommendation.
   - Suggested: `scripts/ai/run_codex.sh merge <TASK_ID> --profile integrator`

6) **Fix loop (Claude)**
   - Only address review findings.
   - If scope must expand, update/re-approve the plan first.

7) **Human merge approval (Michael)**
   - You decide merge/reject using the merge packet + reviews (Codex can recommend; you approve).

## C) How parallelism works (the key control)

Two independent “do not start yet” mechanisms:

1) **Beads dependencies = “blocked/unblocked”**
   - The automation should only start tasks that appear in `bd ready`.

2) **Touches (exclusive paths) = “avoid merge-conflict thrash”**
   - Even if tasks are unblocked, don’t run two implementers that both “touch” the same area.
   - The harness scheduler treats touch groups as exclusive strings (so keep a small shared vocabulary).

## D) Common commands

- Scaffold one task: `scripts/ai/start_task.sh <TASK_ID>`
- Codex plan/review/security/merge: `scripts/ai/run_codex.sh <plan|review|security|merge> <TASK_ID>`
- Orchestrate a task: `scripts/ai/orchestrate.sh <TASK_ID> --phase plan|implement|review|merge`
- Scaffold top N ready tasks: `scripts/ai/start_ready.sh -n <N>`
- Status view: `scripts/ai/status.sh`
- (Later) Launch implementers in tmux (requires APPROVED plans + Touches filled):
  - `scripts/ai/start_ready.sh --phase implement -n <N> --tmux --attach`
