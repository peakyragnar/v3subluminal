#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage: scripts/ai/new_task.sh <TASK_ID> "<TITLE>" [--base <ref>]

Creates:
- Branch: ai/<TASK_ID>
- Worktree: worktrees/<TASK_ID>
- Artifacts from templates:
  - docs/ai/plans/<TASK_ID>.md
  - docs/ai/reports/<TASK_ID>.md
  - docs/ai/reviews/<TASK_ID>.correctness.md
  - docs/ai/reviews/<TASK_ID>.security.md
  - docs/ai/merges/<TASK_ID>.md
  - docs/ai/prove/<TASK_ID>.patch
USAGE
}

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  usage
  exit 0
fi

task_id="${1:-}"
title="${2:-}"
shift 2 || true

base_ref=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --base)
      base_ref="${2:-}"
      shift 2
      ;;
    *)
      echo "Unknown argument: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

if [[ -z "$task_id" || -z "$title" ]]; then
  usage >&2
  exit 2
fi

repo_root="$(git rev-parse --show-toplevel)"
cd "$repo_root"

if [[ -z "$base_ref" ]]; then
  base_ref="$(git rev-parse --abbrev-ref HEAD)"
fi

mkdir -p worktrees
mkdir -p docs/ai/{plans,reports,reviews,merges,prove,templates}

copy_from_template() {
  local template_path="$1"
  local out_path="$2"

  if [[ -e "$out_path" ]]; then
    echo "Refusing to overwrite existing file: $out_path" >&2
    exit 1
  fi

  cp "$template_path" "$out_path"
  perl -0777 -i -pe "s/<TASK_ID>/$task_id/g; s/<TITLE>/$title/g" "$out_path"
}

copy_from_template "docs/ai/templates/PLAN.template.md" "docs/ai/plans/$task_id.md"
copy_from_template "docs/ai/templates/REPORT.template.md" "docs/ai/reports/$task_id.md"
copy_from_template "docs/ai/templates/REVIEW.correctness.template.md" "docs/ai/reviews/$task_id.correctness.md"
copy_from_template "docs/ai/templates/REVIEW.security.template.md" "docs/ai/reviews/$task_id.security.md"
copy_from_template "docs/ai/templates/MERGE_PACKET.template.md" "docs/ai/merges/$task_id.md"

prove_patch="docs/ai/prove/$task_id.patch"
if [[ -e "$prove_patch" ]]; then
  echo "Refusing to overwrite existing file: $prove_patch" >&2
  exit 1
fi
touch "$prove_patch"

worktree_path="worktrees/$task_id"
branch_name="ai/$task_id"

if [[ -e "$worktree_path" ]]; then
  echo "Worktree path already exists: $worktree_path" >&2
  exit 1
fi

git worktree add -b "$branch_name" "$worktree_path" "$base_ref"

cat <<EOF
Task scaffold created:
- Branch:   $branch_name
- Worktree: $worktree_path
- Plan:     docs/ai/plans/$task_id.md

Next:
1) Codex (planner) writes and approves the plan in docs/ai/plans/$task_id.md
2) Claude implements in $worktree_path and fills docs/ai/reports/$task_id.md + docs/ai/prove/$task_id.patch
3) Codex writes reviews in docs/ai/reviews/$task_id.*.md
4) Integrator writes docs/ai/merges/$task_id.md
EOF

