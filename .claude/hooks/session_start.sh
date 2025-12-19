#!/usr/bin/env bash
set -euo pipefail

echo "=== Subluminal session start ==="
echo "Repo: $CLAUDE_PROJECT_DIR"
echo "Required: follow CLAUDE.md and AGENTS.md"
echo
echo "--- AGENTS.md (first 80 lines) ---"
sed -n '1,80p' "$CLAUDE_PROJECT_DIR/AGENTS.md" || true
