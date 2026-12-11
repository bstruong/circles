#!/usr/bin/env bash
# Fail if git diff vs main/master exceeds 150 total insertions+deletions.
set -euo pipefail

MAX_CHURN="${MAX_CHURN:-150}"
ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || {
  echo "error: not inside a git repository" >&2
  exit 2
}
cd "$ROOT"

resolve_base() {
  local ref
  for ref in main master origin/main origin/master; do
    if git rev-parse --verify --quiet "$ref" >/dev/null; then
      echo "$ref"
      return 0
    fi
  done
  return 1
}

# CI may set DIFF_BASE (e.g. origin/${{ github.base_ref }}) to pin the PR base.
if [[ -n "${DIFF_BASE:-}" ]]; then BASE="$DIFF_BASE"
else BASE="$(resolve_base)" || { echo "error: could not find main or master (local or origin)" >&2; exit 2; }; fi
git rev-parse --verify --quiet "$BASE" >/dev/null || { echo "error: invalid base '$BASE'" >&2; exit 2; }

# shortstat against merge-base so stacked branches aren't penalized for upstream commits
MERGE_BASE="$(git merge-base HEAD "$BASE")"
STAT="$(git diff --shortstat "$MERGE_BASE"...HEAD)"

INSERTIONS=0
DELETIONS=0
if [[ "$STAT" =~ ([0-9]+)[[:space:]]+insertion ]]; then
  INSERTIONS="${BASH_REMATCH[1]}"
fi
if [[ "$STAT" =~ ([0-9]+)[[:space:]]+deletion ]]; then
  DELETIONS="${BASH_REMATCH[1]}"
fi

CHURN=$((INSERTIONS + DELETIONS))

echo "Base: $BASE (merge-base ${MERGE_BASE:0:12})"
echo "Diff: ${STAT:-0 files changed}"
echo "Churn: $CHURN (insertions + deletions); limit $MAX_CHURN"

if (( CHURN > MAX_CHURN )); then
  echo "❌ Diff too large: $CHURN > $MAX_CHURN — split the PR." >&2
  exit 1
fi

echo "✅ Diff size OK ($CHURN ≤ $MAX_CHURN)"
exit 0
