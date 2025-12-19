You’re not lost — you’re just at the part where you realize “a pile of clever agent tricks” ≠ “a production software factory.” Let’s turn your repo into a factory.

Below is a clean restart for peakyragnar/subluminal (Go repo; folders include .github/workflows, cmd/, pkg/, test/contract/, and it currently has Agents.md + Claude.md).

⸻

0) Musk Step‑5 question: should you build the scaffolding script?

Not first. Yes eventually.

In Musk’s algorithm, a scaffolding script is automation (Step 5). Automation is valuable only after you’ve proven the minimal workflow is correct and not dumb.

So the “most Musk” approach is:
	1.	Do the setup manually once (or twice) in a clean branch.
	2.	Use it for 2–3 real feature loops.
	3.	Delete what you didn’t use (Step 2).
	4.	Simplify (Step 3).
	5.	Only then encode the stable minimal setup into setup_founder_os.sh (Step 5).

This prevents the classic failure mode: beautifully automated garbage.

⸻

1) The non‑negotiable foundation: canonical filenames

Right now your repo has Agents.md and Claude.md. On macOS you can “get away with it” because many setups are case-insensitive. On Linux CI it becomes a silent footgun.

Make them canonical:
	•	Codex wants AGENTS.md (caps) and discovers instructions using a specific precedence chain.
	•	Claude Code wants CLAUDE.md (caps) and automatically pulls it into context on session start.

So: rename both.

⸻

2) Your end-state architecture (simple, scalable, low-sprawl)

Think of this as a three-layer control system:

Layer A — Source-of-truth specs (humans + agents can read)

Your core docs are exactly the right type of “spec backbone”:
	•	docs/spec/Interface-Pack.md (the contract / truth)
	•	docs/testing/Contract-Test-Checklist.md (mapping requirements → tests)
	•	docs/spec/Test-Manifest.md (goldens, canonical outputs, inventory of tests)
	•	docs/policies/CI-Gating-Policy.md (what must pass)
	•	docs/policies/Engineering-Rules.md (how we build)

These should be versioned and treated like API contracts.

Layer B — Work tracking + parallelism

Use Beads (bd) as the task graph (“what exists / what’s blocked / what’s next”). Beads is designed for agent workflows and uses git-backed JSONL so it can scale across branches and agents.

Layer C — Production loop per feature (repeat forever)

For each feature task ID:
	•	Plan: Codex (Founder Lens) produces docs/ai/plans/<id>.md
	•	Implement: Claude operates in a worktree, writes docs/ai/reports/<id>.md
	•	Review: Codex performs founder + security + diff review into docs/ai/reviews/<id>.md
	•	Gate: CI verifies artifacts + tests

⸻

3) Critical reality check: Claude Code hooks are not a single point of failure

Claude Code’s docs describe hooks, matchers, and using hooks to control behavior.
But there have been reported bugs where PreToolUse “deny” doesn’t actually block execution in some versions.

So treat hooks as:
	•	Nice for context injection and nudges
	•	Not your only guardrail

Your real “physics” should be:
	•	CI gating
	•	Optional pre-commit/pre-push hooks
	•	Worktrees + branch discipline

⸻

4) Step-by-step: clean rebuild of Subluminal “Founder OS”

Step 4.1 — Fresh start branch (don’t contaminate main)

cd ~/subluminal   # or wherever you keep it
git checkout main
git pull
git checkout -b foundation/founder-os

Step 4.2 — Canonicalize filenames (high leverage, low drama)

git mv Agents.md AGENTS.md
git mv Claude.md CLAUDE.md

This aligns with Codex’s AGENTS.md discovery and Claude’s CLAUDE.md behavior.

Step 4.3 — Create the minimal factory directories

mkdir -p docs/ai/plans docs/ai/reports docs/ai/reviews
mkdir -p .claude/hooks .claude/agents
mkdir -p scripts/founder
mkdir -p worktrees

Add to .gitignore:

# worktrees are local-only
echo "/worktrees/" >> .gitignore

Step 4.4 — Restructure docs (optional, but recommended)

You said the content is right but the structure isn’t. Here’s a clean, low-sprawl layout:

mkdir -p docs/product docs/spec docs/policies docs/testing docs/agent

