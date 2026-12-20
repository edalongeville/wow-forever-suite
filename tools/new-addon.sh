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

# the Release workflow lists the addons in its dropdown, in alphabetical order
release="$root/.github/workflows/release.yml"
if [ -f "$release" ]; then
  python3 - "$release" "$addon" <<'PY'
import re, sys
path, addon = sys.argv[1], sys.argv[2]
text = open(path).read()
items = re.findall(r"^          - (GFS_\w+)$", text, re.M)
if addon not in items:
    items = sorted(items + [addon])
    block = "".join("          - %s\n" % a for a in items)
    text = re.sub(r"(?:^          - GFS_\w+\n)+", lambda m: block, text, count=1, flags=re.M)
    open(path, "w").write(text)
PY
fi

echo "Created addons/$addon:"
(cd "$dest" && find . -type f | sed 's|^\./|  |' | sort)
echo "Added $addon to the Release workflow. Next: fill in SPEC.md and the TODOs in $addon/$addon.toc, add the addon to README.md,"
echo "then run tools/check.sh $addon."
