#!/usr/bin/env bash

if [ -n "${PIZZA_SRC_DIR:-}" ] && [ -f "$PIZZA_SRC_DIR/scripts/caching.sh" ]; then
    SCRIPT_DIR="$PIZZA_SRC_DIR/scripts"
elif [[ "${BASH_SOURCE[0]}" == /* && ! -L "${BASH_SOURCE[0]}" ]]; then
    SCRIPT_DIR="${BASH_SOURCE[0]%/*}"
else
    SCRIPT_DIR="$(dirname "$(realpath "${BASH_SOURCE[0]}")")"
fi
QS_CACHE_FAST=1 source "$SCRIPT_DIR/caching.sh"
quickshell -p "$MAIN_QML" ipc call main forceReload
