#!/usr/bin/env bash
set -euo pipefail

# Pizza Shell v0.1 beta — Universal Installer
# Supports Arch Linux, Fedora, Debian/Ubuntu
# Configures Niri, Hyprland, MangoWC (MangoWM), and Sway

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOCAL_BIN="${HOME}/.local/bin"
FONT_DIR="${HOME}/.local/share/fonts/PizzaShell"

GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

log()  { echo -e "${BLUE}[Pizza Shell]${NC} $*"; }
ok()   { echo -e "${GREEN}[OK]${NC} $*"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $*"; }
err()  { echo -e "${RED}[ERR]${NC} $*" >&2; }

TARGET_COMPOSITOR="auto"
SKIP_DEPS=0

for arg in "$@"; do
    case "$arg" in
        --compositor=*) TARGET_COMPOSITOR="${arg#*=}" ;;
        --skip-deps)    SKIP_DEPS=1 ;;
        -h|--help)
            echo "Usage: ./install.sh [--compositor=auto|niri|hyprland|mango|sway|all] [--skip-deps]"
            exit 0
            ;;
    esac
done

install_deps_arch() {
    local aur=""
    if command -v paru &>/dev/null; then aur="paru";
    elif command -v yay &>/dev/null; then aur="yay"; fi

    local pkgs=(
        networkmanager bluez bluez-utils playerctl
        grim slurp wl-clipboard cliphist
        polkit qt6-base qt6-declarative qt6-wayland qt6-multimedia qt6-shadertools
        ttf-jetbrains-mono-nerd noto-fonts xdg-utils jq python rust
    )
    log "Installing Arch Linux dependencies via pacman..."
    sudo pacman -S --needed --noconfirm "${pkgs[@]}" || warn "Some pacman packages could not be installed."

    if ! command -v qs &>/dev/null && ! command -v quickshell &>/dev/null; then
        if [[ -n "$aur" ]]; then
            log "Installing quickshell via ${aur}..."
            "$aur" -S --needed --noconfirm quickshell-git || "$aur" -S --needed --noconfirm quickshell || warn "Please install quickshell manually."
        else
            warn "AUR helper (yay/paru) not found. Please install 'quickshell' or 'quickshell-git' from AUR."
        fi
    fi
}

install_deps_fedora() {
    log "Installing Fedora dependencies via dnf..."
    sudo dnf install -y \
        NetworkManager bluez playerctl grim slurp wl-clipboard \
        polkit qt6-qtbase qt6-qtdeclarative qt6-qtwayland qt6-qtmultimedia qt6-qtshadertools \
        xdg-utils jq python3 rust cargo || warn "Some dnf packages failed."
    if ! command -v qs &>/dev/null && ! command -v quickshell &>/dev/null; then
        warn "Please install Quickshell from COPR or source: https://quickshell.outfoxxed.me/"
    fi
}

install_deps_debian() {
    log "Installing Debian/Ubuntu dependencies via apt..."
    sudo apt-get update
    sudo apt-get install -y \
        network-manager bluez playerctl grim slurp wl-clipboard \
        policykit-1 qt6-base-dev qt6-declarative-dev qt6-wayland \
        xdg-utils jq python3 cargo rustc || warn "Some apt packages failed."
    if ! command -v qs &>/dev/null && ! command -v quickshell &>/dev/null; then
        warn "Please install Quickshell from source: https://quickshell.outfoxxed.me/"
    fi
}

if [[ "$SKIP_DEPS" -eq 0 ]]; then
    if command -v pacman &>/dev/null; then
        install_deps_arch
    elif command -v dnf &>/dev/null; then
        install_deps_fedora
    elif command -v apt-get &>/dev/null; then
        install_deps_debian
    else
        warn "Unknown package manager. Make sure quickshell, qt6, nmcli, bluez, grim, slurp, wl-clipboard, playerctl, cargo are installed."
    fi
fi

# 1. Fonts
log "Installing macOS SF Pro & icon fonts..."
mkdir -p "$FONT_DIR"
cp -f "${REPO_DIR}/src/assets/fonts/SF-Pro-Display-"*.otf "${FONT_DIR}/" 2>/dev/null || true
cp -f "${REPO_DIR}/src/assets/fonts/SFMono-Regular.otf" "${FONT_DIR}/" 2>/dev/null || true
cp -f "${REPO_DIR}/src/assets/fonts/SymbolsNerdFontMono-Regular.ttf" "${FONT_DIR}/" 2>/dev/null || true
fc-cache -f "$FONT_DIR" 2>/dev/null || true
ok "Fonts installed to ${FONT_DIR}"

