import QtQuick
import QtQuick.Window
import Quickshell
import Quickshell.Wayland
import "../"

FloatingWindow {
    id: win
    title: "Pizza Shell Settings"
    color: "transparent"
    implicitWidth: 840
    implicitHeight: 660
    visible: false

    minimumSize: Qt.size(480, 360)

    // The compositor samples the scene under the window on every frame,
    // including during a native Wayland move or resize.
    Region {
        id: settingsRegion
        item: win.contentItem
        radius: guidePopup.frameRadius
    }
    BackgroundEffect.blurRegion: guidePopup.liveBackdrop ? settingsRegion : null

    // Keep Quickshell's window lifecycle, but let the settings toolbar own the frame.
    Binding {
        target: guidePopup.Window.window
        property: "flags"
        value: Qt.Window | Qt.FramelessWindowHint
        when: guidePopup.Window.window !== null
        restoreMode: Binding.RestoreNone
    }

    // Frameless windows have no native resize handles.
    Repeater {
        model: [Qt.LeftEdge, Qt.RightEdge, Qt.TopEdge, Qt.BottomEdge,
                Qt.LeftEdge | Qt.TopEdge, Qt.RightEdge | Qt.TopEdge,
                Qt.LeftEdge | Qt.BottomEdge, Qt.RightEdge | Qt.BottomEdge]
        delegate: MouseArea {
            required property int modelData
            readonly property bool leftEdge: !!(modelData & Qt.LeftEdge)
            readonly property bool topEdge: !!(modelData & Qt.TopEdge)
            readonly property bool horizontal: leftEdge || !!(modelData & Qt.RightEdge)
            readonly property bool vertical: topEdge || !!(modelData & Qt.BottomEdge)
            readonly property bool corner: horizontal && vertical
            readonly property real grip: guidePopup.s(corner ? 10 : 4)
            enabled: !guidePopup.maximized
            z: corner ? 12 : 11
            width: horizontal ? grip : parent.width
            height: vertical ? grip : parent.height
            x: leftEdge ? 0 : parent.width - width
            y: topEdge ? 0 : parent.height - height
            cursorShape: corner ? (leftEdge === topEdge ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor)
                : horizontal ? Qt.SizeHorCursor : Qt.SizeVerCursor
            onPressed: win.startSystemResize(modelData)
        }
    }

    property string activeArg: ""

    function openSettings(tab) {
        let t = (tab !== undefined && tab !== null) ? String(tab) : "";
        win.activeArg = t;
        if (!win.visible) {
            win.visible = true;
        }
        if (win.minimized) win.minimized = false;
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
        if (win.minimized) {
            openSettings(t);
        } else if (t !== "" && t !== win.activeArg) {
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
