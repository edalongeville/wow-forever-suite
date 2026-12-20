#!/usr/bin/env bash
# Fails when the shipped folder of an addon changed since <base-ref> without a new "## Version" in
# its .toc (CLAUDE.md: every change to addons/GFS_<Name>/GFS_<Name>/ bumps the version).
#
# Usage: tools/check-version.sh <base-ref> GFS_<Name> [GFS_<Name> ...]
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
base="${1:?usage: tools/check-version.sh <base-ref> GFS_<Name> ...}"
shift
mergebase="$(git merge-base "$base" HEAD)"

version_of() { sed -n 's/^## Version:[[:space:]]*\([^[:space:]]*\).*/\1/p' | head -1; }

fail=0
for addon in "$@"; do
  shipped="addons/$addon/$addon"
  git diff --quiet "$mergebase" HEAD -- "$shipped" && continue
  new="$(version_of < "$shipped/$addon.toc")"
  old="$(git show "$mergebase:$shipped/$addon.toc" 2>/dev/null | version_of || true)"
  if [ -z "$new" ]; then
    echo "$addon: no '## Version' in $shipped/$addon.toc" >&2; fail=1
  elif [ "$new" = "$old" ]; then
    echo "$addon: $shipped changed but the version is still $new; bump '## Version' in the .toc" >&2; fail=1
  else
    echo "$addon: $old -> $new"
  fi
done
exit "$fail"
