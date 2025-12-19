# Subluminal Agent Harness — Implementation Plan (Foundation → Fully Parallel Factory)

Goal: build Subluminal (and future projects) in a fully agentic, parallelizable way where:
- Codex can approve plans.
- You are the only person who approves merges.
- Every task ships with trustworthy RED → GREEN → PROVE evidence, plus correctness + security reviews.

This is a *build plan for the harness*, not product implementation.

---

## 0) Non‑Negotiable Invariants (What Makes This Work)

These are the “physics” of the factory. If any are optional, the system becomes vibes-based.

1) **One task = one worktree + one audit trail**
   - Branch: `ai/<TASK_ID>`
   - Worktree: `worktrees/<TASK_ID>`
   - Plan: `docs/ai/plans/<TASK_ID>.md`
   - Report: `docs/ai/reports/<TASK_ID>.md`
   - Reviews: `docs/ai/reviews/<TASK_ID>.*.md`
   - Merge packet (human-facing): `docs/ai/merges/<TASK_ID>.md`

2) **Codex is read-mostly; Claude is write-only to allowlisted files**
   - Codex: planning/review/security/integration; default to read-only sandboxing.
   - Claude: implementation/fixes only after plan approval; file allowlist enforced.

3) **Contract docs are the product**
   - `docs/spec/Interface-Pack.md` is the stable contract.
   - `docs/testing/Contract-Test-Checklist.md` maps contract → tests.
   - `docs/spec/Test-Manifest.md` inventories tests and goldens.
   - `docs/policies/CI-Gating-Policy.md` defines merge blockers.
   - `docs/policies/Engineering-Rules.md` defines boundaries and track ownership.

4) **RED is real, GREEN is minimal, PROVE is a negative control**
   - We do not accept “tests added” unless we can prove they failed before the fix and fail again when the behavior is intentionally broken.
   - “Presence of a report section” is not enough; we need mechanizable verification.

---

## 1) Foundation Bootstrap (Repo + Directories + Canonical Docs)

### 1.1 Ensure this is a real git repo (required for worktrees)
- If this folder is not the true product repo, stop and point the harness at the real git repo.
- If it *is* the repo, initialize git and establish a `main` branch.

### 1.2 Canonical instruction files (required)
- Ensure `AGENTS.md` contains the harness rules (the “single source of truth” you pasted).
- Ensure `CLAUDE.md` explicitly imports `AGENTS.md` and restates the implementer constraints (already aligned conceptually).

### 1.3 Create the harness directory structure (required)
Create (or standardize) these directories:
- `docs/ai/plans/`
- `docs/ai/reports/`
- `docs/ai/reviews/`
- `docs/ai/merges/`
- `docs/ai/templates/`
- `worktrees/` (gitignored)
- `scripts/ai/` (agent workflow helpers)
- `scripts/ci/` (gating helpers)

### 1.4 Canonical doc layout (required for reliability)
Agents can only be consistent if “truth” lives at stable, unambiguous paths.

**Rule:** do not keep two competing copies of the same spec/policy doc. Pick canonical paths and enforce them.

Canonical layout:
- `AGENTS.md` (repo constitution; single source of truth)
- `CLAUDE.md` (Claude implementer rules; must import `AGENTS.md`)
- `docs/product/` (product definition)
- `docs/spec/` (stable contracts + test inventory)
- `docs/testing/` (contract checklist + mapping)
- `docs/policies/` (CI gating + engineering rules)
- `docs/agent/` (agent/harness design docs)
- `docs/ai/` (per-task artifacts: plans/reports/reviews/merges + templates)

