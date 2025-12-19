#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage:
  scripts/ai/run_codex.sh <plan|review|security|merge> <TASK_ID> [options]

Runs Codex in a fixed role and writes output to the task artifact file.

Options:
  --profile <name>         Codex profile (optional)
  --model <name>           Codex model override (optional)
  --config <key=value>     Codex config override (repeatable)
  --cd <dir>               Working directory (default: worktree if it exists)
  --base <ref>             Base ref for diffs (default: master|main if present)
  --dry-run                Print the command that would run, but do nothing
USAGE
}

die() {
  echo "Error: $*" >&2
  exit 1
}

have_cmd() {
  command -v "$1" >/dev/null 2>&1
}

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  usage
  exit 0
fi

role="${1:-}"
task_id="${2:-}"
shift 2 || true

[[ -n "$role" && -n "$task_id" ]] || { usage >&2; exit 2; }

profile=""
model=""
workdir=""
base_ref=""
dry_run="0"
config_args=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    --profile)
      profile="${2:-}"
      shift 2
      ;;
    --model)
      model="${2:-}"
      shift 2
      ;;
    --config)
      config_args+=("${2:-}")
      shift 2
      ;;
    --cd)
      workdir="${2:-}"
      shift 2
      ;;
    --base)
      base_ref="${2:-}"
      shift 2
      ;;
    --dry-run)
      dry_run="1"
      shift
      ;;
    *)
      die "Unknown argument: $1"
      ;;
  esac
done

have_cmd codex || die "codex not found (install Codex CLI first)."

repo_root="$(git rev-parse --show-toplevel)"
cd "$repo_root"

