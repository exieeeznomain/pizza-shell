#!/usr/bin/env bash
set -euo pipefail

REPO_URL="https://github.com/exieeeznomain/pizza-shell.git"
CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/pizza-shell-installer"

need_cmd() {
    command -v "$1" >/dev/null 2>&1
}

if ! need_cmd git || ! need_cmd python3; then
    echo ":: Checking base installer tools (git, python3)..."
    if need_cmd pacman; then
        sudo pacman -Sy --noconfirm --needed git python
    elif need_cmd dnf; then
        sudo dnf install -y git python3
    elif need_cmd apt-get; then
        sudo apt-get update && sudo apt-get install -y git python3
    else
        echo "Error: git and python3 are required." >&2
        exit 1
    fi
fi

if [ -d "$CACHE_DIR/.git" ]; then
    echo ":: Updating Pizza Shell installer cache..."
    git -C "$CACHE_DIR" fetch --depth=1 origin master >/dev/null 2>&1 || true
    git -C "$CACHE_DIR" reset --hard origin/master >/dev/null 2>&1 || {
        rm -rf "$CACHE_DIR"
        git clone --depth=1 "$REPO_URL" "$CACHE_DIR"
    }
else
    rm -rf "$CACHE_DIR"
    echo ":: Downloading Pizza Shell..."
    git clone --depth=1 "$REPO_URL" "$CACHE_DIR"
fi

if [ -r /dev/tty ]; then
    exec python3 "${CACHE_DIR}/install/pizza_tui.py" </dev/tty
else
    exec python3 "${CACHE_DIR}/install/pizza_tui.py"
fi
