#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage:
  scripts/ai/start_task.sh <TASK_ID> [options]

Scaffolds a task in an isolated worktree:
- Branch:   ai/<TASK_ID>
- Worktree: worktrees/<TASK_ID>
- Artifacts from templates (in the worktree):
  - docs/ai/plans/<TASK_ID>.md
  - docs/ai/reports/<TASK_ID>.md
  - docs/ai/reviews/<TASK_ID>.correctness.md
  - docs/ai/reviews/<TASK_ID>.security.md
  - docs/ai/merges/<TASK_ID>.md
  - docs/ai/prove/<TASK_ID>.patch

By default, this command:
- Uses Beads (bd) to fetch the title and dependencies.
- Refuses to run if the Beads issue is blocked (has open dependencies).

Options:
  --base <ref>              Base git ref for new branch (default: master|main|HEAD)
  --title "<TITLE>"         Override title (used if Beads is unavailable)
  --no-beads                Do not query Beads; requires --title
  --skip-block-check        Allow scaffolding even if the Beads issue is blocked
  --mark-in-progress        Set Beads issue status to in_progress after scaffolding
  --no-commit               Do not create the scaffold commit in ai/<TASK_ID>

  --tmux                    Create a tmux session with 2 panes (claude + tail report)
  --tmux-session <name>     tmux session name (default: sanitized TASK_ID)
  --attach                  Attach to the tmux session after creating it
  --launch-claude           In the tmux pane, run: claude --permission-mode acceptEdits --verbose
  --claude-arg <arg>        Additional arg passed to claude (repeatable)

Examples:
  scripts/ai/start_task.sh bd-c7t.2
  scripts/ai/start_task.sh bd-c7t.2 --tmux --launch-claude --attach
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

sanitize_tmux_session() {
  local raw="$1"
  printf '%s' "$raw" | tr '.:/ -' '_____' | tr -cd '[:alnum:]_'
}

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  usage
  exit 0
fi

task_id="${1:-}"
shift || true
[[ -n "$task_id" ]] || { usage >&2; exit 2; }

base_ref=""
title=""
use_beads="1"
skip_block_check="0"
mark_in_progress="0"
no_commit="0"

use_tmux="0"
tmux_session=""
tmux_attach="0"
launch_claude="0"
claude_args=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    --base)
      base_ref="${2:-}"
      shift 2
      ;;
    --title)
      title="${2:-}"
      shift 2
      ;;
    --no-beads)
      use_beads="0"
      shift
      ;;
    --skip-block-check)
      skip_block_check="1"
      shift
      ;;
    --mark-in-progress)
      mark_in_progress="1"
      shift
      ;;
    --no-commit)
      no_commit="1"
      shift
      ;;
    --tmux)
      use_tmux="1"
      shift
      ;;
    --tmux-session)
      tmux_session="${2:-}"
      shift 2
      ;;
    --attach)
      tmux_attach="1"
      shift
      ;;
    --launch-claude)
      launch_claude="1"
      shift
      ;;
    --claude-arg)
      claude_args+=("${2:-}")
      shift 2
      ;;
    *)
      die "Unknown argument: $1"
      ;;
  esac
done

repo_root="$(git rev-parse --show-toplevel)"
cd "$repo_root"

