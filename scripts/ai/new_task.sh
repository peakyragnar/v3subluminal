#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage: scripts/ai/new_task.sh <TASK_ID> "<TITLE>" [--base <ref>]

Deprecated wrapper for scripts/ai/start_task.sh (use that instead).
This remains for compatibility when creating non-Beads tasks with an explicit title.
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

args=("$task_id" --no-beads --title "$title" --skip-block-check)
if [[ -n "$base_ref" ]]; then
  args+=(--base "$base_ref")
fi
exec scripts/ai/start_task.sh "${args[@]}"
