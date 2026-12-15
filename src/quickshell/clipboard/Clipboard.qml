import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "../"
import "../reusables"

ShellOverlayWindow {
    id: clipboardWindow

    screen: ClipboardController.screen
    WlrLayershell.namespace: "qs-clipboard"
    visible: ClipboardController.isVisible
    overlayOpen: ClipboardController.isVisible
    carveBarHole: false
    dismissOnOutsideClick: true
    focusTarget: searchInput

    onOutsideClicked: ClipboardController.hide()
    onEscapeDismissed: ClipboardController.hide()

    readonly property bool isDark: !ThemeBackend.isLight
    readonly property bool isRu: I18n.currentLang === "ru"
    readonly property string cacheDir: (typeof Caching !== "undefined" && Caching.getCacheDir) ? Caching.getCacheDir("clipboard") : ""
    property var allClips: []
    property var filteredClips: []
    property int selectedIndex: 0
    property string query: ""

    function refreshClips() {
        const baseCmd = ["serpantinum-core", "clipboard", "list", "0", "50"];
        clipFetcher.command = cacheDir ? baseCmd.concat(["--cache-dir", cacheDir]) : baseCmd;
        clipFetcher.running = true;
    }

    function applyFilter() {
        const q = query.trim().toLowerCase();
        let out = [];
        for (let i = 0; i < allClips.length; i++) {
            const it = allClips[i];
            const txt = String(it.content || "");
            if (q === "" || txt.toLowerCase().indexOf(q) >= 0) {
                out.push(it);
            }
        }
        out.sort((a, b) => (b.pinned ? 1 : 0) - (a.pinned ? 1 : 0));
        filteredClips = out;
        selectedIndex = out.length > 0 ? Math.min(selectedIndex, out.length - 1) : -1;
        if (selectedIndex < 0 && out.length > 0) selectedIndex = 0;
    }

    function copyClip(id) {
        Quickshell.execDetached(["serpantinum-core", "clipboard", "copy", String(id)]);
        ClipboardController.hide();
    }

    function pinClip(id) {
        const baseCmd = ["serpantinum-core", "clipboard", "pin", String(id)];
        Quickshell.execDetached(cacheDir ? baseCmd.concat(["--cache-dir", cacheDir]) : baseCmd);
        for (let i = 0; i < allClips.length; i++) {
            if (String(allClips[i].id) === String(id)) {
                allClips[i] = Object.assign({}, allClips[i], { pinned: !allClips[i].pinned });
                break;
            }
        }
        applyFilter();
    }

    function deleteClip(id) {
        const baseCmd = ["serpantinum-core", "clipboard", "delete", String(id)];
        Quickshell.execDetached(cacheDir ? baseCmd.concat(["--cache-dir", cacheDir]) : baseCmd);
        allClips = allClips.filter(c => String(c.id) !== String(id));
        applyFilter();
    }

    function clearAll() {
        const baseCmd = ["serpantinum-core", "clipboard", "wipe"];
        Quickshell.execDetached(cacheDir ? baseCmd.concat(["--cache-dir", cacheDir]) : baseCmd);
        allClips = [];
        applyFilter();
    }

    onOverlayOpenChanged: {
        if (overlayOpen) {
            query = "";
            searchInput.text = "";
            selectedIndex = 0;
            refreshClips();
            Qt.callLater(() => searchInput.forceActiveFocus());
        }
    }

    Process {
        id: clipFetcher
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const parsed = JSON.parse(text.trim());
                    clipboardWindow.allClips = Array.isArray(parsed) ? parsed : (Array.isArray(parsed.items) ? parsed.items : []);
                } catch (e) {
                    clipboardWindow.allClips = [];
                }
                clipboardWindow.applyFilter();
            }
        }
    }

    implicitWidth: screen ? screen.width : 1920
    implicitHeight: screen ? screen.height : 1080

    // Click anywhere outside cardContainer to dismiss
    MouseArea {
        anchors.fill: parent
        z: 0
        onClicked: ClipboardController.hide()
    }

    Rectangle {
        id: cardContainer
        z: 1
        anchors.centerIn: parent
        width: Math.min(parent.width - 40, 560)
        height: Math.min(parent.height - 80, 460)
        radius: 26
        color: "transparent"
        border.width: 1
        border.color: clipboardWindow.isDark ? Qt.rgba(1, 1, 1, 0.24) : Qt.rgba(0, 0, 0, 0.16)

        // Absorb clicks inside the card so outside backdrop doesn't trigger
        MouseArea {
            anchors.fill: parent
            z: -5
            onClicked: {}
        }

        WallpaperBlur {
            z: -2
            anchors.fill: parent
            alwaysOn: true
            surfaceEnabled: clipboardWindow.overlayOpen
            radius: parent.radius
            blurStrength: 0.45
            tint: 0.0
            rim: 0.90
            bezelSize: 22
        }

        Rectangle {
            z: -1
            anchors.fill: parent
            radius: parent.radius
            color: clipboardWindow.isDark ? Qt.rgba(0.08, 0.09, 0.11, 0.42) : Qt.rgba(0.96, 0.97, 0.99, 0.48)
        }

        // Inner specular edge
        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: parent.radius - 1
            color: "transparent"
            border.width: 1
            border.color: clipboardWindow.isDark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.65)
            z: 20
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 12

            // Top macOS Spotlight-style search bar
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 40
                spacing: 8

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 20
                    color: clipboardWindow.isDark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.06)
                    border.width: 1
                    border.color: clipboardWindow.isDark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0, 0, 0, 0.08)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        spacing: 8

                        Text {
                            text: "󰍉"
                            font.family: ThemeBackend.iconFont
                            font.pixelSize: 16
                            color: ThemeBackend.subtext0
                        }

                        TextInput {
                            id: searchInput
                            Layout.fillWidth: true
                            font.family: ThemeBackend.fontFamily
                            font.pixelSize: 14
                            color: ThemeBackend.text
                            clip: true
                            onTextChanged: {
                                clipboardWindow.query = text;
                                clipboardWindow.applyFilter();
                            }
                            Keys.onEscapePressed: ClipboardController.hide()
                            Keys.onUpPressed: if (clipboardWindow.filteredClips.length > 0) clipboardWindow.selectedIndex = Math.max(0, clipboardWindow.selectedIndex - 1)
                            Keys.onDownPressed: if (clipboardWindow.filteredClips.length > 0) clipboardWindow.selectedIndex = Math.min(clipboardWindow.filteredClips.length - 1, clipboardWindow.selectedIndex + 1)
                            onAccepted: {
                                if (clipboardWindow.selectedIndex >= 0 && clipboardWindow.selectedIndex < clipboardWindow.filteredClips.length) {
                                    clipboardWindow.copyClip(clipboardWindow.filteredClips[clipboardWindow.selectedIndex].id);
                                }
                            }

                            Text {
                                anchors.fill: parent
                                verticalAlignment: Text.AlignVCenter
                                visible: parent.text === ""
                                text: clipboardWindow.isRu ? "Поиск в буфере обмена..." : "Search clipboard..."
                                font: parent.font
                                color: ThemeBackend.subtext0
                                opacity: 0.7
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.preferredWidth: clearLbl.implicitWidth + 22
                    Layout.fillHeight: true
                    radius: 20
                    color: clearMa.containsMouse
                        ? Qt.alpha(ThemeBackend.red, 0.28)
                        : (clipboardWindow.isDark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.06))
                    border.width: 1
                    border.color: clipboardWindow.isDark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0, 0, 0, 0.08)

                    Text {
                        id: clearLbl
                        anchors.centerIn: parent
                        text: clipboardWindow.isRu ? "Очистить" : "Clear"
                        font.family: ThemeBackend.fontFamily
                        font.weight: Font.Medium
                        font.pixelSize: 12
                        color: clearMa.containsMouse ? ThemeBackend.red : ThemeBackend.text
                    }

                    MouseArea {
                        id: clearMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: clipboardWindow.clearAll()
                    }
                }

                Rectangle {
                    Layout.preferredWidth: 40
                    Layout.fillHeight: true
                    radius: 20
                    color: closeMa.containsMouse
                        ? (clipboardWindow.isDark ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(0, 0, 0, 0.12))
                        : (clipboardWindow.isDark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.06))
                    border.width: 1
                    border.color: clipboardWindow.isDark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0, 0, 0, 0.08)

                    Text {
                        anchors.centerIn: parent
                        text: "󰅖"
                        font.family: ThemeBackend.iconFont
                        font.pixelSize: 15
                        color: ThemeBackend.text
                    }

                    MouseArea {
                        id: closeMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ClipboardController.hide()
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: clipboardWindow.isDark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.08)
            }

            // Clipboard items list
            ListView {
                id: clipList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 4
                model: clipboardWindow.filteredClips
                currentIndex: clipboardWindow.selectedIndex

                Text {
                    visible: clipboardWindow.filteredClips.length === 0
                    anchors.centerIn: parent
                    text: clipboardWindow.isRu ? "Буфер обмена пуст" : "Clipboard is empty"
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: 14
                    color: ThemeBackend.subtext0
                    opacity: 0.7
                }

                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    width: clipList.width
                    height: 44
                    radius: 12
                    readonly property bool isSel: index === clipboardWindow.selectedIndex
                    color: isSel ? ThemeBackend.mauve : (rowMa.containsMouse ? (clipboardWindow.isDark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.06)) : "transparent")

                    MouseArea {
                        id: rowMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: clipboardWindow.selectedIndex = index
                        onClicked: clipboardWindow.copyClip(modelData.id)
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 10
                        spacing: 10

                        Text {
                            text: modelData.type === "image" ? "󰋩" : (modelData.pinned ? "󰐃" : "󰆏")
                            font.family: ThemeBackend.iconFont
                            font.pixelSize: 15
                            color: isSel ? ThemeBackend.crust : (modelData.pinned ? ThemeBackend.mauve : ThemeBackend.subtext0)
                        }

                        Text {
                            Layout.fillWidth: true
                            text: modelData.type === "image"
                                ? (clipboardWindow.isRu ? "[Изображение]" : "[Image]")
                                : String(modelData.content || "").replace(/\s+/g, " ").trim()
                            font.family: ThemeBackend.fontFamily
                            font.pixelSize: 13
                            color: isSel ? "#ffffff" : ThemeBackend.text
                            elide: Text.ElideRight
                        }

                        Text {
                            visible: rowMa.containsMouse || modelData.pinned
                            text: "󰐃"
                            font.family: ThemeBackend.iconFont
                            font.pixelSize: 13
                            color: isSel ? ThemeBackend.crust : (modelData.pinned ? ThemeBackend.mauve : ThemeBackend.subtext0)
                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -4
                                cursorShape: Qt.PointingHandCursor
                                onClicked: clipboardWindow.pinClip(modelData.id)
                            }
                        }

                        Text {
                            visible: rowMa.containsMouse
                            text: "󰅖"
                            font.family: ThemeBackend.iconFont
                            font.pixelSize: 13
                            color: isSel ? "#ffffff" : ThemeBackend.subtext0
                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -4
                                cursorShape: Qt.PointingHandCursor
                                onClicked: clipboardWindow.deleteClip(modelData.id)
                            }
                        }
                    }
                }
            }
        }
    }
}