git_common_dir="$(git rev-parse --git-common-dir)"
if [[ "$git_common_dir" != /* ]]; then
  git_common_dir="$repo_root/$git_common_dir"
fi
common_root="$(cd "$(dirname "$git_common_dir")" && pwd -P)"
claude_config_dir="${CLAUDE_CONFIG_DIR:-$common_root/.claude/.config}"

if [[ -z "$base_ref" ]]; then
  if git show-ref --verify --quiet refs/heads/master; then
    base_ref="master"
  elif git show-ref --verify --quiet refs/heads/main; then
    base_ref="main"
  else
    base_ref="$(git rev-parse --abbrev-ref HEAD)"
  fi
fi

issue_json=""
track="UNKNOWN"
bd_depends_list="- none"

if [[ "$use_beads" == "1" ]]; then
  have_cmd bd || die "bd is not installed (or not on PATH). Use --no-beads --title \"...\" as a fallback."
  issue_json="$(bd_cmd show "$task_id" --json 2>/dev/null || true)"
  [[ -n "$issue_json" && "$issue_json" != "[]" ]] || die "Beads issue not found: $task_id"

  py="$(python_cmd)" || die "python3/python not found (needed to parse bd --json output)."

  if [[ -z "$title" ]]; then
    title="$(printf '%s' "$issue_json" | "$py" -c 'import json,sys; d=json.load(sys.stdin); i=d[0] if isinstance(d,list) else d; print(i.get("title",""))')"
  fi

  track="$(printf '%s' "$issue_json" | "$py" -c '
import json,sys
d=json.load(sys.stdin)
i=d[0] if isinstance(d,list) else d
labels=i.get("labels",[]) or []
tracks=[l.split(":",1)[1] for l in labels if l.startswith("track:")]
print("/".join(tracks) if tracks else "UNKNOWN")
')"

  if [[ "$skip_block_check" != "1" ]]; then
    blocked="$(
      printf '%s' "$issue_json" | "$py" -c '
import json,sys
d=json.load(sys.stdin)
i=d[0] if isinstance(d,list) else d
deps=i.get("dependencies",[]) or []
open_deps=[dep.get("id","") for dep in deps if dep.get("status") != "closed"]
print("\n".join([x for x in open_deps if x]))
'
    )"
    if [[ -n "$blocked" ]]; then
      echo "Task is blocked by open dependencies:" >&2
      printf '%s\n' "$blocked" >&2
      exit 1
    fi
  fi

  bd_depends_list="$(
    printf '%s' "$issue_json" | "$py" -c '
import json,sys
d=json.load(sys.stdin)
i=d[0] if isinstance(d,list) else d
deps=i.get("dependencies",[]) or []
if not deps:
  print("- none")
else:
  for dep in deps:
    dep_id=dep.get("id","")
    dep_status=dep.get("status","")
    if dep_id:
      print(f"- {dep_id} (status={dep_status})")
'
  )"
fi

[[ -n "$title" ]] || die "Missing title. Either install Beads and use a Beads task id, or pass --title \"...\" with --no-beads."

branch_name="ai/$task_id"
worktree_path="worktrees/$task_id"

mkdir -p worktrees

if [[ ! -d "$worktree_path" ]]; then
  if git show-ref --verify --quiet "refs/heads/$branch_name"; then
    git worktree add "$worktree_path" "$branch_name"
  else
    git worktree add -b "$branch_name" "$worktree_path" "$base_ref"
  fi
fi

worktree_abs="$(cd "$worktree_path" && pwd)"

human_owner="${AI_HUMAN_OWNER:-${USER:-unknown}}"
touches_list="- <touch-group>"

scaffold_artifacts() {
  local wt="$1"
  local id="$2"
  local t="$3"

  cd "$wt"

  mkdir -p docs/ai/{plans,reports,reviews,merges,prove}

  copy_from_template() {
    local template_path="$1"
    local out_path="$2"

    if [[ -e "$out_path" ]]; then
      return 0
    fi

    cp "$template_path" "$out_path"
    TASK_ID="$id" \
      TITLE="$t" \
      TRACK="$track" \
      HUMAN_OWNER="$human_owner" \
      BD_DEPENDS_LIST="$bd_depends_list" \
      TOUCHES_LIST="$touches_list" \
      perl -0777 -i -pe '
        s/<TASK_ID>/$ENV{TASK_ID}/g;
        s/<TITLE>/$ENV{TITLE}/g;
        s/<TRACK>/$ENV{TRACK}/g;
        s/<HUMAN_OWNER>/$ENV{HUMAN_OWNER}/g;
        s/<BD_DEPENDS_LIST>/$ENV{BD_DEPENDS_LIST}/g;
        s/<TOUCHES_LIST>/$ENV{TOUCHES_LIST}/g;
      ' "$out_path"
  }

  copy_from_template "docs/ai/templates/PLAN.template.md" "docs/ai/plans/$id.md"
  copy_from_template "docs/ai/templates/REPORT.template.md" "docs/ai/reports/$id.md"
  copy_from_template "docs/ai/templates/REVIEW.correctness.template.md" "docs/ai/reviews/$id.correctness.md"
  copy_from_template "docs/ai/templates/REVIEW.security.template.md" "docs/ai/reviews/$id.security.md"
  copy_from_template "docs/ai/templates/MERGE_PACKET.template.md" "docs/ai/merges/$id.md"

  local prove_patch="docs/ai/prove/$id.patch"
  if [[ ! -e "$prove_patch" ]]; then
    touch "$prove_patch"
  fi
}

scaffold_artifacts "$worktree_abs" "$task_id" "$title"

if [[ "$no_commit" != "1" ]]; then
  cd "$worktree_abs"
  if ! git diff --quiet --; then
    git add \
      "docs/ai/plans/$task_id.md" \
      "docs/ai/reports/$task_id.md" \
      "docs/ai/reviews/$task_id.correctness.md" \
      "docs/ai/reviews/$task_id.security.md" \
      "docs/ai/merges/$task_id.md" \
      "docs/ai/prove/$task_id.patch"
    git commit -m "task: scaffold $task_id"
  fi
fi

if [[ "$use_beads" == "1" && "$mark_in_progress" == "1" ]]; then
  bd_cmd update "$task_id" --status in_progress >/dev/null
fi

if [[ "$use_tmux" == "1" ]]; then
  have_cmd tmux || die "tmux not found; install tmux or run without --tmux."
  session="${tmux_session:-$(sanitize_tmux_session "$task_id")}"
  [[ -n "$session" ]] || die "Failed to derive tmux session name."

  if ! tmux has-session -t "$session" 2>/dev/null; then
    tmux new-session -d -s "$session" -c "$worktree_abs"
    tmux rename-window -t "$session":0 "$task_id"
    tmux split-window -h -t "$session":0 -c "$worktree_abs"

    tmux send-keys -t "$session":0.1 "cd \"$worktree_abs\" && tail -F \"docs/ai/reports/$task_id.md\"" C-m

    if [[ "$launch_claude" == "1" ]]; then
      have_cmd claude || die "claude not found; install Claude Code or run without --launch-claude."
      mkdir -p "$claude_config_dir"
      cmd=(claude --permission-mode acceptEdits --verbose)
      if [[ ${#claude_args[@]} -gt 0 ]]; then
        cmd+=("${claude_args[@]}")
      fi
      tmux send-keys -t "$session":0.0 "cd \"$worktree_abs\" && CLAUDE_CONFIG_DIR=\"$claude_config_dir\" ${cmd[*]}" C-m
    fi
  fi

  echo "tmux session: $session"
  echo "worktree: $worktree_abs"
  if [[ "$tmux_attach" == "1" ]]; then
    tmux attach -t "$session"
  fi
else
  cat <<EOF
Task scaffolded:
- Task:     $task_id
- Branch:   $branch_name
- Worktree: $worktree_abs

Next:
1) Codex writes + approves the plan: docs/ai/plans/$task_id.md
2) Claude implements in the worktree and fills:
   - docs/ai/reports/$task_id.md
   - docs/ai/prove/$task_id.patch
EOF
fi
