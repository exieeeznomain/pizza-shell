<div align="center">
  <img src="src/assets/pizza-logo.png" width="120" alt="Pizza Shell" />
  <h1>Pizza Shell</h1>
  <p>Wayland desktop shell built with Quickshell (Qt6/QML) and Rust.</p>

  <p>
    <img src="https://img.shields.io/badge/Open%20Source-Yes-ff7a00?style=flat-square" alt="Open Source" />
    <img src="https://img.shields.io/badge/License-AGPL--3.0-blue?style=flat-square" alt="License AGPL-3.0" />
    <img src="https://img.shields.io/badge/Version-0.1--beta-orange?style=flat-square" alt="Version 0.1-beta" />
    <img src="https://img.shields.io/badge/Wayland-Quickshell-6e56cf?style=flat-square" alt="Wayland Quickshell" />
    <img src="https://img.shields.io/badge/Core-Rust%20%2B%20QML-de5b2b?style=flat-square" alt="Rust + QML" />
  </p>

  <p>
    <img src="https://img.shields.io/badge/Arch%20Linux-1793D1?style=flat-square&logo=arch-linux&logoColor=white" alt="Arch Linux" />
    <img src="https://img.shields.io/badge/Fedora-51A2DA?style=flat-square&logo=fedora&logoColor=white" alt="Fedora" />
    <img src="https://img.shields.io/badge/Debian%20%2F%20Ubuntu-A81D33?style=flat-square&logo=debian&logoColor=white" alt="Debian/Ubuntu" />
  </p>
</div>

## Overview

Desktop shell for Wayland compositors with a macOS-inspired layout (menu bar, control center, dock, spotlight launcher, lockscreen, floating settings).

Components:
- `src/quickshell/` - QML UI, shaders (`liquid_glass.frag`), compositor state backends
- `tools/pizza-core/` - Rust helper (`pizza-core`) for system control and metrics
- `tools/pizza-wallpapers/` - Rust wallpaper picker/indexer (`pizza-wallpapers`, defaults to `26-Tahoe-Dark-6K.png`)
- `bin/pizza-shell`, `bin/pizza-shelld`, `bin/pizza-cli` - daemon and CLI wrappers

## Install

Quick install (checks `git`/`python3`, clones repo, builds Rust binaries, compiles shaders, configures PAM and compositor):

```bash
curl -fsSL https://raw.githubusercontent.com/exieeeznomain/pizza-shell/master/install/get.sh | bash
```

Existing compositor configs are backed up as `*.pizza-bak` before adding `pizza-shell` includes.

### Manual install on Arch Linux

```bash
sudo pacman -Sy --needed git base-devel rust cargo jq curl unzip \
  qt6-base qt6-declarative qt6-shadertools qt6-5compat \
  brightnessctl pamixer playerctl networkmanager bluez bluez-utils \
  grim slurp wl-clipboard cliphist wf-recorder matugen swww libnotify python

yay -S --needed quickshell-git

git clone https://github.com/exieeeznomain/pizza-shell.git
cd pizza-shell
./install.sh
```

`install.sh` also supports Fedora (`dnf`) and Debian/Ubuntu (`apt-get`). On NixOS, declare `quickshell`, Qt6, and Rust tools in your Nix configuration and run `bin/pizza-shelld start`.

## Compositors

Requires Wayland with `wlr-layer-shell` (X11 is not supported):

- `niri`: full support (workspaces, windows, display arrangement/mode/scale/refresh rate, autostart & keybinds)
- `hyprland`, `mango`, `sway`: autostart, keybinds, workspaces/focus, basic output controls
- Other `wlr-layer-shell` compositors: shell UI runs, workspace and display management are limited

## CLI

Available after opening a new shell or running `source ~/.bashrc`:

```bash
pizza-shell start
pizza-shell stop
pizza-shell restart
pizza-shell reload
pizza-shell status
pizza-shell settings
pizza-shell wallpapers
pizza-shell lock
```

## License

[AGPL-3.0](LICENSE.md)