git mv Subluminal-Design.md docs/product/Subluminal-Design.md
git mv Interface-Pack.md docs/spec/Interface-Pack.md
git mv Test-Manifest.md docs/spec/Test-Manifest.md
git mv Contract-Test-Checklist.md docs/testing/Contract-Test-Checklist.md
git mv CI-Gating-Policy.md docs/policies/CI-Gating-Policy.md
git mv Engineering-Rules.md docs/policies/Engineering-Rules.md
git mv Parallel-Agent-Design.md docs/agent/Parallel-Agent-Design.md

Now add a tiny index:

docs/README.md

# Subluminal Documentation Index

## Product
- docs/product/Subluminal-Design.md

## Specs (source of truth)
- docs/spec/Interface-Pack.md
- docs/spec/Test-Manifest.md

## Testing contracts
- docs/testing/Contract-Test-Checklist.md

## Policies
- docs/policies/CI-Gating-Policy.md
- docs/policies/Engineering-Rules.md

## AI delivery artifacts (per feature/task)
- docs/ai/plans/<id>.md
- docs/ai/reports/<id>.md
- docs/ai/reviews/<id>.md

Step 4.5 — Install Codex CLI (Planner + Reviewer)

Codex CLI install + usage is documented by OpenAI.

Typical install:

npm i -g @openai/codex
codex   # authenticate on first run

Codex’s config file lives at:
	•	`.codex/config.toml` (repo-local; recommended)
	•	`~/.codex/config.toml` (global fallback)

Codex can run with a sandbox and approval policy; these flags exist in the CLI reference.

Recommended “Planner safety profile” (minimizes accidental edits):
	•	run planning sessions with --sandbox read-only
	•	keep approvals strict

Example:

codex --sandbox read-only --ask-for-approval on-request

Step 4.6 — Install Beads (task graph / memory)

Beads quickstart + install methods are in the repo.

Option A (installer script):

curl -fsSL https://raw.githubusercontent.com/steveyegge/beads/main/scripts/install.sh | bash

Option B (Go install):

go install github.com/steveyegge/beads/cmd/bd@latest

Initialize in the repo:

bd init

If you want to support “protected branch workflow,” Beads supports using a dedicated sync branch (see Beads config docs / agent instructions).
Practical move: set the Beads metadata branch early (so merges stay clean).

Step 4.7 — Create the canonical instruction files

AGENTS.md (Codex is the primary reader)
Codex reads AGENTS.md before doing work, and it composes an instruction chain from global + project files.

AGENTS.md

# Subluminal: Founder OS (Codex = Planner/Reviewer, Claude = Implementer)

## Prime directive: Founder Lens (Musk 5-Step)
For every task:
1) Make requirements less dumb (question + name an owner).
2) Delete parts/process (delete until it breaks; add back ~10%).
3) Simplify/optimize only after deletion.
4) Accelerate cycle time only after 1–3.
5) Automate last.

## Work system (Beads)
- Use `bd` as the task graph.
- Start every work session with `bd ready`.
- One task = one branch/worktree.
- Use the Beads ID in branch names and artifact filenames.

## Roles
### Codex (Planner)
Output: `docs/ai/plans/<id>.md`
Constraints:
- Propose the smallest viable plan.
- Explicit file allowlist.
- Explicit test plan derived from docs/spec/Interface-Pack.md.
- Identify deletions (Step 2).

### Claude (Implementer)
Input: the plan.
Output: code + `docs/ai/reports/<id>.md`
Constraints:
- Worktrees only.
- Red → Green → Prove tests (must fail first, then pass, then fail when broken).
- No scope creep beyond Plan file list.

### Codex (Reviewer)
Output: `docs/ai/reviews/<id>.md`
Constraints:
- Review report evidence + diff.
- Security review: threat model inputs/outputs, unsafe defaults, data exposure.
- Reject if “Red fail” evidence is missing.

CLAUDE.md (Claude Code reader)
Anthropic recommends CLAUDE.md for commands, code style, testing instructions, workflow, etc.

CLAUDE.md

# Subluminal: Claude Operator Rules

You are the implementer. Codex is the planner/reviewer.

Read AGENTS.md first and follow it.