**Legacy top-level paths → canonical (keep redirects only if needed):**
- `Subluminal-Design.md` → `docs/product/Subluminal-Design.md`
- `Interface-Pack.md` → `docs/spec/Interface-Pack.md`
- `Test-Manifest.md` → `docs/spec/Test-Manifest.md`
- `Contract-Test-Checklist.md` → `docs/testing/Contract-Test-Checklist.md`
- `CI-Gating-Policy.md` → `docs/policies/CI-Gating-Policy.md`
- `Engineering-Rules.md` → `docs/policies/Engineering-Rules.md`
- `Parallel-Agent-Design.md` → `docs/agent/Parallel-Agent-Design.md`
- `implemenation.md` → `docs/agent/Implementation-Plan.md` (legacy typo; redirect optional)

Create `docs/README.md` as an index listing the canonical files above.

**CI enforcement (recommended):**
- Fail if any required canonical doc is missing.
- Fail if `AGENTS.md`/`CLAUDE.md` reference doc paths that don’t exist.
- Fail if a PR adds a second “competing” copy of a canonical doc (duplicates cause drift).

---

## 2) Templates (So Agents Cannot Freelance)

Create templates in `docs/ai/templates/` and require them in CI.

### 2.1 Plan template (Codex output)
File: `docs/ai/templates/PLAN.template.md`
Must include:
- `Status: APPROVED | DRAFT | REJECTED` (Codex owns this)
- Founder Lens (Musk 1–5) notes
- ≤ 6 implementation steps
- Exact file allowlist
- Spec sections referenced (Interface Pack)
- Test IDs referenced (Contract Test Checklist)
- Rollback plan

### 2.2 Report template (Claude output)
File: `docs/ai/templates/REPORT.template.md`
Must include:
- RED command + full failing output + exit code
- GREEN command + full passing output + exit code
- PROVE command + full failing output + exit code
- “What I broke” explanation that targets the intended behavior (not `panic()` nonsense)

### 2.3 Review templates (Codex output)
Files:
- `docs/ai/templates/REVIEW.correctness.template.md`
- `docs/ai/templates/REVIEW.security.template.md`
Must include:
- Verdict: PASS / NEEDS_CHANGES / BLOCK
- Concrete findings + smallest fixes
- Spec/test mapping audit

### 2.4 Merge packet template (Integrator output; your merge UI)
File: `docs/ai/templates/MERGE_PACKET.template.md`
Must include:
- Links to plan/report/reviews
- Files changed vs allowlist (explicit)
- CI status + exact commands run
- Risk + rollback
- `Human merge approval: PENDING` (you edit/confirm mentally; or literally check it off)

---

## 3) Role Configuration (Codex + Claude)

### 3.1 Codex “profiles” (Control Plane)
Create role profiles so “planner/reviewer/security/integrator” are reproducible runs, not ad hoc prompting.

Policy choices aligned to your governance:
- Planner/Reviewer/Security: **read-only**, no implementation, output to files.
- Integrator: can read diff + run gates; still should not implement.

Codex approval authority:
- Codex is allowed to mark a plan `Status: APPROVED`.
- Codex is not allowed to “approve merges”; it only recommends merge vs block.

### 3.2 Claude Code “subagents” (Data Plane)
Create minimal subagents (or equivalents) that match your tracks and reduce tool access:
- Implementer (primary)
- Fixer (post-review)

Optional (nice later): a test-authoring specialist, but keep tool permissions tight to avoid scope creep.

Repo defaults:
- `.claude/agents/Implementer.md`
- `.claude/agents/Fixer.md`
- Project settings live in `.claude/settings.json`; repo-local Claude state lives in `.claude/.config/` (set via `CLAUDE_CONFIG_DIR` in scripts).

### 3.3 Claude safety stance
Treat Claude hooks/permissions as guardrails, not enforcement.
Enforcement is:
- CI gates
- Worktree isolation
- File allowlists

### 3.4 What “subagents” are, and how you create them
Subagents are **role prompts + tool restrictions** that let you keep behavior consistent across tasks.

