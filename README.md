# Pizza Shell `v0.1 beta`

A macOS Tahoe 26–inspired Wayland desktop shell built with **Quickshell**, **Qt 6**, and **Rust** by `@exieeeznomain`.

## Features
- **Menu Bar & Control Center** (`MacMenuBar.qml`, `MacControlCenter.qml`) with inline Wi-Fi, Bluetooth, Brightness, Audio, Night Shift, and Media controls
- **Liquid Glass Dock** (`DockContainer.qml`) with full-pill capsule and app popups
- **Spotlight Launcher** (`MacSpotlight.qml`), **Clipboard** (`Clipboard.qml`), and **Screenshot Toolbar** (`ScreenshotOverlay.qml`)
- **Rust Wallpaper Picker** (`tools/pizza-wallpapers`, `PizzaWallpapers.qml`) with 2-thread thumbnail caching and 15 official macOS 6K wallpapers
- **macOS Lock Screen** (`LockClock.qml`, `LockDashboard.qml`) with `SF Pro Display` Liquid Glass clock and PAM unlock
- **Floating Settings Window** (`SettingsWindow.qml`) + live compositor **Keybinds** tab (`KeybindsTab.qml`)
- **Supports**: Niri, Hyprland, MangoWC, Sway

## Quick Install
```bash
curl -fsSL "https://raw.githubusercontent.com/exieeeznomain/pizza-shell/master/install/get.sh" | bash
```
