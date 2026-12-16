#!/usr/bin/env bash
set -e
project="$(dirname "$(realpath "${BASH_SOURCE[0]}")")"
main="$project/src/quickshell/Shell.qml"

# Keep the running shell under its current supervisor (never spawn a second instance).
if pgrep -f "quickshell.*${main}" >/dev/null 2>&1 || qs list -p "$main" 2>/dev/null | grep -q '^Instance '; then
    exec qs ipc -p "$main" call main forceReload
fi
exec "$project/bin/pizza-shelld" start
