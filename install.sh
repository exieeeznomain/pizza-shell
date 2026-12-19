#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ONLY="all"
COMPOSITOR=""

for arg in "$@"; do
    case "$arg" in
        --only=*) ONLY="${arg#--only=}" ;;
        --compositor=*) COMPOSITOR="${arg#--compositor=}" ;;
        --help|-h)
            echo "Usage: $0 [--only=all|deps|fonts|wallpapers|core|system|compositor] [--compositor=niri|hyprland|mango|sway|none]"
            exit 0
            ;;
    esac
done

detect_compositor() {
    if [ -n "$COMPOSITOR" ]; then
        echo "$COMPOSITOR"
        return
    fi
    if [ -n "${NIRI_SOCKET:-}" ] || command -v niri >/dev/null 2>&1; then
        echo "niri"
    elif [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] || command -v Hyprland >/dev/null 2>&1; then
        echo "hyprland"
    elif command -v mango >/dev/null 2>&1; then
        echo "mango"
    elif [ -n "${SWAYSOCK:-}" ] || command -v sway >/dev/null 2>&1; then
        echo "sway"
    else
        echo "none"
    fi
}

stage_deps() {
    echo ":: Installing system dependencies..."
    if command -v pacman >/dev/null 2>&1; then
        local pkgs=(
            git base-devel rust cargo jq curl unzip
            qt6-base qt6-declarative qt6-shadertools qt6-5compat
            brightnessctl pamixer playerctl networkmanager bluez bluez-utils
            grim slurp wl-clipboard cliphist wf-recorder
            matugen swww libnotify python
        )
        sudo pacman -Sy --noconfirm --needed "${pkgs[@]}" || true
        if ! command -v qs >/dev/null 2>&1 && ! command -v quickshell >/dev/null 2>&1; then
            if command -v yay >/dev/null 2>&1; then
                yay -S --noconfirm --needed quickshell-git || true
            elif command -v paru >/dev/null 2>&1; then
                paru -S --noconfirm --needed quickshell-git || true
            fi
        fi
    elif command -v dnf >/dev/null 2>&1; then
        sudo dnf install -y git gcc gcc-c++ rust cargo jq curl unzip \
            qt6-qtbase-devel qt6-qtdeclarative-devel qt6-qtshadertools \
            brightnessctl pamixer playerctl NetworkManager bluez \
            grim slurp wl-clipboard libnotify python3 || true
    elif command -v apt-get >/dev/null 2>&1; then
        sudo apt-get update || true
        sudo apt-get install -y git build-essential cargo rustc jq curl unzip \
            qt6-base-dev qt6-declarative-dev brightnessctl pamixer playerctl \
            network-manager bluez grim slurp wl-clipboard libnotify-bin python3 || true
    fi
}

stage_fonts() {
    echo ":: Installing SF Pro Display & icon fonts..."
    local font_dir="${XDG_DATA_HOME:-$HOME/.local/share}/fonts/pizza-shell"
    mkdir -p "$font_dir"
    if [ -d "$ROOT_DIR/src/assets/fonts" ]; then
        cp -rf "$ROOT_DIR/src/assets/fonts/"* "$font_dir/" 2>/dev/null || true
    fi
    if command -v fc-cache >/dev/null 2>&1; then
        fc-cache -f "$font_dir" >/dev/null 2>&1 || true
    fi
}

stage_wallpapers() {
    echo ":: Building pizza-wallpapers..."
    local wp_dir="$ROOT_DIR/tools/pizza-wallpapers"
    if [ -d "$wp_dir" ] && command -v cargo >/dev/null 2>&1; then
        (cd "$wp_dir" && cargo build --release)
        if [ -f "$wp_dir/target/release/pizza-wallpapers" ]; then
            cp -f "$wp_dir/target/release/pizza-wallpapers" "$ROOT_DIR/bin/pizza-wallpapers"
            chmod +x "$ROOT_DIR/bin/pizza-wallpapers"
        fi
    fi
}