# 2. Build Rust wallpaper & core backends (pizza-wallpapers, pizza-core)
if [[ -f "${REPO_DIR}/tools/pizza-wallpapers/Cargo.toml" ]] && command -v cargo &>/dev/null; then
    log "Building pizza-wallpapers Rust backend..."
    (cd "${REPO_DIR}/tools/pizza-wallpapers" && cargo build --release)
    mkdir -p "${REPO_DIR}/bin"
    cp -f "${REPO_DIR}/tools/pizza-wallpapers/target/release/pizza-wallpapers" "${REPO_DIR}/bin/pizza-wallpapers"
    chmod +x "${REPO_DIR}/bin/pizza-wallpapers"
    ok "Built bin/pizza-wallpapers"
fi
if [[ -f "${REPO_DIR}/tools/pizza-core/Cargo.toml" ]] && command -v cargo &>/dev/null; then
    log "Building pizza-core Rust backend..."
    (cd "${REPO_DIR}/tools/pizza-core" && cargo build --release)
    mkdir -p "${REPO_DIR}/bin"
    cp -f "${REPO_DIR}/tools/pizza-core/target/release/pizza-core" "${REPO_DIR}/bin/pizza-core"
    chmod +x "${REPO_DIR}/bin/pizza-core"
    ok "Built bin/pizza-core"
fi

# 3. Compile Liquid Glass shader if qsb is available
QSB_BIN=""
for cand in /usr/lib/qt6/bin/qsb /usr/libexec/qt6/qsb qsb6 qsb; do
    if command -v "$cand" &>/dev/null; then QSB_BIN="$cand"; break; fi
done
if [[ -n "$QSB_BIN" && -f "${REPO_DIR}/src/assets/shaders/effects/liquid_glass.frag" ]]; then
    log "Compiling Liquid Glass shader with ${QSB_BIN}..."
    "$QSB_BIN" --qt6 -o "${REPO_DIR}/src/assets/shaders/effects/liquid_glass.frag.qsb" \
        "${REPO_DIR}/src/assets/shaders/effects/liquid_glass.frag" 2>/dev/null || true
    ok "Shader compiled"
fi

# 4. Install CLI binaries into ~/.local/bin
mkdir -p "$LOCAL_BIN"
chmod +x "${REPO_DIR}/bin/pizza-shell" "${REPO_DIR}/bin/serpantinum" "${REPO_DIR}/bin/serpantinumd" "${REPO_DIR}/launch.sh" 2>/dev/null || true
ln -sf "${REPO_DIR}/bin/pizza-shell" "${LOCAL_BIN}/pizza-shell"
ln -sf "${REPO_DIR}/bin/pizza-shelld" "${LOCAL_BIN}/pizza-shelld"
ln -sf "${REPO_DIR}/bin/pizza-core" "${LOCAL_BIN}/pizza-core"
ln -sf "${REPO_DIR}/bin/serpantinum" "${LOCAL_BIN}/serpantinum"
ok "Linked pizza-shell into ${LOCAL_BIN}"

# 5. Lock screen PAM check
if [[ ! -f /etc/pam.d/quickshell && -f /etc/pam.d/login ]]; then
    log "Creating /etc/pam.d/quickshell for lock screen authentication..."
    sudo cp /etc/pam.d/login /etc/pam.d/quickshell 2>/dev/null || warn "Could not write /etc/pam.d/quickshell; PAM lock may use system default."
fi

# 6. Compositor configs (Niri, Hyprland, MangoWC, Sway)
setup_niri() {
    local dir="${HOME}/.config/niri/config"
    mkdir -p "$dir"
    cat > "${dir}/pizza-shell.kdl" <<EOF
// Pizza Shell — Niri integration
spawn-at-startup "${REPO_DIR}/launch.sh"

window-rule {
    match title="^Pizza Shell Settings$"
    open-floating true
    default-column-width { fixed 840; }
    default-window-height { fixed 660; }
}

window-rule {
    match app-id="^dev\\.pizzamacos\\.Wallpapers$"
    open-floating true
    default-column-width { fixed 920; }
    default-window-height { fixed 540; }
}
EOF
    ok "Niri config written to ${dir}/pizza-shell.kdl"
}

setup_hyprland() {
    local dir="${HOME}/.config/hypr"
    mkdir -p "$dir"
    cat > "${dir}/pizza-shell.conf" <<EOF
# Pizza Shell — Hyprland integration
exec-once = ${REPO_DIR}/launch.sh

windowrulev2 = float, title:^(Pizza Shell Settings)$
windowrulev2 = size 840 660, title:^(Pizza Shell Settings)$
windowrulev2 = center, title:^(Pizza Shell Settings)$

windowrulev2 = float, class:^(dev\\.pizzamacos\\.Wallpapers)$
windowrulev2 = size 920 540, class:^(dev\\.pizzamacos\\.Wallpapers)$
windowrulev2 = center, class:^(dev\\.pizzamacos\\.Wallpapers)$

bind = SUPER, Space, exec, ${REPO_DIR}/bin/pizza-shell msg toggle launcher
bind = SUPER, C, exec, ${REPO_DIR}/bin/pizza-shell msg toggle clipboard
bind = SUPER, W, exec, ${REPO_DIR}/bin/pizza-shell msg toggle wallpaper
bind = SUPER, H, exec, ${REPO_DIR}/bin/pizza-shell settings
bind = SUPER, L, exec, ${REPO_DIR}/bin/pizza-shell lock
bind = SUPER SHIFT, S, exec, ${REPO_DIR}/bin/pizza-shell screenshot
EOF
    if [[ -f "${dir}/hyprland.conf" ]] && ! grep -q "pizza-shell.conf" "${dir}/hyprland.conf"; then
        echo -e "\nsource = ~/.config/hypr/pizza-shell.conf" >> "${dir}/hyprland.conf"
    fi
    ok "Hyprland config written to ${dir}/pizza-shell.conf"
}

