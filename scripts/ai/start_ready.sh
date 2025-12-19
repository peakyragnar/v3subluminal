#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage:
  scripts/ai/start_ready.sh [options]

Starts work from the Beads ready queue.

Phases:
  scaffold (default): create worktrees + artifacts only
  implement: launch tmux+Claude for tasks with APPROVED plans and non-overlapping Touches

Options:
  -n <N>                 Max number of tasks to start (default: 1)
  --phase <phase>        scaffold|implement (default: scaffold)
  --base <ref>           Base git ref for new branches (default: master|main|HEAD)
  --tmux                 In implement phase, create tmux sessions
  --attach               Attach to the first created tmux session (implement phase)
  --dry-run              Print what would be started, but do nothing

Notes:
- This command uses Beads dependencies as the source of truth (`bd ready`).
- Implement phase requires:
  - `worktrees/<TASK_ID>/docs/ai/plans/<TASK_ID>.md` exists
  - Plan contains `Status: APPROVED`
  - Plan contains `Touches (exclusive paths):` with at least one non-placeholder entry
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

extract_touches() {
  local plan_path="$1"
  awk '
    $0 ~ /^Touches \(exclusive paths\):/ { in_section=1; next }
    in_section && $0 ~ /^$/ { exit }
    in_section && $0 ~ /^## / { exit }
    in_section && $0 ~ /^- / {
      sub(/^- /,"")
      gsub(/`/,"")
      sub(/[[:space:]].*$/,"")
      if (length($0) > 0) print
    }
  ' "$plan_path"
}

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  usage
  exit 0
fi

n="1"
phase="scaffold"
base_ref=""
use_tmux="0"
attach_first="0"
dry_run="0"

while [[ $# -gt 0 ]]; do
  case "$1" in
    -n)
      n="${2:-}"
      shift 2
      ;;
    --phase)
      phase="${2:-}"
      shift 2
      ;;
    --base)
      base_ref="${2:-}"
      shift 2
      ;;
    --tmux)
      use_tmux="1"
      shift
      ;;
    --attach)
      attach_first="1"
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

[[ "$phase" == "scaffold" || "$phase" == "implement" ]] || die "--phase must be scaffold|implement"

have_cmd bd || die "bd not found; install Beads first."
py="$(python_cmd)" || die "python3/python not found (needed to parse bd --json output)."

repo_root="$(git rev-parse --show-toplevel)"
cd "$repo_root"

ready_json="$(bd_cmd ready --label task --json)"

ids="$(
  printf '%s' "$ready_json" | "$py" -c '
import json,sys
items=json.load(sys.stdin)
# Keep Beads ordering (priority ascending) as returned by bd ready.
for it in items:
  print(it.get("id",""))
'
)"

started="0"
first_session=""
used_touches_tmp="$(mktemp)"
trap 'rm -f "$used_touches_tmp"' EXIT

for id in $ids; do
  [[ -n "$id" ]] || continue
  if [[ "$started" -ge "$n" ]]; then
    break
  fi

  if [[ "$phase" == "scaffold" ]]; then
    if [[ "$dry_run" == "1" ]]; then
      echo "would scaffold: $id"
    else
      args=("$id")
      if [[ -n "$base_ref" ]]; then
        args+=(--base "$base_ref")
      fi
      scripts/ai/start_task.sh "${args[@]}"
    fi
    started=$((started + 1))
    continue
  fi

  # implement phase
  plan_path="worktrees/$id/docs/ai/plans/$id.md"
  if [[ ! -f "$plan_path" ]]; then
    continue
  fi
  if ! grep -Eq '^Status:[[:space:]]*APPROVED([[:space:]]|$)' "$plan_path"; then
    continue
  fi

  touches="$(extract_touches "$plan_path" || true)"
  if [[ -z "$touches" ]]; then
    continue
  fi
  if printf '%s\n' "$touches" | grep -q '<'; then
    # still a placeholder (e.g., <touch-group>)
    continue
  fi

  overlap="0"
  while IFS= read -r t; do
    [[ -n "$t" ]] || continue
    if grep -Fxq "$t" "$used_touches_tmp"; then
      overlap="1"
      break
    fi
  done <<< "$touches"

  if [[ "$overlap" == "1" ]]; then
    continue
  fi

  # Reserve touches.
  printf '%s\n' "$touches" >>"$used_touches_tmp"

  if [[ "$dry_run" == "1" ]]; then
    echo "would launch implementer: $id (touches: $(printf '%s' "$touches" | tr '\n' ' '))"
  else
    args=("$id" --tmux --launch-claude)
    if [[ -n "$base_ref" ]]; then
      args+=(--base "$base_ref")
    fi
    if [[ "$started" == "0" && "$attach_first" == "1" ]]; then
      args+=(--attach)
    fi
    if [[ "$use_tmux" != "1" ]]; then
      die "implement phase requires --tmux (so each task has a dedicated tmux session)."
    fi
    output="$(scripts/ai/start_task.sh "${args[@]}")"
    printf '%s\n' "$output"
    if [[ -z "$first_session" ]]; then
      first_session="$(
        printf '%s\n' "$output" | sed -n -E 's/^tmux session:[[:space:]]*//p' | head -n 1
      )"
    fi
  fi

  started=$((started + 1))
done

if [[ "$phase" == "implement" && "$dry_run" != "1" && "$attach_first" == "1" && -n "$first_session" ]]; then
  tmux attach -t "$first_session"
fi

echo "started: $started"