#### Claude Code subagents
How they exist:
- Project-scoped files in `.claude/agents/*.md` (recommended; committed to the repo).
- Or user-scoped files in `~/.claude/agents/*.md` (local-only).
- Each is a Markdown file with YAML frontmatter (name/description/tools/model/permissionMode), followed by the agent’s instructions.

How you “determine” them:
- Start with the minimum set (Implementer, Fixer).
- Add a new subagent only when you see repeated failure modes that can be reduced by tighter tools + narrower instructions (e.g., “contract-test author”).
- Align specialized subagents to the track boundaries in `docs/policies/Engineering-Rules.md` (A1/A2/B/C/…); that prevents cross-track scope creep.

How they run:
- Inside Claude Code, you either invoke them explicitly (e.g. `/agents` then select one) or Claude delegates based on the request.
- They are not “separate processes” unless you run separate Claude sessions; think “specialized internal workers”.

#### Codex CLI roles (“profiles”)
How they exist:
- Profiles live in `.codex/config.toml` (repo-local); scripts set `CODEX_HOME` so Codex reads it.
- `~/.codex/config.toml` remains a fallback for manual runs without `CODEX_HOME`.
- A “role” is a profile (model + reasoning effort + sandbox/approval defaults) plus a fixed output contract (“write a plan file”, “write a security verdict”, etc.).

How they run:
- You run many instances of the same role via `codex exec --profile <role> ...`.
- Codex instances should default to read-only; they write outputs to `docs/ai/...` files, not to code.
- Use `scripts/ai/run_codex.sh <plan|review|security|merge> <TASK_ID>` to standardize prompts and output paths.

---

## 4) Task Lifecycle (The Repeatable Production Loop)

### 4.1 Task creation (human or integrator)
Inputs:
- Task title + track (from `docs/policies/Engineering-Rules.md`)
- Spec sections impacted (Interface Pack)
- Checklist test IDs impacted

Outputs:
- `ai/<TASK_ID>` branch
- `worktrees/<TASK_ID>` worktree
- Plan/report/review/merge packet created from templates

### 4.2 Planning (Codex Planner)
Codex reads the spec backbone and outputs:
- the smallest plan (≤ 6 steps)
- file allowlist
- test plan mapped to checklist IDs
- explicit “what we will not do”
- `Status: APPROVED` when ready

### 4.3 Implementation (Claude Implementer)
Claude operates only inside `worktrees/<TASK_ID>` and must:
- Implement only files in allowlist (or request a plan update)
- Produce the report with command outputs (not summaries)

### 4.4 Reviews (Codex Reviewer + Security)
Two distinct reviews (separate files) so security isn’t buried:
- Correctness review
- Security review

Both produce a verdict and required fixes.

### 4.5 Fix loop (Claude Fixer)
Claude fixes only review findings; no new scope.
If scope changes, Codex updates the plan and re-approves.

### 4.6 Integration + merge recommendation (Codex Integrator)
Integrator produces:
- merge packet
- dependency ordering (merge queue)
- final gate status (PASS/FAIL/NOT_RUN when gates are intentionally skipped)
- recommendation: RECOMMEND_MERGE / BLOCK

### 4.7 Human merge approval (you)
You only look at:
- merge packet
- high-risk diffs as needed
Then merge or block.

### 4.8 Runbook (How you run the system day-to-day)
This is the minimal “operator loop” you repeat for each task.

0) Pick a `<TASK_ID>` (Beads ID recommended, but optional).
1) Create a worktree for the task:
   - `git worktree add -b ai/<TASK_ID> worktrees/<TASK_ID> main`
2) Generate an approved plan (Codex Planner; writes the file and sets `Status: APPROVED`):
   - `scripts/ai/run_codex.sh plan <TASK_ID> --profile planner`
3) Implement in the worktree (Claude Implementer):
   - `cd worktrees/<TASK_ID>`
   - `claude` (follow the plan allowlist and produce `docs/ai/reports/<TASK_ID>.md`)
