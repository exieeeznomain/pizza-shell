import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "reusables"

ShellOverlayWindow {
    id: panel
    visible: overlayOpen
    exclusiveKeyboardFocus: true
    dismissOnOutsideClick: true
    focusTarget: input
    WlrLayershell.namespace: "pizza-switcher"
    BackgroundEffect.blurRegion: Region { item: ThemeBackend.liquidGlass ? null : card; radius: card.radius }
    onOutsideClicked: cancel()
    onEscapeDismissed: cancel()

    SubscriptionGate { target: WindowTracker; wanted: true }
    IpcHandler {
        target: "appSwitcher"
        function next(): void { panel.cycle(1) }
        function previous(): void { panel.cycle(-1) }
        function cancel(): void { panel.cancel() }
    }

    property var apps: []
    property int selected: 0
    property int windowIndex: 0
    readonly property var current: apps[selected] || null
    readonly property var chosen: current?.windows[windowIndex] || null
    readonly property bool light: ThemeBackend.isLight
    readonly property color ink: light ? "#171820" : "#ffffff"

    Connections {
        target: WindowTracker
        enabled: panel.overlayOpen
        function onUpdated() {
            const live = new Set(WindowTracker.windows.map(w => w.id));
            if (!panel.apps.some(g => g.windows.some(w => !live.has(w.id)))) return;
            const currentId = panel.chosen?.id;
            const remaining = panel.apps.map(g => Object.assign({}, g, {
                windows: g.windows.filter(w => live.has(w.id))
            })).filter(g => g.windows.length);
            if (!remaining.length) { panel.cancel(); return; }
            panel.apps = remaining;
            const idx = remaining.findIndex(g => g.windows.some(w => w.id === currentId));
            panel.selectApp(idx < 0 ? Math.min(panel.selected,remaining.length-1) : idx);
            panel.windowIndex = Math.max(0,panel.current.windows.findIndex(w => w.id === currentId));
        }
    }

    function cycle(direction) {
        if (!overlayOpen) {
            const groups = WindowTracker.groupOrder.map(key => WindowTracker.groups[key])
                .filter(g => g && g.windows.length)
                .sort((a,b) => Number(b.focused)-Number(a.focused) || b.activeWindow.lastFocus-a.activeWindow.lastFocus);
            if (!groups.length) return;
            apps = groups.map(g => {
                const entry = AppMatcher.entry(g.desktopId);
                return { name: entry?.name || g.appId || g.activeWindow.title,
                         icon: AppMatcher.iconSource(entry?.icon || g.appId), windows: g.windows.slice() };
            });
            screen = Compositor.focusedScreen() || Quickshell.screens[0];
            selected = groups[0].focused ? 0 : (direction > 0 ? -1 : 0);
            overlayOpen = true;
        }
        selectApp((selected + direction + apps.length) % apps.length);
    }
    function selectApp(i) {
        selected = i;
        windowIndex = 0;
        expiry.restart();
    }
    function cycleWindow(step) {
        const n = current.windows.length;
        windowIndex = (windowIndex + step + n) % n;
        expiry.restart();
    }
    function cancel() {
        expiry.stop();
        overlayOpen = false;
        apps = [];
    }
    function acceptSelection() {
        if (!overlayOpen) return;
        const win = WindowTracker.windows.find(w => w.id === chosen?.id);
        cancel();
        if (!win) return;
        if (Compositor.name === "niri")
            Quickshell.execDetached(["niri", "msg", "action", "focus-window", "--id", String(win.nativeId)]);
        else WindowTracker.focusWindow(win);
    }
    Timer { id: expiry; interval: 8000; onTriggered: panel.cancel() }

    Item {
        id: input
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            switch (event.key) {
            case Qt.Key_Tab: case Qt.Key_Backtab:
                panel.cycle(event.key === Qt.Key_Backtab || (event.modifiers & Qt.ShiftModifier) ? -1 : 1); break;
            case Qt.Key_Left: panel.cycle(-1); break;
            case Qt.Key_Right: panel.cycle(1); break;
            case Qt.Key_Up: panel.cycleWindow(-1); break;
            case Qt.Key_Down: panel.cycleWindow(1); break;
            case Qt.Key_Escape: panel.cancel(); break;
            case Qt.Key_Return: case Qt.Key_Enter: case Qt.Key_Space: panel.acceptSelection(); break;
            default: return;
            }
            event.accepted = true;
        }
        Keys.onReleased: event => {
            if (event.key === Qt.Key_Alt && !event.isAutoRepeat) panel.acceptSelection();
        }
    }

    Rectangle {
        id: card
        anchors.centerIn: parent
        readonly property int tile: Math.min(104, Math.floor((panel.width-84)/Math.min(10,Math.max(1,panel.apps.length))))
        width: Math.max(224, Math.min(10,panel.apps.length)*tile + 32)
        height: tile+71
        radius: 32
        color: ThemeBackend.liquidGlass
            ? "transparent"
            : (panel.light ? "#d8f5f6fd" : "#cd22232b")
        WallpaperBlur {
            z: -1
            anchors.fill: parent
            radius: card.radius
            standalone: true
            surfaceEnabled: panel.overlayOpen && ThemeBackend.liquidGlass
            alwaysOn: true
            directSampling: true
            bezelSize: 16
            rim: 0.28
            blurStrength: 0.32
        }
        scale: panel.overlayOpen ? 1 : 0.93
        Behavior on scale { NumberAnimation { duration: 145; easing.type: Easing.OutCubic } }
        ListView {
            id: strip
            anchors.horizontalCenter: parent.horizontalCenter
            y: 15
            width: Math.min(10,panel.apps.length)*card.tile
            height: card.tile
            orientation: ListView.Horizontal
            clip: true
            model: panel.apps
            currentIndex: panel.selected
            highlightMoveDuration: 100
            highlight: Rectangle {
                radius: 22
                color: panel.light ? "#22000000" : "#38ffffff"
            }
            delegate: Item {
                id: tileItem
                required property int index
                required property var modelData
                width: card.tile
                height: width
                Image {
                    id: img
                    anchors.centerIn: parent
                    width: parent.width*0.78
                    height: width
                    source: tileItem.modelData.icon
                    sourceSize: Qt.size(144,144)
                    fillMode: Image.PreserveAspectFit
                    mipmap: true
                }
                Text {
                    anchors.centerIn: parent
                    visible: img.status !== Image.Ready
                    text: tileItem.modelData.name.slice(0,1).toUpperCase()
                    color: panel.ink
                    font.pixelSize: 38
                }
                Rectangle {
                    visible: tileItem.modelData.windows.length > 1
                    anchors { right: parent.right; bottom: parent.bottom; margins: 7 }
                    width: 22; height: 22; radius: 11; color: "#0064d8"
                    Text { anchors.centerIn: parent; color: "white"; text: tileItem.modelData.windows.length; font.bold: true }
                }
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onPositionChanged: if (panel.selected !== tileItem.index) panel.selectApp(tileItem.index)
                    onClicked: { if (panel.selected !== tileItem.index) panel.selectApp(tileItem.index); panel.acceptSelection(); }
                }
            }
        }
        Text {
            anchors.top: strip.bottom
            anchors.topMargin: 6
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width-28
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideMiddle
            color: panel.ink
            font.family: ThemeBackend.sfProFont
            font.pixelSize: 15
            font.weight: Font.DemiBold
            text: panel.current ? panel.current.name + (panel.current.windows.length > 1
                ? "   " + (panel.windowIndex+1) + "/" + panel.current.windows.length + "  ·  " + (panel.chosen?.title || "") : "") : ""
        }
    }
}
