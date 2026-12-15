import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "../"
import "../reusables"
import "../singletons/widgetcontrols"

ShellOverlayWindow {
    id: spotWin

    screen: LauncherController.screen
    WlrLayershell.namespace: "qs-applauncher"
    visible: LauncherController.isVisible
    overlayOpen: LauncherController.isVisible
    carveBarHole: false
    dismissOnOutsideClick: true
    focusTarget: searchInput

    onOutsideClicked: LauncherController.hide()
    onEscapeDismissed: LauncherController.hide()

    readonly property bool isDark: !ThemeBackend.isLight
    readonly property bool isRu: I18n.currentLang === "ru"

    property string mode: "" // "", "apps", "files", "actions"
    property string query: ""
    property int selectedIndex: 0
    property var results: []
    property var fileItems: []

    readonly property bool expanded: query.trim() !== "" || mode !== ""

    function rebuildResults() {
        const q = query.trim().toLowerCase();
        let out = [];

        if (mode === "files") {
            for (let i = 0; i < fileItems.length; i++) {
                const f = fileItems[i];
                if (q === "" || f.name.toLowerCase().indexOf(q) >= 0) {
                    out.push({ kind: "file", name: f.name, sub: f.path, icon: "󰈔", path: f.path });
                }
            }
        } else if (mode === "actions") {
            const acts = [
                { name: isRu ? "Системные настройки" : "System Settings", sub: "Pizza Shell", icon: "󰒓", fn: () => ShellRouter.toggle("settings") },
                { name: isRu ? "Обои" : "Wallpapers", sub: "Pizza Wallpapers", icon: "󰸉", fn: () => ShellRouter.toggle("wallpaper") },
                { name: isRu ? "Скриншот" : "Screenshot", sub: isRu ? "Снимок экрана" : "Capture Screen", icon: "󰹑", fn: () => Quickshell.execDetached(["/home/exieeez/Project/pizza-shell/bin/serpantinum", "ipc", "call", "screenshot", "toggle"]) },
                { name: isRu ? "Буфер обмена" : "Clipboard", sub: isRu ? "История" : "History", icon: "󰅌", fn: () => ShellRouter.toggle("clipboard") },
                { name: isRu ? "Терминал" : "Terminal", sub: "Shell", icon: "󰆍", fn: () => Quickshell.execDetached(["sh", "-c", "command -v ghostty >/dev/null && ghostty || command -v kitty >/dev/null && kitty || alacritty"]) },
                { name: isRu ? "Заблокировать экран" : "Lock Screen", sub: "Lock", icon: "󰌾", fn: () => Quickshell.execDetached(["/home/exieeez/Project/pizza-shell/bin/serpantinum", "ipc", "call", "lock", "lock"]) }
            ];
            for (let i = 0; i < acts.length; i++) {
                if (q === "" || acts[i].name.toLowerCase().indexOf(q) >= 0) {
                    out.push({ kind: "action", name: acts[i].name, sub: acts[i].sub, icon: acts[i].icon, fn: acts[i].fn });
                }
            }
        } else {
            const apps = DesktopEntries.applications.values;
            for (let i = 0; i < apps.length; i++) {
                const a = apps[i];
                if (!a || a.noDisplay) continue;
                const nm = String(a.name || "");
                const cm = String(a.comment || a.genericName || "");
                if (q === "" || nm.toLowerCase().indexOf(q) >= 0 || cm.toLowerCase().indexOf(q) >= 0) {
                    out.push({ kind: "app", name: nm, sub: cm, icon: a.icon || "", entry: a });
                }
            }
            out.sort((a, b) => a.name.localeCompare(b.name));
        }

        results = out.slice(0, 60);
        selectedIndex = results.length > 0 ? 0 : -1;
    }

    function activateItem(item) {
        if (!item) return;
        LauncherController.hide();
        if (item.kind === "app" && item.entry) {
            item.entry.execute();
        } else if (item.kind === "file") {
            Quickshell.execDetached(["xdg-open", item.path]);
        } else if (item.kind === "action" && item.fn) {
            item.fn();
        }
    }

    onOverlayOpenChanged: {
        if (overlayOpen) {
            query = "";
            mode = "";
            searchInput.text = "";
            rebuildResults();
            fileProc.running = true;
            Qt.callLater(() => searchInput.forceActiveFocus());
        }
    }

    Process {
        id: fileProc
        command: ["sh", "-c", "find ~/Downloads ~/Documents ~/Desktop -maxdepth 2 -not -path '*/.*' 2>/dev/null | head -n 40"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                let arr = [];
                for (let i = 0; i < lines.length; i++) {
                    const p = lines[i].trim();
                    if (!p) continue;
                    const parts = p.split("/");
                    arr.push({ name: parts[parts.length - 1], path: p });
                }
                spotWin.fileItems = arr;
                if (spotWin.mode === "files") spotWin.rebuildResults();
            }
        }
    }

    implicitWidth: screen ? screen.width : 1920
    implicitHeight: screen ? screen.height : 1080

    MouseArea {
        anchors.fill: parent
        z: 0
        onClicked: LauncherController.hide()
    }

    Item {
        id: spotContainer
        z: 1
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(parent.height * 0.22)
        width: 660
        height: topRow.height + (spotWin.expanded ? resultsBox.height + 12 : 0)

        MouseArea {
            anchors.fill: parent
            z: -5
            onClicked: {}
        }

        // Top row: Spotlight Search pill + 4 circular Liquid Glass buttons
        RowLayout {
            id: topRow
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: 54
            spacing: 10

            // Spotlight Search Pill
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 54
                radius: 27
                color: spotWin.isDark ? Qt.rgba(0.08, 0.09, 0.11, 0.42) : Qt.rgba(0.96, 0.97, 0.99, 0.56)
                border.width: 1
                border.color: spotWin.isDark ? Qt.rgba(1, 1, 1, 0.22) : Qt.rgba(1, 1, 1, 0.72)

                WallpaperBlur {
                    z: -1
                    anchors.fill: parent
                    alwaysOn: true
                    surfaceEnabled: spotWin.overlayOpen
                    radius: parent.radius
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 20
                    anchors.rightMargin: 20
                    spacing: 12

                    Text {
                        text: "󰍉"
                        font.family: ThemeBackend.iconFont
                        font.pixelSize: 20
                        color: ThemeBackend.subtext0
                    }

                    TextInput {
                        id: searchInput
                        Layout.fillWidth: true
                        font.family: ThemeBackend.fontFamily
                        font.pixelSize: 18
                        color: ThemeBackend.text
                        clip: true
                        onTextChanged: {
                            spotWin.query = text;
                            spotWin.rebuildResults();
                        }
                        Keys.onEscapePressed: LauncherController.hide()
                        Keys.onUpPressed: if (spotWin.results.length > 0) spotWin.selectedIndex = Math.max(0, spotWin.selectedIndex - 1)
                        Keys.onDownPressed: if (spotWin.results.length > 0) spotWin.selectedIndex = Math.min(spotWin.results.length - 1, spotWin.selectedIndex + 1)
                        onAccepted: {
                            if (spotWin.selectedIndex >= 0 && spotWin.selectedIndex < spotWin.results.length) {
                                spotWin.activateItem(spotWin.results[spotWin.selectedIndex]);
                            }
                        }

                        Text {
                            anchors.fill: parent
                            verticalAlignment: Text.AlignVCenter
                            visible: parent.text === ""
                            text: spotWin.isRu ? "Поиск Spotlight" : "Spotlight Search"
                            font: parent.font
                            color: ThemeBackend.subtext0
                            opacity: 0.7
                        }
                    }
                }
            }

            // 4 circular mode buttons matching macOS Tahoe 26 Spotlight
            Repeater {
                model: [
                    { id: "apps", icon: "󰀻" },
                    { id: "files", icon: "󰉋" },
                    { id: "actions", icon: "󰌌" },
                    { id: "clipboard", icon: "󰅌" }
                ]
                delegate: Rectangle {
                    required property var modelData
                    readonly property bool isAct: spotWin.mode === modelData.id
                    Layout.preferredWidth: 54
                    Layout.preferredHeight: 54
                    radius: 27
                    color: isAct
                        ? ThemeBackend.mauve
                        : (cbMa.containsMouse
                            ? (spotWin.isDark ? Qt.rgba(1, 1, 1, 0.22) : Qt.rgba(1, 1, 1, 0.76))
                            : (spotWin.isDark ? Qt.rgba(0.08, 0.09, 0.11, 0.42) : Qt.rgba(0.96, 0.97, 0.99, 0.56)))
                    border.width: 1
                    border.color: spotWin.isDark ? Qt.rgba(1, 1, 1, 0.22) : Qt.rgba(1, 1, 1, 0.72)
                    scale: cbMa.pressed ? 0.92 : (cbMa.containsMouse ? 1.05 : 1.0)
                    Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }
                    Behavior on color { ColorAnimation { duration: 120 } }

                    WallpaperBlur {
                        z: -1
                        anchors.fill: parent
                        alwaysOn: true
                        surfaceEnabled: spotWin.overlayOpen
                        radius: parent.radius
                    }

                    Text {
                        anchors.centerIn: parent
                        text: modelData.icon
                        font.family: ThemeBackend.iconFont
                        font.pixelSize: 20
                        color: isAct ? ThemeBackend.crust : ThemeBackend.text
                    }

                    MouseArea {
                        id: cbMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (modelData.id === "clipboard") {
                                LauncherController.hide();
                                ShellRouter.toggle("clipboard");
                            } else {
                                spotWin.mode = (spotWin.mode === modelData.id) ? "" : modelData.id;
                                spotWin.rebuildResults();
                                searchInput.forceActiveFocus();
                            }
                        }
                    }
                }
            }
        }

        // Expanded Liquid Glass Results Panel
        Rectangle {
            id: resultsBox
            visible: spotWin.expanded
            anchors.top: topRow.bottom
            anchors.topMargin: 12
            anchors.left: parent.left
            anchors.right: parent.right
            height: visible ? Math.min(420, Math.max(120, resultsGrid.contentHeight + 24)) : 0
            radius: 24
            color: spotWin.isDark ? Qt.rgba(0.08, 0.09, 0.11, 0.44) : Qt.rgba(0.96, 0.97, 0.99, 0.58)
            border.width: 1
            border.color: spotWin.isDark ? Qt.rgba(1, 1, 1, 0.20) : Qt.rgba(1, 1, 1, 0.72)

            WallpaperBlur {
                z: -1
                anchors.fill: parent
                alwaysOn: true
                surfaceEnabled: spotWin.overlayOpen && resultsBox.visible
                radius: parent.radius
            }

            GridView {
                id: resultsGrid
                anchors.fill: parent
                anchors.margins: 12
                clip: true
                cellWidth: Math.floor(width / 5)
                cellHeight: 96
                model: spotWin.results

                delegate: Item {
                    required property var modelData
                    required property int index
                    width: resultsGrid.cellWidth
                    height: resultsGrid.cellHeight

                    readonly property bool isSel: index === spotWin.selectedIndex

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 4
                        radius: 14
                        color: isSel ? Qt.alpha(ThemeBackend.mauve, 0.28) : (appMa.containsMouse ? Qt.rgba(1, 1, 1, 0.12) : "transparent")
                        border.width: isSel ? 1 : 0
                        border.color: ThemeBackend.mauve

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 8
                            spacing: 6

                            Item {
                                Layout.alignment: Qt.AlignHCenter
                                width: 44
                                height: 44

                                Image {
                                    anchors.fill: parent
                                    visible: modelData.kind === "app" && modelData.icon !== ""
                                    source: (modelData.kind === "app" && modelData.icon !== "")
                                        ? (modelData.icon.startsWith("/") ? "file://" + modelData.icon : "image://icon/" + modelData.icon)
                                        : ""
                                    sourceSize: Qt.size(44, 44)
                                    fillMode: Image.PreserveAspectFit
                                    smooth: true
                                }

                                Text {
                                    anchors.centerIn: parent
                                    visible: modelData.kind !== "app" || modelData.icon === ""
                                    text: modelData.icon || "󰀻"
                                    font.family: ThemeBackend.iconFont
                                    font.pixelSize: 28
                                    color: ThemeBackend.text
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                text: modelData.name
                                font.family: ThemeBackend.fontFamily
                                font.pixelSize: 11
                                font.weight: Font.Medium
                                color: ThemeBackend.text
                                elide: Text.ElideRight
                            }
                        }

                        MouseArea {
                            id: appMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: spotWin.selectedIndex = index
                            onClicked: spotWin.activateItem(modelData)
                        }
                    }
                }
            }
        }
    }
}
