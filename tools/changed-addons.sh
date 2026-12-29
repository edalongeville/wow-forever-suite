#!/usr/bin/env bash
# Prints the addons a change touches, one per line: those with a changed file under their folder.
# A change to the whole repository (tools, CI, charter, root files) lists every addon.
#
# Usage: tools/changed-addons.sh <base-ref>   (the files changed since the merge base with it)
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
base="${1:?usage: tools/changed-addons.sh <base-ref>}"

all=()
for dir in addons/GFS_*/; do
  [ -d "$dir" ] && all+=("$(basename "$dir")")
done

changed="$(git diff --name-only "$(git merge-base "$base" HEAD)" HEAD)"
if echo "$changed" | grep -qvE '^addons/GFS_[^/]+/'; then
  # something outside the addons, other than the root docs, can change how every addon is checked
  if echo "$changed" | grep -qE '^(tools/|shared/|\.github/)'; then
    printf '%s\n' "${all[@]}"
    exit 0
  fi
fi
for addon in "${all[@]}"; do
  if echo "$changed" | grep -q "^addons/$addon/"; then echo "$addon"; fi
done
