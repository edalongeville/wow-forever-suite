#!/usr/bin/env bash
# Fails when the addon list of the Release workflow is not the list of folders in addons/.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
listed="$(sed -n 's/^          - \(GFS_[A-Za-z0-9]*\)$/\1/p' .github/workflows/release.yml | sort)"
present="$(for d in addons/GFS_*/; do [ -d "$d" ] && basename "$d"; done | sort)"
if [ "$listed" != "$present" ]; then
  echo "The addons of .github/workflows/release.yml do not match addons/:" >&2
  diff <(echo "$listed") <(echo "$present") >&2 || true
  exit 1
fi
echo "Release list matches addons/."
