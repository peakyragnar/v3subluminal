#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage:
  scripts/ai/orchestrate.sh <TASK_ID> [options]

Phases:
  --phase plan|implement|review|merge|all   (default: all)

Options:
  --planner-profile <name>   Codex planner profile (default: planner)
  --reviewer-profile <name>  Codex reviewer profile (default: reviewer)
  --security-profile <name>  Codex security profile (default: security)
  --integrator-profile <name> Codex integrator profile (default: integrator)
  --claude-agent <name>      Claude agent name (default: implementer)
  --claude-permission <mode> Claude permission mode (default: dontAsk)
  --tmux                     Launch tmux session for implement phase
  --attach                   Attach to tmux session (implement phase)
  --dry-run                  Print commands without executing
USAGE
}

die() {
  echo "Error: $*" >&2
  exit 1
}

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  usage
  exit 0
fi

task_id="${1:-}"
shift || true
[[ -n "$task_id" ]] || { usage >&2; exit 2; }

phase="all"
planner_profile="planner"
reviewer_profile="reviewer"
security_profile="security"
integrator_profile="integrator"
claude_agent="implementer"
claude_permission="dontAsk"
use_tmux="0"
attach="0"
dry_run="0"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --phase)
      phase="${2:-}"
      shift 2
      ;;
    --planner-profile)
      planner_profile="${2:-}"
      shift 2
      ;;
    --reviewer-profile)
      reviewer_profile="${2:-}"
      shift 2
      ;;
    --security-profile)
      security_profile="${2:-}"
      shift 2
      ;;
    --integrator-profile)
      integrator_profile="${2:-}"
      shift 2
      ;;
    --claude-agent)
      claude_agent="${2:-}"
      shift 2
      ;;
    --claude-permission)
      claude_permission="${2:-}"
      shift 2
      ;;
    --tmux)
      use_tmux="1"
      shift
      ;;
    --attach)
      attach="1"
      shift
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

case "$phase" in
  plan|implement|review|merge|all) ;;
  *) die "--phase must be plan|implement|review|merge|all" ;;
esac

repo_root="$(git rev-parse --show-toplevel)"
cd "$repo_root"

run_cmd() {
  if [[ "$dry_run" == "1" ]]; then
    printf 'would run: %q ' "$@"
    printf '\n'
    return 0
  fi
  "$@"
}

run_plan() {
  run_cmd scripts/ai/start_task.sh "$task_id" --mark-in-progress
  run_cmd scripts/ai/run_codex.sh plan "$task_id" --profile "$planner_profile"
}

run_implement() {
  args=("$task_id")
  if [[ "$use_tmux" == "1" ]]; then
    args+=(--tmux)
    if [[ "$attach" == "1" ]]; then
      args+=(--attach)
    fi
    args+=(--launch-claude)
    args+=(--claude-arg --agent --claude-arg "$claude_agent")
    args+=(--claude-arg --permission-mode --claude-arg "$claude_permission")
  fi
  run_cmd scripts/ai/start_task.sh "${args[@]}"
}

run_review() {
  run_cmd scripts/ai/run_codex.sh review "$task_id" --profile "$reviewer_profile"
  run_cmd scripts/ai/run_codex.sh security "$task_id" --profile "$security_profile"
}

run_merge() {
  run_cmd scripts/ai/run_codex.sh merge "$task_id" --profile "$integrator_profile"
}

case "$phase" in
  plan)
    run_plan
    ;;
  implement)
    run_implement
    ;;
  review)
    run_review
    ;;
  merge)
    run_merge
    ;;
  all)
    run_plan
    run_implement
    echo "Next: run review/merge after implementation completes."
    ;;
 esac