setup_mango() {
    local dir="${HOME}/.config/mango"
    mkdir -p "$dir"
    cat > "${dir}/pizza-shell.conf" <<EOF
# Pizza Shell — MangoWC / MangoWM integration
exec-once=${REPO_DIR}/launch.sh

windowrule=isfloating:1,title:Pizza Shell Settings
windowrule=isfloating:1,appid:dev.pizzamacos.Wallpapers

bind=SUPER,space,spawn,${REPO_DIR}/bin/pizza-shell msg toggle launcher
bind=SUPER,c,spawn,${REPO_DIR}/bin/pizza-shell msg toggle clipboard
bind=SUPER,w,spawn,${REPO_DIR}/bin/pizza-shell msg toggle wallpaper
bind=SUPER,h,spawn,${REPO_DIR}/bin/pizza-shell settings
bind=SUPER,l,spawn,${REPO_DIR}/bin/pizza-shell lock
bind=SUPER+SHIFT,s,spawn,${REPO_DIR}/bin/pizza-shell screenshot
EOF
    if [[ -f "${dir}/config.conf" ]] && ! grep -q "pizza-shell.conf" "${dir}/config.conf"; then
        echo -e "\nsource=~/.config/mango/pizza-shell.conf" >> "${dir}/config.conf"
    fi
    ok "MangoWC config written to ${dir}/pizza-shell.conf"
}

setup_sway() {
    local dir="${HOME}/.config/sway"
    mkdir -p "$dir"
    cat > "${dir}/pizza-shell.conf" <<EOF
# Pizza Shell — Sway integration
exec ${REPO_DIR}/launch.sh

for_window [title="^Pizza Shell Settings$"] floating enable, resize set 840 660, move position center
for_window [app_id="^dev\\.pizzamacos\\.Wallpapers$"] floating enable, resize set 920 540, move position center

bindsym \$mod+space exec ${REPO_DIR}/bin/pizza-shell msg toggle launcher
bindsym \$mod+c exec ${REPO_DIR}/bin/pizza-shell msg toggle clipboard
bindsym \$mod+w exec ${REPO_DIR}/bin/pizza-shell msg toggle wallpaper
bindsym \$mod+h exec ${REPO_DIR}/bin/pizza-shell settings
bindsym \$mod+l exec ${REPO_DIR}/bin/pizza-shell lock
bindsym \$mod+Shift+s exec ${REPO_DIR}/bin/pizza-shell screenshot
EOF
    if [[ -f "${dir}/config" ]] && ! grep -q "pizza-shell.conf" "${dir}/config"; then
        echo -e "\ninclude ~/.config/sway/pizza-shell.conf" >> "${dir}/config"
    fi
    ok "Sway config written to ${dir}/pizza-shell.conf"
}

if [[ "$TARGET_COMPOSITOR" == "all" ]]; then
    setup_niri
    setup_hyprland
    setup_mango
    setup_sway
elif [[ "$TARGET_COMPOSITOR" == "auto" ]]; then
    found=0
    if command -v niri &>/dev/null || [[ -d "${HOME}/.config/niri" ]]; then setup_niri; found=1; fi
    if command -v Hyprland &>/dev/null || [[ -d "${HOME}/.config/hypr" ]]; then setup_hyprland; found=1; fi
    if command -v mango &>/dev/null || command -v mangowc &>/dev/null || [[ -d "${HOME}/.config/mango" ]]; then setup_mango; found=1; fi
    if command -v sway &>/dev/null || [[ -d "${HOME}/.config/sway" ]]; then setup_sway; found=1; fi
    if [[ "$found" -eq 0 ]]; then
        log "No compositor detected; generating configs for Niri, Hyprland, MangoWC, and Sway..."
        setup_niri; setup_hyprland; setup_mango; setup_sway
    fi
else
    case "$TARGET_COMPOSITOR" in
        niri) setup_niri ;;
        hyprland) setup_hyprland ;;
        mango|mangowc) setup_mango ;;
        sway) setup_sway ;;
        *) err "Unknown compositor: ${TARGET_COMPOSITOR}"; exit 1 ;;
    esac
fi

ok "Pizza Shell installation complete! Run '${REPO_DIR}/launch.sh' or 'pizza-shell reload' to start."