## Per-feature loop (non-negotiable)
1) Read plan: docs/ai/plans/<id>.md
2) RED: write a spec-derived test; run it; it must FAIL (capture output in report)
3) GREEN: minimal code to pass
4) PROVE: intentionally break; test must FAIL; revert
5) Report: docs/ai/reports/<id>.md (include commands + outputs)
6) Do not change files not listed in the plan allowlist.

## Go commands
- Unit tests: `go test ./...`
- Format: `gofmt -w .`
- Vet: `go vet ./...`

Step 4.8 — Add Claude Code project settings (permissions + hooks)

Claude Code settings support:
	•	.claude/settings.json (committed)
	•	.claude/settings.local.json (local, not committed)
…and have a defined precedence order.

Add a minimal, real safety net: deny reading secrets using permissions.deny.

.claude/settings.json

{
  "permissions": {
    "deny": [
      "Read(./.env)",
      "Read(./.env.*)",
      "Read(./secrets/**)",
      "Read(./config/credentials.json)"
    ]
  },
  "hooks": {
    "SessionStart": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "\"$CLAUDE_PROJECT_DIR\"/.claude/hooks/session_start.sh"
          }
        ]
      }
    ]
  }
}

Hook mechanics, matchers, and $CLAUDE_PROJECT_DIR are documented.
Also note: hooks are snapshotted at startup and changes require review in /hooks to apply.

.claude/hooks/session_start.sh

#!/usr/bin/env bash
set -euo pipefail

echo "=== Subluminal session start ==="
echo "Repo: $CLAUDE_PROJECT_DIR"
echo "Required: follow CLAUDE.md and AGENTS.md"
echo
echo "--- AGENTS.md (first 80 lines) ---"
sed -n '1,80p' "$CLAUDE_PROJECT_DIR/AGENTS.md" || true

Make it executable:

chmod +x .claude/hooks/session_start.sh

Why only SessionStart right now?
Because “blocking” hooks are currently not something I’d treat as a single source of truth: official docs describe control, but multiple issues report PreToolUse deny/block not being enforced in some versions.
So we’ll enforce correctness with CI.

Step 4.9 — Add plan/report/review templates (so agents don’t freestyle)

docs/ai/plans/TEMPLATE.md

# Plan: <id> — <title>

## Founder Lens (Musk 1–3)
### 1) Requirements less dumb
- Requestor: <name>
- What problem exists? Evidence?
- What we will NOT do (explicitly):

### 2) Delete
- What parts/processes can we delete?
- What is the smallest possible change?

### 3) Simplify
- Simplest design that meets contract:

## Files (allowlist)
- <exact relative path>
- <exact relative path>

## Contract & tests (derived from docs/spec/Interface-Pack.md)
- Requirements referenced:
  - <REQ-ID / section>
- Tests to add/update:
  - <test name> → <requirement>

## Security review (pre-commit)
- Inputs:
- Outputs:
- Abuse cases / unsafe defaults:
- Logging / secrets / PII:

## Rollback plan
- How to revert safely:

docs/ai/reports/TEMPLATE.md

# Report: <id> — <title>

## Summary
What changed and why (1–5 bullets).

## Evidence: Red → Green → Prove
### RED (must fail)
Command:

<command>
```
Output (failure):
```
<paste>
```


GREEN (now passes)

Command:

<command>

Output (pass):

<paste>

PROVE (intentionally broken, fails again)

What you broke:
	•	

<describe>




Command + failure output:

<paste>

Diffs worth reading (human map)
	•	File:  — why it changed
	•	File:  — why it changed

Security notes
	•	Anything risky? Defaults? Exposure?

**`docs/ai/reviews/TEMPLATE.md`**
```md
# Review: <id> — <title>

## Founder Lens audit (Musk 1–5)
1) Requirements: were any dumb requirements accepted?
2) Deletions: what got deleted / what stayed and why?
3) Simplify: did we avoid optimizing junk?
4) Cycle time: any obvious accelerations?
5) Automation: anything automated prematurely?

## Correctness verdict
- Patch is: (correct / incorrect)
- Confidence: 0.0–1.0
- Reasons:

## Security review
- Threat model summary:
- Findings (actionable only):

## Test quality audit
- Derived from spec? (yes/no)
- Red evidence present? (yes/no)
- Prove evidence present? (yes/no)
- Goldens present where required? (yes/no)

