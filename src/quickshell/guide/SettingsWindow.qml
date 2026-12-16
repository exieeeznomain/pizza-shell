import QtQuick
import Quickshell
import "../"

FloatingWindow {
    id: win
    title: "Pizza Shell Settings"
    color: "transparent"
    implicitWidth: 960
    implicitHeight: 650
    minimumSize: Qt.size(720, 480)
    visible: false

    property string activeArg: ""

    function openSettings(tab) {
        let t = (tab !== undefined && tab !== null) ? String(tab) : "";
        win.activeArg = t;
        if (!win.visible) {
            win.visible = true;
        }
        guidePopup.visible = true;
        if (t !== "") {
            guidePopup.activate(t);
        }
        guidePopup.forceActiveFocus();
    }

    function closeSettings() {
        if (!win.visible) return;
        guidePopup.closePopup();
    }

    function toggleSettings(tab) {
        let t = (tab !== undefined && tab !== null) ? String(tab) : "";
        if (!win.visible) {
            openSettings(t);
            return;
        }
        if (t !== "" && t !== win.activeArg) {
            win.activeArg = t;
            guidePopup.activate(t);
        } else {
            closeSettings();
        }
    }

    onVisibleChanged: {
        if (win.visible) {
            guidePopup.visible = true;
        } else {
            guidePopup.visible = false;
        }
    }

    Component.onCompleted: {
        if (typeof ShellRouter !== "undefined" && typeof ShellRouter.registerSettingsWindow === "function") {
            ShellRouter.registerSettingsWindow(win);
        }
    }

    Component.onDestruction: {
        if (typeof ShellRouter !== "undefined" && typeof ShellRouter.unregisterSettingsWindow === "function") {
            ShellRouter.unregisterSettingsWindow(win);
        }
    }

    GuidePopup {
        id: guidePopup
        anchors.fill: parent
        onDismissRequested: {
            win.visible = false;
            guidePopup.visible = false;
        }
    }
}
