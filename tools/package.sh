#!/usr/bin/env bash
# Builds the release zip of an addon: GFS_<Name>-v<version>.zip, holding the folder GFS_<Name>/ that
# goes in Interface/AddOns/ and nothing else. Prints the zip's path.
#
# Usage: tools/package.sh GFS_<Name> [output-dir]   (default output: dist/)
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
addon="${1:?usage: tools/package.sh GFS_<Name> [output-dir]}"
addon="${addon%/}"
out="${2:-$root/dist}"
src="$root/addons/$addon/$addon"
toc="$src/$addon.toc"
[ -f "$toc" ] || { echo "Not an addon: $addon (no $toc)" >&2; exit 1; }
version="$(sed -n 's/^## Version:[[:space:]]*\([^[:space:]]*\).*/\1/p' "$toc" | head -1)"
echo "$version" | grep -qE '^[0-9]+\.[0-9]+\.[0-9]+$' \
  || { echo "$addon: '## Version' must be x.y.z, found '${version:-nothing}'" >&2; exit 1; }
command -v zip >/dev/null || { echo "Missing: zip" >&2; exit 1; }

mkdir -p "$out"
out="$(cd "$out" && pwd)"
zip_path="$out/$addon-v$version.zip"
rm -f "$zip_path"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
cp -R "$src" "$stage/$addon"
(cd "$stage" && zip -q -r -X "$zip_path" "$addon")
echo "$zip_path"
