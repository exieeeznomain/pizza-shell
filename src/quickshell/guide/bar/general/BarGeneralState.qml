import QtQuick
import "../../"
import "../../../"
import "../../../reusables"
import QtQuick.Window

GuideTab {
    id: barTabRoot

    ConfigSection {
        id: barCfg
        section: "bar"
    }

    readonly property var barSettings: barCfg.values
    readonly property string barPosition: barSettings.position !== undefined ? String(barSettings.position) : "top"
    readonly property var barMonitors: Array.isArray(barSettings.monitors) ? barSettings.monitors.slice() : null
    readonly property real currentBarWidth: barSettings.width !== undefined ? Number(barSettings.width) : 100
    readonly property real currentBarThickness: barSettings.height !== undefined ? Number(barSettings.height) : 40

    function windowForScreen(kind) {
        const windows = SurfaceRegistry.windowsOf(kind);
        const screen = barTabRoot.Window.window?.screen;
        return windows.find(w => w.screen?.name === screen?.name) || windows[0] || null;
    }

    readonly property var panel: windowForScreen("bars")
    readonly property var dock: windowForScreen("docks")

    onVisibleChanged: {
        if (!visible) barCfg.flush();
    }

    function setBarSettingDebounced(key, value) {
        barCfg.setDebounced(key, value, 100);
    }

    function flushBarSettings() {
        barCfg.flush();
    }

    function setBarMonitors(selected) {
        if (Array.isArray(selected)) {
            barCfg.set("monitors", selected.slice());
            return;
        }
        let current = Config.getSetting("bar", {});
        delete current.monitors;
        Config.setSetting("bar", current);
    }

}
