#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage:
  scripts/ai/status.sh [options]

Options:
  --task <TASK_ID>   Show status for a single task
  --no-ready         Skip showing bd ready queue
USAGE
}

die() {
  echo "Error: $*" >&2
  exit 1
}

have_cmd() {
  command -v "$1" >/dev/null 2>&1
}

python_cmd() {
  if have_cmd python3; then
    echo python3
    return 0
  fi
  if have_cmd python; then
    echo python
    return 0
  fi
  return 1
}

beads_args=()
if [[ "${BEADS_NO_DAEMON:-1}" == "1" ]]; then
  beads_args+=(--no-daemon)
fi

bd_cmd() {
  bd "${beads_args[@]}" "$@"
}

task_id=""
show_ready="1"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --task)
      task_id="${2:-}"
      shift 2
      ;;
    --no-ready)
      show_ready="0"
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      die "Unknown argument: $1"
      ;;
  esac
done

have_cmd bd || die "bd not found; install Beads first."
py="$(python_cmd)" || die "python3/python not found (needed to parse bd --json output)."

common_dir="$(git rev-parse --git-common-dir)"
repo_root="$(cd "$common_dir/.." && pwd)"
cd "$repo_root"

if [[ "$show_ready" == "1" ]]; then
  echo "Ready queue:"
  bd_cmd ready --label task || true
  echo
fi

if have_cmd tmux; then
  tmux_out="$(tmux ls 2>/dev/null || true)"
  if [[ -n "$tmux_out" ]]; then
    echo "tmux sessions:"
    printf '%s\n' "$tmux_out"
    echo
  fi
fi

if [[ -n "$task_id" ]]; then
  ids="$task_id"
else
  ids="$(bd_cmd list --label task --json | "$py" -c 'import json,sys; items=json.load(sys.stdin); print("\n".join([i.get("id","") for i in items if i.get("status") != "closed"]))')"
fi

if [[ -z "$ids" ]]; then
  echo "No open tasks found."
  exit 0
fi

echo "Task artifacts:"
for id in $ids; do
  wt="$repo_root/worktrees/$id"
  plan="$wt/docs/ai/plans/$id.md"
  report="$wt/docs/ai/reports/$id.md"
  review_c="$wt/docs/ai/reviews/$id.correctness.md"
  review_s="$wt/docs/ai/reviews/$id.security.md"
  merge="$wt/docs/ai/merges/$id.md"
  prove="$wt/docs/ai/prove/$id.patch"

  wt_flag="no"
  [[ -d "$wt" ]] && wt_flag="yes"

  plan_status="missing"
  if [[ -f "$plan" ]]; then
    plan_status="$(awk -F': ' '/^Status:/ {print $2; exit}' "$plan" | tr -d '\r')"
    [[ -n "$plan_status" ]] || plan_status="present"
  fi

  report_flag="no"
  [[ -f "$report" ]] && report_flag="yes"

  reviews_flag="no"
  [[ -f "$review_c" && -f "$review_s" ]] && reviews_flag="yes"

  merge_flag="no"
  [[ -f "$merge" ]] && merge_flag="yes"

  prove_flag="no"
  [[ -f "$prove" ]] && prove_flag="yes"

  echo "$id wt=$wt_flag plan=$plan_status report=$report_flag reviews=$reviews_flag merge=$merge_flag prove=$prove_flag"
done