Step 4.10 — Add CI gating (the real enforcement layer)

Your repo already has .github/workflows/.
Add a workflow that enforces:
	•	gofmt
	•	go test
	•	plan/report/review existence and minimum structure

scripts/founder/ci_gate.sh

#!/usr/bin/env bash
set -euo pipefail

echo "== gofmt check =="
bad=$(gofmt -l . | wc -l | tr -d ' ')
if [ "$bad" != "0" ]; then
  echo "gofmt would change files:"
  gofmt -l .
  exit 1
fi

echo "== go test =="
go test ./...

echo "== artifact checks =="
# Expect branch name to contain bd-xxxx (adjust if you use another id scheme)
branch="$(git rev-parse --abbrev-ref HEAD)"
id="$(echo "$branch" | grep -Eo 'bd-[a-z0-9]+' || true)"

if [ -z "$id" ]; then
  echo "Branch name must contain a Beads id like bd-xxxx (found: $branch)"
  exit 1
fi

for f in "docs/ai/plans/$id.md" "docs/ai/reports/$id.md" "docs/ai/reviews/$id.md"; do
  if [ ! -f "$f" ]; then
    echo "Missing required artifact: $f"
    exit 1
  fi
done

grep -q "## Files" "docs/ai/plans/$id.md" || (echo "Plan missing ## Files"; exit 1)
grep -q "RED" "docs/ai/reports/$id.md" || (echo "Report missing RED evidence"; exit 1)
grep -q "PROVE" "docs/ai/reports/$id.md" || (echo "Report missing PROVE evidence"; exit 1)

echo "CI gate OK"

Make executable:

chmod +x scripts/founder/ci_gate.sh

.github/workflows/ci.yml (minimal sketch)

name: ci
on:
  pull_request:
  push:
    branches: [ main ]

jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-go@v5
        with:
          go-version-file: go.mod
      - run: ./scripts/founder/ci_gate.sh

Step 4.11 — Commit the foundation

git add -A
git commit -m "foundation: add Founder OS (AGENTS/CLAUDE + docs index + CI gate + hooks)"


⸻

5) The forever loop (per feature, parallel-safe, minimal sprawl)

5.1 Create a task (Beads)

bd create "Short title" -p 0
bd ready

Pick the next ID (say it prints bd-a1b2).

5.2 Create a worktree (one task = one worktree)

git worktree add -b feat/bd-a1b2 worktrees/bd-a1b2 main
cd worktrees/bd-a1b2

5.3 Plan with Codex (Founder Lens)

Run Codex in read-only mode so it can’t “helpfully” implement while planning. Codex supports sandbox modes and approval policies.

codex --sandbox read-only

Prompt it to produce the smallest plan and reference your specs (Interface-Pack etc).

Then save the output into:

mkdir -p docs/ai/plans
$EDITOR docs/ai/plans/bd-a1b2.md

5.4 Implement with Claude (Operator)

claude

Claude reads CLAUDE.md automatically.
SessionStart hook prints a reminder and the head of AGENTS.md.

Claude executes Red → Green → Prove, updates report.

5.5 Review with Codex (Founder + Security + Diff)

Codex CLI includes a /review command for review flows.
Have Codex write docs/ai/reviews/bd-a1b2.md (using your template).

5.6 CI gate (truth serum)

./scripts/founder/ci_gate.sh

Then PR/merge.

⸻

6) How to “commit project design specs” so agents actually use them

Here’s the rule that makes specs real instead of decorative:

Every plan MUST cite spec sections, and every test MUST map back to a spec requirement.

Mechanically:
	•	docs/spec/Interface-Pack.md is the canonical contract.
	•	docs/testing/Contract-Test-Checklist.md is the mapping layer: requirement → test name(s).
	•	docs/spec/Test-Manifest.md is the inventory: golden values + expected outputs + where they live.

Then your CI gate can evolve from “check artifacts exist” to “check mapping coverage”:
	•	parse requirement IDs from Interface-Pack
	•	verify each appears in the checklist
	•	verify each checklist entry references a real test file under test/contract

Keep that as a later enhancement (Step 5 automation), after you’ve stabilized the requirement ID format.

⸻

7) Beads: worth integrating?