4) Review (Codex Reviewer + Security Reviewer):
   - `scripts/ai/run_codex.sh review <TASK_ID> --profile reviewer`
   - `scripts/ai/run_codex.sh security <TASK_ID> --profile security`
5) Fix findings (Claude Fixer) in the same worktree (or update plan if scope must change).
6) Integrate + gate + produce merge packet (Codex Integrator):
   - `scripts/ai/run_codex.sh merge <TASK_ID> --profile integrator` (gates optional; update CI section accordingly).
7) You approve merge:
   - Read the merge packet + reviews; merge or block.

Parallelism (5–10 tasks):
- Repeat step (1) for 5–10 IDs (5–10 worktrees).
- Run one Claude session per worktree.
- Run Codex plan/review/security/integrator in parallel because they’re read-only.

### 4.9 Dependency + Parallelism Model (how the factory schedules)
This is how you avoid “agents building things that require something else first”.

Dependency truth:
- **Beads is the canonical dependency graph.** Only start work from `bd ready` (unblocked).
- Every plan must include a `Depends on (Beads):` section and the planner must keep it consistent with Beads via `bd dep add` / `bd dep rm`.

Parallelism safety:
- Every plan must include `Touches (exclusive paths):` — a short list of repo-relative path groups (e.g., `pkg/shim/**`).
- The harness scheduler treats these as **exclusive**: it will not start two implementers whose touch-groups overlap.
- Keep touch-groups from a small shared vocabulary; the scheduler matches by string (so consistency matters).

Harness entrypoints:
- `scripts/ai/start_task.sh <TASK_ID>`: scaffold worktree + artifacts; refuses if the Beads issue is blocked (unless overridden).
- `scripts/ai/start_ready.sh -n <N> --phase implement`: pick the highest-priority ready tasks with APPROVED plans and non-overlapping Touches, then launch tmux+Claude per task.
- `scripts/ai/run_codex.sh <plan|review|security|merge> <TASK_ID>`: standard prompts + output files for Codex roles.
- `scripts/ai/orchestrate.sh <TASK_ID> --phase <plan|implement|review|merge>`: single-task orchestration wrapper.
- `scripts/ai/status.sh`: summarize ready queue + artifact completeness.

---

## 5) Making RED → GREEN → PROVE **Trustworthy** (Robust, Not Performative)

Your requirement (“I’m basically relying on this”) means we need *enforceable* evidence, not just a narrative.

### 5.1 Mechanize RED-first (strongly recommended)
Adopt a **two-commit rule** on every task branch:
1) `RED(<TASK_ID>): <desc>` commit
   - Adds/updates tests only (no production code changes).
2) `GREEN(<TASK_ID>): <desc>` commit
   - Minimal production changes to pass.

**CI enforcement (critical):**
- CI checks out the base branch (e.g., `origin/main`).
- CI cherry-picks only the RED commit.
- CI runs the specified tests and asserts they **fail**.
- CI then checks out the full PR branch and asserts tests **pass**.

This prevents a common failure mode: “tests never actually failed before the fix.”

### 5.2 Mechanize PROVE (negative control) (recommended for maximum trust)
Require a per-task **prove patch**:
- `docs/ai/prove/<TASK_ID>.patch` (or `.diff`)
- It intentionally breaks the exact behavior you fixed (surgically), without adding permanent test-only toggles.

**CI enforcement (critical):**
- Apply the prove patch on top of the PR head.
- Run the same targeted tests and assert they **fail**.
- Revert/reset cleanly and continue.

This prevents another common failure mode: “tests pass, but they’re not sensitive to the behavior.”

### 5.3 Make tests spec-derived (not vibes-derived)
For every test added/changed, the plan and/or test name must reference:
- Interface Pack section(s) it enforces
- Contract Test Checklist ID(s) it implements

### 5.4 Determinism checklist (required)
To keep parallel agents from producing flaky “evidence”:
- No real network.
- No wall-clock sleeps unless explicitly tolerated; prefer fake clocks.
- Stable seeds for randomness.
- Stable goldens (only change with explicit contract process).

