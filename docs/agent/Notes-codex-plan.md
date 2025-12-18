How the harness works (conceptually)

  - You run a “two-brain” factory:
      - Codex = control plane: decomposes work, writes plans/reviews, does security+diff audits, decides merge
        order. It should operate read-only most of the time.
      - Claude = data plane: implements only what an approved plan allows, inside an isolated worktree, and
        produces evidence (RED→GREEN→PROVE).
  - The unit of parallelism is a Task ID (e.g., bd-a1b2). Every task produces three auditable artifacts:
      - docs/ai/plans/<ID>.md (plan + allowlist + tests)
      - docs/ai/reports/<ID>.md (commands + outputs proving RED/GREEN/PROVE)
      - docs/ai/reviews/<ID>.md (Codex correctness + security verdicts)

  The minimal repeatable loop (per task)

  1. Plan (Codex): reads docs/product/Subluminal-Design.md + docs/spec/Interface-Pack.md +
     docs/spec/Test-Manifest.md + docs/testing/Contract-Test-Checklist.md + docs/policies/CI-Gating-Policy.md +
     docs/policies/Engineering-Rules.md, writes a plan (≤6 steps) with explicit file allowlist + explicit test
     IDs to satisfy.
  2. Approve (you): you decide whether the plan is acceptable (in practice, this is the main “founder control
     point”).
  3. Implement (Claude, in worktrees/<ID>): write the failing spec-derived test first (RED), implement minimal
     change (GREEN), break-and-confirm test catches it (PROVE), write the report with command output.
  4. Review (Codex): reads plan+report+diff; writes review and security verdicts.
  5. Fix (Claude): only addresses review findings (still constrained by allowlist or an updated plan).
  6. Gate + merge (Integrator role): CI enforces tests + formatting + “artifacts exist + contain required
     sections”; merges in dependency order.

  How you scale to 5–10 agents without chaos

  - Create 5–10 task worktrees and run one Claude implementer per worktree (parallel).
  - Run Codex roles (planner/reviewer/security) as many instances writing outputs into the task’s artifact
    files (parallel).
  - Prevent merge-conflict thrash by enforcing track boundaries (from docs/policies/Engineering-Rules.md) + the plan
    allowlist:
      - Each task declares its track (A1/A2/B/C/…) and must not cross tracks without an explicit dependency/
        coordination note.
  - Keep merges mostly serialized via an integrator/merge-queue step (parallel implementation, ordered
    integration).

  Why this becomes reusable on other projects

  - The reusable part is the artifact contract + gating (task IDs, plan/report/review, allowlists, evidence
    requirements, CI checks).
  - The project-specific part is just the “spec backbone” (your Interface Pack + test checklist/manifest +
    gating policy) and the track map.