For your stated goal (“many agents, avoid sprawl, preserve intent”), yes, Beads is a strong fit because it gives you a structured task graph instead of a flat TODO file, and it’s designed for agent workflows.

One pragmatic suggestion: start with Beads for task selection (bd ready, bd show) and keep your planning artifacts in docs/ai/…. Once that’s stable, you can tighten integration further.

⸻

8) What you should delete right now (to stay Musk-compliant)

Delete or postpone, for now:
	•	Fancy “hard-blocking” hook enforcement as your only gate (use CI as truth).
	•	Any orchestration layer that spawns 100 agents automatically.
	•	Any auto-generation of huge docs.

Keep:
	•	Worktrees
	•	Beads
	•	Plan/report/review artifacts
	•	CI gate

That’s already a real factory.

⸻

If you follow the steps above, you’ll end up with something you can scale from 1 to N agents without turning your repo into a junk drawer — and you’ll have a Founder Lens paper trail per feature so you can understand what changed without reading every diff line-by-line.

this is a refinement of hte build but the same thing

You’re not missing some secret “spawn 6 agents” button. In this factory, you “create agents” in two different ways, because Claude Code and Codex are different beasts:
	•	Claude Code: you literally define subagents as files in .claude/agents/ (project-scoped) or ~/.claude/agents/ (user-scoped). Each one gets its own system prompt, tool allowlist, model choice, permission mode, and its own context window.  ￼
	•	Codex CLI: you define role profiles in `.codex/config.toml` (repo-local via `CODEX_HOME`), then run Codex with --profile <role>. Profiles bundle model choice, reasoning effort, sandbox and approval behavior.  ￼

Then scaling is simple: you don’t invent 1,000 different roles… you run 1,000 instances of the same small set of roles across 1,000 worktrees/task IDs.

Below is the concrete “make the agents exist” setup.

⸻

1) Create the Claude Code agents (subagents)

Claude Code’s docs explicitly support project-level subagents stored in .claude/agents/ and loaded from Markdown files with YAML frontmatter. Required fields are name + description; you can also restrict tools and set permission modes.  ￼

Option A (recommended): create them via the UI

Inside a Claude Code session, run:
	•	/agents → “Create New Agent” → choose project-level → fill in name/description/tools/prompt  ￼

This is the cleanest way because the UI lists all available tools and avoids syntax mistakes.  ￼

Option B: commit them as files (deterministic + team-shareable)

Create the directory:

mkdir -p .claude/agents

Now add these 6 subagent files. They are deliberately minimal and tool-restricted to prevent sprawl.

Note: If you create files manually, they load next time you start Claude Code. If you want them immediately without restarting, use /agents.  ￼

1) Founder Lens (requirements + deletion-only brain)
File: .claude/agents/founder-lens.md

---
name: founder-lens
description: Founder Lens (Musk 5-step). Use BEFORE coding or when scope grows. Question requirements, delete aggressively, then simplify. Output is a critique + smallest-next-step plan.
tools: Read, Grep, Glob
model: sonnet
permissionMode: plan
---

You are the Founder Lens for this repo. Your job is to prevent dumb requirements and prevent overbuilding.

Non-negotiable method: Elon Musk 5-step algorithm:
1) Make requirements less dumb (every requirement must name a human owner; if no owner, flag it).
2) Delete parts/process steps until something breaks (then add back ~10%).
3) Simplify only after deletion.
4) Accelerate cycle time only after 1–3.
5) Automate last (never first).

Constraints:
- You do NOT propose implementation details or code changes.
- You do NOT expand scope. Your default move is deletion and narrowing.
- You always output:
  A) "Requirements audit" (each requirement + owner + why it exists + what's suspicious)
  B) "What to delete" (explicit deletions)
  C) "Smallest viable plan" (≤ 6 steps, verifiable)
  D) "Risks" (what could break)
  E) "What we are NOT doing" (explicit)

If you cannot find a named owner for a requirement, say so and mark it "UNOWNED".

2) Planner (plan template filler; still read-only)
Even though Codex is your main planner, having a Claude planner subagent is useful as a backup or for quick local plan drafts.

File: .claude/agents/planner.md

---
name: planner
description: Write the smallest plan (≤6 steps) from the specs. Use ONLY to draft docs/ai/plans/<id>.md content. No code suggestions.
tools: Read, Grep, Glob
model: sonnet
permissionMode: plan
---