---

## 6) CI Gates (Your Real Enforcement Layer)

Build CI gates that validate both *software correctness* and *process correctness*.

Minimum gating jobs:
1) Formatting/lint (project-specific: e.g., `gofmt`, `go vet`)
2) Unit/contract tests (per `docs/spec/Test-Manifest.md`)
3) Artifact presence + structure
4) Allowlist enforcement
5) RED-first enforcement (two-commit rule)
6) PROVE enforcement (prove patch)
7) Security automation (project-specific: `govulncheck`, `gosec`)

CI must upload artifacts on failure (logs + event streams + repro command), per `docs/policies/CI-Gating-Policy.md`.

---

## 7) Parallel Execution Model (5–10 Agents Without Thrash)

### 7.1 Parallelize on tracks, not on files
Use the track boundaries in `docs/policies/Engineering-Rules.md`:
- Each task declares a single track owner.
- Cross-track changes require explicit coordination and merge ordering.

### 7.2 Worktrees are the concurrency primitive
Run 5–10 tasks concurrently by:
- creating 5–10 worktrees
- running one Claude implementer session per worktree
- running Codex plan/review/security in parallel (read-only)

### 7.3 Merge queue is serialized (by design)
Implementation is parallel, but merging is ordered:
- Integrator outputs a merge order based on dependencies + file overlap.
- You merge one at a time (or small batches) after reading merge packets.

---

## 8) Sequencing the Actual Product Build (So Agents Don’t Start With the Wrong Thing)

This is the recommended order to build Subluminal *using the harness*:
1) Contract test harness + fake MCP server + event sink (so “correct” is defined early)
2) Event schema + canonicalization helpers (shared library)
3) Shim (observe-only pass-through first) + process supervision (“no zombies”)
4) Importer/restore (Claude + Codex) to route through shim
5) Ledger ingestion/query (if in v0.1 scope) OR stdout JSONL artifact pipeline (if not)
6) Policy engine (guardrails): budgets/rate limits/breakers/dedupe + deterministic errors
7) Headless/CI mode for 50–100 concurrent runs

Each step becomes a cluster of tasks aligned to tracks; the harness keeps those tasks parallel-safe.

### 8.1 If you want “shim first” (because it drives everything else)
That can be correct, *as long as you don’t let “shim first” become “contracts later”*.

How to handle it in this harness:
- Treat “shim first” as **a thin vertical slice**:
  - minimal pass-through shim (observe-only) + correct event emission + process supervision (“no zombies”)
  - backed immediately by contract tests that define what “correct shim behavior” means
- Run in parallel:
  - Track A (shim/process supervision)
  - Track I (contract test harness + fake MCP server + event sink)
- Do **not** start ledger/policy/importer until you have:
  - stable event schema (Interface Pack compliance)
  - contract tests that fail before fixes and prove sensitivity (RED/GREEN/PROVE enforcement)

In other words: build the shim early, but build its *definition of correctness* earlier or at the same time.

---

## 9) “Automation Last” (After 2–3 Real Task Loops)

Only after the workflow is proven manually:
- Add scripts to scaffold tasks/worktrees and run Codex/Claude in batch.
- Add dashboards (Beads or a simple status index) that summarize task state from artifacts.
- Add “coverage checks” that ensure Interface Pack requirements are represented in checklist/tests.

If you automate before proving the loop, you’ll just automate garbage.

---

## 10) Acceptance Criteria (When the Harness Is “Done”)

The harness is working when you can run 5–10 tasks in parallel and every merged task has:
- an approved plan (Codex)
- a report with real command outputs for RED/GREEN/PROVE
- correctness + security reviews with clear verdicts (Codex)
- a merge packet that lets you approve or block in minutes
- CI enforcement of allowlists + RED-first + PROVE + tests + security tools
