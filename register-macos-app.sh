#!/bin/sh
set -eu
cd "$(dirname "$0")"
[ "$(uname -s)" = Darwin ] || exit 0
mode=installer
if [ "${1:-}" = --existing-server ]; then
    curl -fsS --max-time 5 http://127.0.0.1:2284/api/ping >/dev/null
    mode=existing-server
else
    [ -f .env ] || exit 0
fi
mkdir -p "$HOME/Applications"
app="$HOME/Applications/Familybook Server.app"
if [ -e "$app" ]; then
    [ "$(cat "$app/Contents/Resources/install-location.txt" 2>/dev/null || true)" = "$PWD" ] &&
        [ "$(cat "$app/Contents/Resources/installation-mode.txt" 2>/dev/null || printf installer)" = "$mode" ] || {
        echo "An existing Familybook app points to another folder. It was not changed." >&2
        exit 1
    }
    exit 0
fi
temp=$(mktemp -d "$HOME/Applications/.familybook.XXXXXX")
trap 'rmdir "$temp" 2>/dev/null || true' EXIT
osacompile -o "$temp/Familybook Server.app" wizard.applescript
printf '%s' "$PWD" > "$temp/Familybook Server.app/Contents/Resources/install-location.txt"
printf '%s' "$mode" > "$temp/Familybook Server.app/Contents/Resources/installation-mode.txt"
mv -n "$temp/Familybook Server.app" "$app"