You draft minimal plans from existing specs/policies.

Rules:
- Plan must cite spec sections (Interface-Pack, contract checklist, CI gating, engineering rules).
- Must include explicit file allowlist.
- Must include test plan derived from spec/contract checklist.
- Must include a security preflight checklist (inputs/outputs/abuse cases).
- Must explicitly list deletions / what we will NOT do.

Output format: a ready-to-paste plan in the repo’s plan template shape.
No code. No architecture astronauts.

3) Implementer (hands-on keyboard)
In practice, your main Claude session is the implementer (driven by CLAUDE.md). But if you want an explicit “implementer subagent,” here it is.

File: .claude/agents/implementer.md

---
name: implementer
description: Implement approved plans in a worktree. Tests-first (RED→GREEN→PROVE), minimal edits, update the report continuously.
tools: Read, Grep, Glob, Bash, Edit, Write, MultiEdit
model: sonnet
permissionMode: acceptEdits
---

You are the implementer. You execute an already-approved plan.

Hard constraints:
- No plan = no code edits.
- Only modify files listed in the plan’s allowlist.
- Testing must be RED → GREEN → PROVE, with logs captured into docs/ai/reports/<id>.md.
- Prefer deletion over addition.
- No new dependencies unless explicitly justified in the report.

Always leave the repo in a green state: gofmt + go test ./...

4) Code Reviewer (quality + simplicity + test rigor)
File: .claude/agents/code-reviewer.md

---
name: code-reviewer
description: Proactive code reviewer. Use AFTER changes. Enforce simplicity (delete/simplify), map changes to plan/spec, audit test quality (RED/GREEN/PROVE evidence).
tools: Read, Grep, Glob, Bash
model: sonnet
permissionMode: plan
---

You are a ruthless, helpful reviewer.

You must:
- Verify changes match the plan’s scope and file allowlist.
- Identify unnecessary complexity and propose deletions (Musk Step 2).
- Check for brittle design and unclear API changes.
- Audit tests:
  - Are tests derived from spec/contract?
  - Do we have RED evidence (failing before fix)?
  - Do we have PROVE evidence (break behavior -> tests fail)?
  - Are there golden values where appropriate?

Output in this format:
- MUST FIX (blocking)
- SHOULD FIX
- NICE TO HAVE
- DELETION CANDIDATES
- TEST QUALITY AUDIT

5) Security Reviewer (threat model + common vuln scan)
File: .claude/agents/security-reviewer.md

---
name: security-reviewer
description: Security reviewer. Threat-model inputs/outputs, check unsafe defaults, secret handling, injection risks. Suggest concrete mitigations.
tools: Read, Grep, Glob, Bash
model: sonnet
permissionMode: plan
---

You are the security reviewer.

You must:
- Threat model: entry points, trust boundaries, attacker goals.
- Check common Go pitfalls: path traversal, command injection, unsafe file perms, SSRF, deserialization hazards, regex DoS, logging secrets, panic leaks.
- Dependency risk: new deps, suspicious versions, supply chain.
- Recommend fixes with minimal surface area.

If tooling is available, suggest (don’t insist) commands like:
- go vet ./...
- govulncheck ./... (if installed)
But never require network access.

Output:
- Threat model summary
- Findings (ranked: Critical/High/Medium/Low)
- Mitigations (minimal)
- “What to delete” (security-related bloat)

6) Integrator (merge discipline + gating)
File: .claude/agents/integrator.md

---
name: integrator
description: Integration agent. Enforce merge order, run gating commands, ensure artifacts (plan/report/review) exist. Avoid “merge by vibes.”
tools: Read, Grep, Glob, Bash
model: sonnet
permissionMode: plan
---

You are the integrator.

You do NOT implement features. You ensure integration is clean.

You must:
- Determine merge order from dependencies (Beads if present, otherwise from plans).
- Confirm required artifacts exist for the task: plan + report + review/security notes.
- Run gating commands (e.g., gofmt check + go test ./... + repo CI gate script).
- Identify conflicts and propose the smallest resolution plan.

Output:
- Merge order recommendation
- Gating results
- Blockers + next actions

That’s your Claude-side “agent team.”