git_common_dir="$(git rev-parse --git-common-dir)"
if [[ "$git_common_dir" != /* ]]; then
  git_common_dir="$repo_root/$git_common_dir"
fi
common_root="$(cd "$(dirname "$git_common_dir")" && pwd -P)"
codex_home="${CODEX_HOME:-$common_root/.codex}"
export CODEX_HOME="$codex_home"

if [[ -z "$base_ref" ]]; then
  if git show-ref --verify --quiet refs/heads/master; then
    base_ref="master"
  elif git show-ref --verify --quiet refs/heads/main; then
    base_ref="main"
  fi
fi

worktree_dir="$repo_root/worktrees/$task_id"
if [[ -z "$workdir" ]]; then
  if [[ -d "$worktree_dir" ]]; then
    workdir="$worktree_dir"
  else
    workdir="$repo_root"
  fi
fi
[[ -d "$workdir" ]] || die "workdir does not exist: $workdir"

plan_path="$workdir/docs/ai/plans/$task_id.md"
report_path="$workdir/docs/ai/reports/$task_id.md"
review_correctness_path="$workdir/docs/ai/reviews/$task_id.correctness.md"
review_security_path="$workdir/docs/ai/reviews/$task_id.security.md"
merge_packet_path="$workdir/docs/ai/merges/$task_id.md"
prove_patch_path="$workdir/docs/ai/prove/$task_id.patch"

template_plan="$repo_root/docs/ai/templates/PLAN.template.md"
template_review_correctness="$repo_root/docs/ai/templates/REVIEW.correctness.template.md"
template_review_security="$repo_root/docs/ai/templates/REVIEW.security.template.md"
template_merge="$repo_root/docs/ai/templates/MERGE_PACKET.template.md"

case "$role" in
  plan)
    out_path="$plan_path"
    template_path="$template_plan"
    ;;
  review)
    out_path="$review_correctness_path"
    template_path="$template_review_correctness"
    ;;
  security)
    out_path="$review_security_path"
    template_path="$template_review_security"
    ;;
  merge)
    out_path="$merge_packet_path"
    template_path="$template_merge"
    ;;
  *)
    die "Role must be one of: plan, review, security, merge"
    ;;
esac

[[ -f "$template_path" ]] || die "Missing template: $template_path"
[[ -f "$out_path" ]] || die "Missing task artifact (run start_task.sh first): $out_path"

require_file() {
  local path="$1"
  [[ -f "$path" ]] || die "Missing required input: $path"
}

case "$role" in
  plan)
    ;;
  review|security)
    require_file "$plan_path"
    require_file "$report_path"
    require_file "$prove_patch_path"
    ;;
  merge)
    require_file "$plan_path"
    require_file "$report_path"
    require_file "$review_correctness_path"
    require_file "$review_security_path"
    require_file "$prove_patch_path"
    ;;
esac

base_ref_note="Use git diff ${base_ref}...HEAD for changed files and allowlist checks."
if [[ -z "$base_ref" ]]; then
  base_ref_note="Use git diff --stat and git diff HEAD~1..HEAD for changed files if needed."
fi

prompt_plan() {
  cat <<EOF
You are Codex Planner. Follow AGENTS.md and fill the task plan.

Task ID: $task_id
Workdir: $workdir
${base_ref:+Base ref: $base_ref}

Instructions:
- Read AGENTS.md and the template at $template_path.
- Read and update the existing plan file at $out_path (preserve the title line).
- Fill all placeholders with concrete, spec-backed content.
- The plan must be <= 6 steps and set Status: APPROVED only if ready.
- Populate Depends on (Beads), Touches (exclusive paths), Files (allowlist), and Spec/Test mappings.
- If this is a harness-only task (no product behavior change), cite Interface-Pack §0 (Compatibility rules) and use checklist IDs: "N/A (harness task)".
- Avoid reading large documents unless essential; prefer the plan, Engineering-Rules, and harness docs.
- Do not implement code. Do not run tests.
- Output ONLY the full file contents with no commentary and no code fences.
EOF
}

prompt_review() {
  cat <<EOF
You are Codex Reviewer. Produce a correctness review.

Task ID: $task_id
Workdir: $workdir
${base_ref:+Base ref: $base_ref}

Inputs to read:
- Plan: $plan_path
- Report: $report_path
- Prove patch: $prove_patch_path
- Diff (for scope + allowlist): ${base_ref_note}

Instructions:
- Use the template at $template_path and update $out_path (preserve the title line).
- Check allowlist compliance against the diff.
- Audit spec/test mappings and RED/GREEN/PROVE evidence.
- Provide actionable findings and a minimal fix plan.
- Do not implement code. Do not run tests.
- Output ONLY the full file contents with no commentary and no code fences.
EOF
}

prompt_security() {
  cat <<EOF
You are Codex Security Reviewer. Produce a security review.

Task ID: $task_id
Workdir: $workdir
${base_ref:+Base ref: $base_ref}

Inputs to read:
- Plan: $plan_path
- Report: $report_path
- Prove patch: $prove_patch_path
- Diff (for scope + allowlist): ${base_ref_note}

Instructions:
- Use the template at $template_path and update $out_path (preserve the title line).
- Threat-model inputs/outputs, unsafe defaults, secrets/PII risks, and injection/path hazards.
- Provide actionable findings and a minimal fix plan.
- Do not implement code. Do not run tests.
- Output ONLY the full file contents with no commentary and no code fences.
EOF
}

prompt_merge() {
  cat <<EOF
You are Codex Integrator. Produce the merge packet and recommendation.

Task ID: $task_id
Workdir: $workdir
${base_ref:+Base ref: $base_ref}

Inputs to read:
- Plan: $plan_path
- Report: $report_path
- Correctness review: $review_correctness_path
- Security review: $review_security_path
- Prove patch: $prove_patch_path
- Diff (for scope + allowlist): ${base_ref_note}

Instructions:
- Use the template at $template_path and update $out_path (preserve the title line).
- Summarize scope, dependencies, touches, and files changed using the diff.
- Do not run CI/gates; set Commands run: "none" and Result: NOT_RUN unless you can cite prior results.
- Provide a clear RECOMMEND_MERGE or BLOCK with reason.
- Do not implement code. Do not run tests.
- Output ONLY the full file contents with no commentary and no code fences.
EOF
}

prompt=""
case "$role" in
  plan) prompt="$(prompt_plan)" ;;
  review) prompt="$(prompt_review)" ;;
  security) prompt="$(prompt_security)" ;;
  merge) prompt="$(prompt_merge)" ;;
esac

cmd=(codex exec -C "$workdir" -o "$out_path")
if [[ -n "$profile" ]]; then
  cmd+=(--profile "$profile")
fi
if [[ -n "$model" ]]; then
  cmd+=(--model "$model")
fi
if [[ ${#config_args[@]} -gt 0 ]]; then
  for cfg in "${config_args[@]}"; do
    cmd+=(--config "$cfg")
  done
fi
cmd+=(-)

if [[ "$dry_run" == "1" ]]; then
  printf 'Command: %q ' "${cmd[@]}"
  printf '\n'
  exit 0
fi

printf '%s' "$prompt" | "${cmd[@]}"
