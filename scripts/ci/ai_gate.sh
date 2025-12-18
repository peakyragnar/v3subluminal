#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage: scripts/ci/ai_gate.sh [--task <TASK_ID>] [--base <ref>] [--strict]

Validates the agent harness artifacts for a task.
- If --task is not provided, attempts to infer TASK_ID from branch name ai/<TASK_ID>.
- If TASK_ID cannot be determined and --strict is not set, the script exits 0 (skip).
USAGE
}

task_id=""
base_ref=""
strict="0"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --task)
      task_id="${2:-}"
      shift 2
      ;;
    --base)
      base_ref="${2:-}"
      shift 2
      ;;
    --strict)
      strict="1"
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown argument: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

repo_root="$(git rev-parse --show-toplevel)"
cd "$repo_root"

branch="$(git rev-parse --abbrev-ref HEAD)"
if [[ -z "$task_id" && "$branch" == ai/* ]]; then
  task_id="${branch#ai/}"
fi

if [[ -z "$task_id" ]]; then
  if [[ "$strict" == "1" ]]; then
    echo "TASK_ID not provided and branch is not ai/<TASK_ID> (branch=$branch)" >&2
    exit 2
  fi
  echo "ai_gate: skipping (not on ai/<TASK_ID> branch and no --task provided)."
  exit 0
fi

plan="docs/ai/plans/$task_id.md"
report="docs/ai/reports/$task_id.md"
review_correctness="docs/ai/reviews/$task_id.correctness.md"
review_security="docs/ai/reviews/$task_id.security.md"
merge_packet="docs/ai/merges/$task_id.md"
prove_patch="docs/ai/prove/$task_id.patch"

require_file() {
  local path="$1"
  if [[ ! -f "$path" ]]; then
    echo "Missing required file: $path" >&2
    exit 1
  fi
}

require_file "$plan"
require_file "$report"
require_file "$review_correctness"
require_file "$review_security"
require_file "$merge_packet"
require_file "$prove_patch"

# Use POSIX ERE (portable across macOS/BSD grep and GNU grep).
grep -Eq '^Status:[[:space:]]*APPROVED([[:space:]]|$)' "$plan" || {
  echo "Plan is not approved (expected 'Status: APPROVED'): $plan" >&2
  exit 1
}

for needle in "## Files (allowlist)" "## Tests (RED → GREEN → PROVE)"; do
  grep -Fq "$needle" "$plan" || {
    echo "Plan missing required section '$needle': $plan" >&2
    exit 1
  }
done

for needle in "## Evidence: RED → GREEN → PROVE" "### RED" "### GREEN" "### PROVE"; do
  grep -Fq "$needle" "$report" || {
    echo "Report missing required section '$needle': $report" >&2
    exit 1
  }
done

grep -Eq '^Verdict:[[:space:]]*(PASS|NEEDS_CHANGES|BLOCK)([[:space:]]|$)' "$review_correctness" || {
  echo "Correctness review missing Verdict line: $review_correctness" >&2
  exit 1
}
grep -Eq '^Verdict:[[:space:]]*(PASS|NEEDS_CHANGES|BLOCK)([[:space:]]|$)' "$review_security" || {
  echo "Security review missing Verdict line: $review_security" >&2
  exit 1
}

grep -Eq '^- Human merge approval:[[:space:]]*PENDING([[:space:]]|$)' "$merge_packet" || {
  echo "Merge packet missing 'Human merge approval: PENDING': $merge_packet" >&2
  exit 1
}

# Optional: allowlist enforcement (best-effort)
if [[ -z "$base_ref" ]]; then
  if git show-ref --verify --quiet refs/heads/master; then
    base_ref="master"
  elif git show-ref --verify --quiet refs/heads/main; then
    base_ref="main"
  fi
fi

if [[ -n "$base_ref" ]] && git show-ref --verify --quiet "refs/heads/$base_ref"; then
  changed_files="$(git diff --name-only "$base_ref"...HEAD | grep -v '^docs/ai/' | grep -v '^$' || true)"
  if [[ -n "$changed_files" ]]; then
    allowlisted_tmp="$(mktemp)"
    awk '
      $0 ~ /^## Files \(allowlist\)/ { in_allowlist=1; next }
      in_allowlist && $0 ~ /^## / { in_allowlist=0 }
      in_allowlist && $0 ~ /^- / {
        sub(/^- /,"")
        gsub(/`/,"")
        sub(/[[:space:]].*$/,"")
        if (length($0) > 0) print
      }
    ' "$plan" | sed 's/[[:space:]]*$//' >"$allowlisted_tmp"

    allowlist_allows_file() {
      local file="$1"
      local allowlist_file="$2"
      local pat=""

      while IFS= read -r pat; do
        [[ -n "$pat" ]] || continue

        # Support recursive directory patterns like pkg/foo/**.
        if [[ "$pat" == *'/**' ]]; then
          local prefix="${pat%/**}/"
          if [[ "$file" == "$prefix"* ]]; then
            return 0
          fi
          continue
        fi

        # Support directory prefixes like pkg/foo/ (treated as recursive).
        if [[ "$pat" == */ ]]; then
          if [[ "$file" == "$pat"* ]]; then
            return 0
          fi
          continue
        fi

        # Fall back to glob matching (case patterns are portable).
        case "$file" in
          $pat) return 0 ;;
        esac
      done <"$allowlist_file"

      return 1
    }

    while IFS= read -r f; do
      if [[ -z "$f" ]]; then
        continue
      fi
      if ! allowlist_allows_file "$f" "$allowlisted_tmp"; then
        echo "Changed file not in allowlist (update plan allowlist): $f" >&2
        rm -f "$allowlisted_tmp"
        exit 1
      fi
    done <<< "$changed_files"
    rm -f "$allowlisted_tmp"
  fi
fi

echo "ai_gate: OK (task_id=$task_id)"