stage_core() {
    echo ":: Building pizza-core and Liquid Glass shader..."
    local core_dir="$ROOT_DIR/tools/pizza-core"
    if [ -d "$core_dir" ] && command -v cargo >/dev/null 2>&1; then
        (cd "$core_dir" && cargo build --release)
        if [ -f "$core_dir/target/release/pizza-core" ]; then
            cp -f "$core_dir/target/release/pizza-core" "$ROOT_DIR/bin/pizza-core"
            chmod +x "$ROOT_DIR/bin/pizza-core"
        fi
    fi

    local shader_src="$ROOT_DIR/src/quickshell/shaders/liquid_glass.frag"
    local shader_out="$ROOT_DIR/src/quickshell/shaders/liquid_glass.frag.qsb"
    if [ -f "$shader_src" ]; then
        local qsb_bin=""
        for cand in qsb qsb-qt6 /usr/lib/qt6/bin/qsb /usr/lib64/qt6/bin/qsb; do
            if command -v "$cand" >/dev/null 2>&1 || [ -x "$cand" ]; then
                qsb_bin="$cand"
                break
            fi
        done
        if [ -n "$qsb_bin" ]; then
            "$qsb_bin" --glsl "100 es,120,150" --hlsl 50 --msl 12 -o "$shader_out" "$shader_src" || true
        fi
    fi
}

stage_system() {
    echo ":: Installing binaries and configuring PAM..."
    local bin_dir="$HOME/.local/bin"
    mkdir -p "$bin_dir"
    for b in pizza-shell pizza-cli pizza-shelld pizza-core pizza-wallpapers; do
        if [ -f "$ROOT_DIR/bin/$b" ]; then
            chmod +x "$ROOT_DIR/bin/$b"
            ln -sf "$ROOT_DIR/bin/$b" "$bin_dir/$b"
        fi
    done

    for rc in "$HOME/.bashrc" "$HOME/.zshrc" "$HOME/.profile"; do
        [ -f "$rc" ] || continue
        if ! grep -qF '$HOME/.local/bin' "$rc" && ! grep -qF '.local/bin' "$rc"; then
            printf '\nexport PATH="$HOME/.local/bin:$PATH"\n' >> "$rc"
        fi
    done
    if [ -d "$HOME/.config/fish" ]; then
        local fish_cfg="$HOME/.config/fish/config.fish"
        touch "$fish_cfg"
        if ! grep -qF '.local/bin' "$fish_cfg"; then
            printf '\nfish_add_path ~/.local/bin\n' >> "$fish_cfg"
        fi
    fi

    if [ -d /etc/pam.d ] && [ ! -f /etc/pam.d/quickshell ]; then
        printf "auth\tinclude\tsystem-auth\naccount\tinclude\tsystem-auth\npassword\tinclude\tsystem-auth\nsession\tinclude\tsystem-auth\n" \
            | sudo tee /etc/pam.d/quickshell >/dev/null || true
    fi

    if [ -d "$ROOT_DIR/src/sddm/pizza-shell" ] && [ -d /usr/share/sddm/themes ]; then
        sudo mkdir -p /usr/share/sddm/themes/pizza-shell || true
        sudo cp -rf "$ROOT_DIR/src/sddm/pizza-shell/"* /usr/share/sddm/themes/pizza-shell/ || true
        sudo mkdir -p /etc/sddm.conf.d || true
        sudo rm -f /etc/sddm.conf.d/10-material-you.conf || true
        printf "[Theme]\nCurrent=pizza-shell\nThemeDir=/usr/share/sddm/themes\n" \
            | sudo tee /etc/sddm.conf.d/10-pizza-shell.conf >/dev/null || true
    fi

    mkdir -p "${XDG_CACHE_HOME:-$HOME/.cache}/pizza-shell/wallpaper"
    mkdir -p "${XDG_STATE_HOME:-$HOME/.local/state}/pizza-shell"
    mkdir -p "${XDG_CONFIG_HOME:-$HOME/.config}/pizza-shell"

    local wp_cache="${XDG_CACHE_HOME:-$HOME/.cache}/pizza-shell/wallpaper"
    local default_wp="$ROOT_DIR/src/assets/wallpapers/macos/26-Tahoe-Dark-6K.png"
    if [ -f "$default_wp" ] && [ ! -f "$wp_cache/current_wallpaper.png" ]; then
        cp -f "$default_wp" "$wp_cache/current_wallpaper.png" || true
    fi
}

