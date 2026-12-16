#!/usr/bin/env bash
set -euo pipefail

REPO_SLUG="${REPO_SLUG:-exieeeznomain/pizza-shell}"
BRANCH="${PIZZA_BRANCH:-master}"
CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/pizza-shell-installer"

if [ ! -d "${CACHE_DIR}/.git" ]; then
    rm -rf "$CACHE_DIR"
    git clone --depth 1 --branch "$BRANCH" "https://github.com/${REPO_SLUG}.git" "$CACHE_DIR"
else
    git -C "$CACHE_DIR" fetch --depth 1 origin "$BRANCH" 2>/dev/null || true
    git -C "$CACHE_DIR" reset --hard FETCH_HEAD 2>/dev/null || true
fi

if [ -t 0 ]; then
    exec python3 "${CACHE_DIR}/install/pizza_tui.py" "$@"
elif [ -r /dev/tty ]; then
    exec python3 "${CACHE_DIR}/install/pizza_tui.py" "$@" < /dev/tty
else
    exec bash "${CACHE_DIR}/install.sh" "$@"
fi