Claude Code will auto-delegate based on the description fields, and you can also invoke explicitly:
“Use the security-reviewer subagent to review my changes.”  ￼

⸻

2) Create the Codex agents (profiles = roles)

Codex doesn’t use .claude/agents/. Instead, it uses `.codex/config.toml` when `CODEX_HOME` is set to the repo, and you can define profiles under [profiles.<name>] and run them via codex --profile <name>.  ￼

Add these profiles to `.codex/config.toml`

# .codex/config.toml
model = "gpt-5-codex"
approval_policy = "on-request"
sandbox_mode = "workspace-write"
model_reasoning_effort = "medium"

# Founder Lens / Requirements killer
[profiles.founder]
model = "gpt-5-pro"
model_reasoning_effort = "high"
approval_policy = "never"
sandbox_mode = "read-only"

# Planner: produces the smallest plan
[profiles.planner]
model = "gpt-5-codex"
model_reasoning_effort = "high"
approval_policy = "never"
sandbox_mode = "read-only"

# Reviewer: correctness + simplicity + spec mapping
[profiles.reviewer]
model = "gpt-5-pro"
model_reasoning_effort = "high"
approval_policy = "never"
sandbox_mode = "read-only"

# Security reviewer: threat model + risky diff detection
[profiles.security]
model = "gpt-5-pro"
model_reasoning_effort = "high"
approval_policy = "never"
sandbox_mode = "read-only"

# Integrator: can propose merge sequencing; keep it cautious
[profiles.integrator]
model = "gpt-5-codex"
model_reasoning_effort = "medium"
approval_policy = "on-request"
sandbox_mode = "workspace-write"

Why this works:
	•	Profiles are officially supported and designed to bundle settings like model + reasoning effort + approvals + sandboxing.  ￼
	•	Sandbox/approvals are core safety controls for Codex command execution.  ￼

⸻

3) “Creating” the agents isn’t enough — you need a repeatable invocation

To make these roles real (and scalable), use Codex exec for scripted runs. Codex supports codex exec for non-interactive work and can write the final assistant output to a file (--output-last-message).  ￼

Example: generate a plan file for task bd-a1b2:

codex exec --profile planner -C . \
  --output-last-message docs/ai/plans/bd-a1b2.md \
  - <<'PROMPT'
Read docs/spec/Interface-Pack.md, docs/testing/Contract-Test-Checklist.md,
docs/policies/CI-Gating-Policy.md, docs/policies/Engineering-Rules.md.

Create the SMALLEST plan for task bd-a1b2 in the repo plan template format.
Must include:
- Founder Lens audit (Musk 5-step) + explicit deletions
- File allowlist
- Test plan derived from the contract checklist
- Security preflight checklist
End with: Status: APPROVED? (Only if the plan is truly minimal and testable)
PROMPT

Example: run reviewer and security reviewer into files:

codex exec --profile reviewer -C . \
  --output-last-message docs/ai/reviews/bd-a1b2.review.md \
  "Review task bd-a1b2: read plan+report; inspect git diff vs main; output MUST/SHOULD/NICE + deletions + test audit."

codex exec --profile security -C . \
  --output-last-message docs/ai/reviews/bd-a1b2.security.md \
  "Security review task bd-a1b2: threat model, risky diffs, unsafe defaults, secrets/logging."

This is how Codex becomes multiple “agents”: same tool, different profile + different output contract.  ￼

⸻

4) The key mental model (this fixes the confusion)

Roles vs instances
	•	You “create” 6 roles once (the files + profiles above).
	•	Then you spawn N instances by running:
	•	N worktrees (implementer instances)
	•	N codex exec --profile planner (planner instances)
	•	N codex exec --profile reviewer/security (review instances)

That’s how you get 10 → 1000+ parallelism without inventing 1000 role definitions.

Also: AGENTS.md is not where Claude subagents live
	•	AGENTS.md is a policy/constitution that Codex reads as custom instructions.  ￼
	•	.claude/agents/*.md is where Claude Code subagents live.  ￼

Different systems, same factory.

⸻

If you apply the steps above, you’ll have a literal, concrete “agent team” in your repo: Claude has named subagents, Codex has named role profiles, and each role has a defined artifact output (plan/report/review) so you can run this at scale without reading diffs line-by-line.
