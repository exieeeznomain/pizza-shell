pragma Singleton
import QtQuick
import Quickshell

QtObject {
    id: core

    readonly property string appName: "Pizza Shell"
    readonly property string version: "v0.1 beta"
    readonly property string author: "@exieeeznomain"
    readonly property string repoUrl: "https://github.com/exieeeznomain/pizza-shell"

    readonly property bool isDark: typeof ThemeBackend !== "undefined" ? !ThemeBackend.isLight : true
    readonly property string uiFont: typeof ThemeBackend !== "undefined" ? ThemeBackend.sfProFont : "sans-serif"
    readonly property string iconFont: typeof ThemeBackend !== "undefined" ? ThemeBackend.iconFont : "Symbols Nerd Font"
    readonly property bool isRu: typeof I18n !== "undefined" ? I18n.currentLang === "ru" : false

    readonly property real batteryPercent: (typeof SysData !== "undefined" && !isNaN(SysData.batteryCapacity)) ? Math.round(SysData.batteryCapacity) : 100
    readonly property bool isCharging: typeof SysData !== "undefined" ? Boolean(SysData.isCharging) : false
    readonly property bool wifiConnected: typeof Connectivity !== "undefined" ? Connectivity.wifiConnected !== false : true

    function openSettings(tab) {
        if (typeof ShellRouter !== "undefined") {
            ShellRouter.embeddedSettings("open", tab || "");
        }
    }

    function toggleSettings(tab) {
        if (typeof ShellRouter !== "undefined") {
            ShellRouter.embeddedSettings("toggle", tab || "");
        }
    }

    function openWallpapers() {
        if (typeof ShellRouter !== "undefined") {
            ShellRouter.toggle("wallpaper");
        }
    }

    function openSpotlight() {
        if (typeof ShellRouter !== "undefined") {
            ShellRouter.toggle("launcher");
        }
    }

    function openClipboard() {
        if (typeof ShellRouter !== "undefined") {
            ShellRouter.toggle("clipboard");
        }
    }

    function lockScreen() {
        if (typeof ShellRouter !== "undefined") {
            ShellRouter.handleCommand("lock", "", "");
        }
    }

    function reloadShell() {
        Quickshell.reload(true);
    }
}