comment_conflicting_lines() {
    local file="$1"
    [ -f "$file" ] || return 0
    local ts
    ts="$(date +%Y%m%d%H%M%S)"
    if grep -qE 'serpantinum|quickshell|qs[[:space:]]+-c|pizza-shell' "$file" 2>/dev/null; then
        [ -f "${file}.pizza-bak" ] || cp -f "$file" "${file}.pizza-bak"
        python3 - "$file" <<'PY'
import sys, re
path = sys.argv[1]
with open(path, "r", encoding="utf-8", errors="replace") as f:
    lines = f.readlines()
out = []
pat = re.compile(r'(serpantinum|spawn-at-startup\s+"?(?:qs|quickshell|pizza-shelld|pizza-shell)|exec-once\s*=\s*.*(?:qs|quickshell|pizza-shelld|pizza-shell)|exec\s+.*(?:qs|quickshell|pizza-shelld|pizza-shell))')
for line in lines:
    stripped = line.lstrip()
    if stripped.startswith("//") or stripped.startswith("#") or "pizza-shell.kdl" in line or "pizza-shell.conf" in line:
        out.append(line)
    elif pat.search(line):
        comment = "#" if path.endswith(".conf") or path.endswith("config") else "//"
        out.append(f"{comment} [disabled by pizza-shell] {line}")
    else:
        out.append(line)
with open(path, "w", encoding="utf-8") as f:
    f.writelines(out)
PY
    fi
}

