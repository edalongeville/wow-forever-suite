#!/usr/bin/env bash
# Creates addons/GFS_<Name>/ from tools/templates/addon, following the suite's naming convention
# (CHARTER.md §8): GFS_<Name> folder and .toc, "GFS <Name>" title, GFS_<Name>DB saved variables,
# /gfs<name> slash command. The new addon passes tools/check.sh as created.
#
# Usage: tools/new-addon.sh <Name>     (Name: letters and digits, starting with a capital: Quests)
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"

name="${1:-}"
name="${name#GFS_}"
if ! [[ "$name" =~ ^[A-Z][A-Za-z0-9]*$ ]]; then
  echo "Usage: tools/new-addon.sh <Name>  (letters and digits, starting with a capital, e.g. Quests)" >&2
  exit 1
fi

addon="GFS_$name"
lower="$(printf '%s' "$name" | tr '[:upper:]' '[:lower:]')"
upper="GFS$(printf '%s' "$name" | tr '[:lower:]' '[:upper:]')"
dest="$root/addons/$addon"
[ -e "$dest" ] && { echo "addons/$addon already exists." >&2; exit 1; }

render() {
  sed -e "s/__ADDON__/$addon/g" -e "s/__NAME__/$name/g" -e "s/__LOWER__/$lower/g" -e "s/__UPPER__/$upper/g"
}

template="$root/tools/templates/addon"
(cd "$template" && find . -type f) | while read -r rel; do
  out="$dest/$(printf '%s' "${rel#./}" | render)"
  mkdir -p "$(dirname "$out")"
  render < "$template/$rel" > "$out"
done

echo "Created addons/$addon:"
(cd "$dest" && find . -type f | sed 's|^\./|  |' | sort)
echo "Next: fill in SPEC.md and the TODOs in $addon/$addon.toc, add the addon to README.md,"
echo "then run tools/check.sh $addon."
