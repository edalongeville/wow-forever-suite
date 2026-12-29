#!/usr/bin/env bash
# Runs the checks of the CI: luacheck and the busted specs, in each addon folder.
# Installs the Lua tooling first when it is missing (Debian / Ubuntu: apt; elsewhere it says what
# to install).
#
# Usage: tools/check.sh [--no-install] [GFS_<Name> ...]   (every addon when none is named)
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"

install=1
addons=()
for arg in "$@"; do
  case "$arg" in
    --no-install) install=0 ;;
    *) addons+=("${arg%/}") ;;
  esac
done

missing=()
command -v lua5.1 >/dev/null || missing+=(lua5.1)
command -v luacheck >/dev/null || missing+=(lua-check)
command -v busted >/dev/null || missing+=(lua-busted)
if [ "${#missing[@]}" -gt 0 ]; then
  if [ "$install" -eq 0 ] || ! command -v apt-get >/dev/null; then
    echo "Missing: ${missing[*]} (Debian / Ubuntu packages; elsewhere install Lua 5.1, luacheck and busted)" >&2
    exit 1
  fi
  sudo=""
  [ "$(id -u)" -ne 0 ] && sudo="sudo"
  $sudo apt-get update -qq
  $sudo apt-get install -y -qq "${missing[@]}"
fi

if [ "${#addons[@]}" -eq 0 ]; then
  for dir in "$root"/addons/GFS_*/; do
    [ -d "$dir" ] && addons+=("$(basename "$dir")")
  done
fi
if [ "${#addons[@]}" -eq 0 ]; then
  echo "No addon to check."
  exit 0
fi

# the files of shared/ are shipped as identical copies in Shared/ of the addons that use them
for copy in "$root"/addons/GFS_*/GFS_*/Shared/*; do
  [ -f "$copy" ] || continue
  cmp "$root/shared/$(basename "$copy")" "$copy" \
    || { echo "Copy shared/$(basename "$copy") again over ${copy#"$root"/}" >&2; exit 1; }
done

for addon in "${addons[@]}"; do
  addon="${addon##*/}"
  dir="$root/addons/$addon"
  [ -f "$dir/$addon/$addon.toc" ] || { echo "Not an addon: addons/$addon (no $addon/$addon.toc)" >&2; exit 1; }
  echo "== $addon: luacheck"
  (cd "$dir" && luacheck -q .)
  echo "== $addon: busted"
  (cd "$dir" && busted --lua=lua5.1 spec)
done
echo "All checks passed."