setup_niri() {
    local cfg_dir="$HOME/.config/niri"
    local sub_dir="$cfg_dir/config"
    local main_cfg="$cfg_dir/config.kdl"
    local pizza_cfg="$sub_dir/pizza-shell.kdl"
    mkdir -p "$sub_dir"

    cat > "$pizza_cfg" <<EOF
// Pizza Shell configuration (auto-generated)
spawn-at-startup "$HOME/.local/bin/pizza-shelld" "start"

binds {
    Alt+Tab repeat=false { spawn "qs" "ipc" "-p" "$ROOT_DIR/src/quickshell/Shell.qml" "call" "appSwitcher" "next"; }
    Alt+Shift+Tab repeat=false { spawn "qs" "ipc" "-p" "$ROOT_DIR/src/quickshell/Shell.qml" "call" "appSwitcher" "previous"; }
    Mod+Space { spawn "$HOME/.local/bin/pizza-shell" "ipc" "call" "main" "toggle" "launcher"; }
    Mod+L { spawn "$HOME/.local/bin/pizza-shell" "lock"; }
    Mod+Alt+S { spawn "$HOME/.local/bin/pizza-shell" "ipc" "call" "screenshot" "toggle"; }
    Mod+Comma { spawn "$HOME/.local/bin/pizza-shell" "settings"; }
}
EOF

    if [ ! -f "$main_cfg" ]; then
        cat > "$main_cfg" <<EOF
// Niri configuration initialized by Pizza Shell
include "config/pizza-shell.kdl"
EOF
    else
        [ -f "${main_cfg}.pizza-bak" ] || cp -f "$main_cfg" "${main_cfg}.pizza-bak"
        comment_conflicting_lines "$main_cfg"
        for extra in "$sub_dir"/*.kdl; do
            [ -f "$extra" ] || continue
            [ "$extra" = "$pizza_cfg" ] && continue
            comment_conflicting_lines "$extra"
        done
        if ! grep -qF 'include "config/pizza-shell.kdl"' "$main_cfg"; then
            printf '\ninclude "config/pizza-shell.kdl"\n' >> "$main_cfg"
        fi
    fi
}

setup_hyprland() {
    local cfg_dir="$HOME/.config/hypr"
    local main_cfg="$cfg_dir/hyprland.conf"
    local pizza_cfg="$cfg_dir/pizza-shell.conf"
    mkdir -p "$cfg_dir"

    cat > "$pizza_cfg" <<EOF
# Pizza Shell configuration (auto-generated)
exec-once = $HOME/.local/bin/pizza-shelld start

bind = SUPER, SPACE, exec, $HOME/.local/bin/pizza-shell ipc call main toggle launcher
bind = SUPER, L, exec, $HOME/.local/bin/pizza-shell lock
bind = SUPER ALT, S, exec, $HOME/.local/bin/pizza-shell ipc call screenshot toggle
bind = SUPER, COMMA, exec, $HOME/.local/bin/pizza-shell settings
EOF

    if [ ! -f "$main_cfg" ]; then
        printf '# Hyprland configuration initialized by Pizza Shell\nsource = ~/.config/hypr/pizza-shell.conf\n' > "$main_cfg"
    else
        [ -f "${main_cfg}.pizza-bak" ] || cp -f "$main_cfg" "${main_cfg}.pizza-bak"
        comment_conflicting_lines "$main_cfg"
        if ! grep -qF 'pizza-shell.conf' "$main_cfg"; then
            printf '\nsource = ~/.config/hypr/pizza-shell.conf\n' >> "$main_cfg"
        fi
    fi
}

setup_mango() {
    local cfg_dir="$HOME/.config/mango"
    local main_cfg="$cfg_dir/config.conf"
    local pizza_cfg="$cfg_dir/pizza-shell.conf"
    mkdir -p "$cfg_dir"

    cat > "$pizza_cfg" <<EOF
# Pizza Shell configuration (auto-generated)
exec-once=$HOME/.local/bin/pizza-shelld start
bind=SUPER,space,spawn,$HOME/.local/bin/pizza-shell ipc call main toggle launcher
bind=SUPER,l,spawn,$HOME/.local/bin/pizza-shell lock
bind=SUPER+ALT,s,spawn,$HOME/.local/bin/pizza-shell ipc call screenshot toggle
EOF

    if [ ! -f "$main_cfg" ]; then
        printf '# MangoWC configuration initialized by Pizza Shell\nsource=~/.config/mango/pizza-shell.conf\n' > "$main_cfg"
    else
        [ -f "${main_cfg}.pizza-bak" ] || cp -f "$main_cfg" "${main_cfg}.pizza-bak"
        comment_conflicting_lines "$main_cfg"
        if ! grep -qF 'pizza-shell.conf' "$main_cfg"; then
            printf '\nsource=~/.config/mango/pizza-shell.conf\n' >> "$main_cfg"
        fi
    fi
}

setup_sway() {
    local cfg_dir="$HOME/.config/sway"
    local main_cfg="$cfg_dir/config"
    local pizza_cfg="$cfg_dir/pizza-shell.conf"
    mkdir -p "$cfg_dir"

    cat > "$pizza_cfg" <<EOF
# Pizza Shell configuration (auto-generated)
exec $HOME/.local/bin/pizza-shelld start
bindsym \$mod+space exec $HOME/.local/bin/pizza-shell ipc call main toggle launcher
bindsym \$mod+l exec $HOME/.local/bin/pizza-shell lock
bindsym \$mod+Alt+s exec $HOME/.local/bin/pizza-shell ipc call screenshot toggle
EOF

    if [ ! -f "$main_cfg" ]; then
        printf '# Sway configuration initialized by Pizza Shell\ninclude ~/.config/sway/pizza-shell.conf\n' > "$main_cfg"
    else
        [ -f "${main_cfg}.pizza-bak" ] || cp -f "$main_cfg" "${main_cfg}.pizza-bak"
        comment_conflicting_lines "$main_cfg"
        if ! grep -qF 'pizza-shell.conf' "$main_cfg"; then
            printf '\ninclude ~/.config/sway/pizza-shell.conf\n' >> "$main_cfg"
        fi
    fi
}

stage_compositor() {
    local comp
    comp="$(detect_compositor)"
    echo ":: Configuring compositor: $comp"
    case "$comp" in
        niri) setup_niri ;;
        hyprland) setup_hyprland ;;
        mango) setup_mango ;;
        sway) setup_sway ;;
        none) echo ":: Skipping compositor config (none selected)" ;;
        *) echo ":: Unknown compositor '$comp', skipping" ;;
    esac
}

case "$ONLY" in
    deps) stage_deps ;;
    fonts) stage_fonts ;;
    wallpapers) stage_wallpapers ;;
    core) stage_core ;;
    system) stage_system ;;
    compositor) stage_compositor ;;
    all)
        stage_deps
        stage_fonts
        stage_wallpapers
        stage_core
        stage_system
        stage_compositor
        ;;
    *)
        echo "Unknown --only stage: $ONLY" >&2
        exit 1
        ;;
esac
