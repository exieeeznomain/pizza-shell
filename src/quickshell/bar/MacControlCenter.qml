import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris
import "../"
import "../reusables"

PopupWindow {
    id: ccPopup
    property var barWindow: null
    property bool open: false
    property int anchorX: 1600
    property int anchorY: 36

    visible: open
    anchor.window: barWindow
    anchor.rect.x: Math.max(8, Math.min((barWindow ? barWindow.width : 1920) - 344, anchorX - 280))
    anchor.rect.y: anchorY
    implicitWidth: 332
    implicitHeight: ccCol.implicitHeight + 16
    color: "transparent"

    onVisibleChanged: if (!visible) open = false

    readonly property bool isRu: I18n.currentLang === "ru"
    readonly property var player: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null
    readonly property string trackTitle: player && player.trackTitle ? player.trackTitle : (isRu ? "Исполняется" : "Not Playing")
    readonly property string artUrl: player && player.trackArtUrl ? player.trackArtUrl : ""
    property real briVal: (typeof Brightness !== "undefined" && !isNaN(Brightness.value)) ? Brightness.value : 0.75

    ColumnLayout {
        id: ccCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 8
        spacing: 10

        // Top section: Connectivity (left) + Now Playing (right)
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            // Left column: Wi-Fi pill + 2 circles
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 10

                // Wi-Fi wide glass pill
                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 64
                    Rectangle {
                        anchors.fill: parent
                        radius: 32
                        color: "transparent"
                        WallpaperBlur {
                            z: -1
                            anchors.fill: parent
                            standalone: true
                            screenOverride: ccPopup.barWindow ? ccPopup.barWindow.screen : null
                            surfaceEnabled: ccPopup.open
                            radius: parent.radius
                        }
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 14
                            spacing: 10
                            Rectangle {
                                width: 40; height: 40; radius: 20
                                color: "#ffffff"
                                Text {
                                    anchors.centerIn: parent
                                    text: "󰖩"
                                    font.family: ThemeBackend.iconFont
                                    font.pixelSize: 18
                                    color: "#0a84ff"
                                }
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                Text {
                                    text: "Wi-Fi"
                                    font.family: ThemeBackend.fontFamily
                                    font.weight: Font.DemiBold
                                    font.pixelSize: 13
                                    color: ThemeBackend.text
                                }
                                Text {
                                    text: (typeof Network !== "undefined" && Network.wifiSsid) ? Network.wifiSsid : (ccPopup.isRu ? "Подключено" : "Connected")
                                    font.family: ThemeBackend.fontFamily
                                    font.pixelSize: 11
                                    color: ThemeBackend.subtext0
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { ccPopup.open = false; ShellRouter.toggle("network", "wifi"); }
                        }
                    }
                }

                // 2 circular pills: Bluetooth + Night/Settings
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 64
                        Rectangle {
                            anchors.centerIn: parent
                            width: 64; height: 64; radius: 32
                            color: "transparent"
                            WallpaperBlur {
                                z: -1; anchors.fill: parent; standalone: true
                                screenOverride: ccPopup.barWindow ? ccPopup.barWindow.screen : null
                                surfaceEnabled: ccPopup.open; radius: parent.radius
                            }
                            Rectangle {
                                anchors.centerIn: parent; width: 46; height: 46; radius: 23
                                color: "#ffffff"
                                Text {
                                    anchors.centerIn: parent; text: "󰂯"
                                    font.family: ThemeBackend.iconFont; font.pixelSize: 20; color: "#0a84ff"
                                }
                            }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: { ccPopup.open = false; ShellRouter.toggle("network", "bt"); }
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 64
                        Rectangle {
                            anchors.centerIn: parent
                            width: 64; height: 64; radius: 32
                            color: "transparent"
                            WallpaperBlur {
                                z: -1; anchors.fill: parent; standalone: true
                                screenOverride: ccPopup.barWindow ? ccPopup.barWindow.screen : null
                                surfaceEnabled: ccPopup.open; radius: parent.radius
                            }
                            Rectangle {
                                anchors.centerIn: parent; width: 46; height: 46; radius: 23
                                color: "#ffffff"
                                Text {
                                    anchors.centerIn: parent; text: "󰑓"
                                    font.family: ThemeBackend.iconFont; font.pixelSize: 19; color: "#0a84ff"
                                }
                            }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: { ccPopup.open = false; ShellRouter.toggle("network"); }
                            }
                        }
                    }
                }
            }

            // Right column: Now Playing square glass card
            Item {
                Layout.preferredWidth: 148
                Layout.preferredHeight: 138
                Rectangle {
                    anchors.fill: parent
                    radius: 26
                    color: "transparent"
                    WallpaperBlur {
                        z: -1; anchors.fill: parent; standalone: true
                        screenOverride: ccPopup.barWindow ? ccPopup.barWindow.screen : null
                        surfaceEnabled: ccPopup.open; radius: parent.radius
                    }
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 6

                        Rectangle {
                            width: 44; height: 44; radius: 10
                            color: ThemeBackend.isLight ? Qt.rgba(0, 0, 0, 0.08) : Qt.rgba(1, 1, 1, 0.16)
                            clip: true
                            Image { anchors.fill: parent; source: ccPopup.artUrl; fillMode: Image.PreserveAspectCrop; visible: ccPopup.artUrl !== "" }
                            Text { anchors.centerIn: parent; visible: ccPopup.artUrl === ""; text: "󰎈"; font.family: ThemeBackend.iconFont; font.pixelSize: 20; color: ThemeBackend.text }
                        }

                        Item { Layout.fillHeight: true }

                        Text {
                            Layout.fillWidth: true
                            text: ccPopup.trackTitle
                            font.family: ThemeBackend.fontFamily
                            font.weight: Font.DemiBold
                            font.pixelSize: 12
                            color: ThemeBackend.text
                            elide: Text.ElideRight
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Item { Layout.fillWidth: true }
                            Text {
                                text: "󰒮"; font.family: ThemeBackend.iconFont; font.pixelSize: 18; color: ThemeBackend.text
                                MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: if (ccPopup.player && ccPopup.player.canGoPrevious) ccPopup.player.previous() }
                            }
                            Item { Layout.fillWidth: true }
                            Text {
                                text: (ccPopup.player && ccPopup.player.isPlaying) ? "󰏤" : "󰐊"
                                font.family: ThemeBackend.iconFont; font.pixelSize: 22; color: ThemeBackend.text
                                MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: if (ccPopup.player) ccPopup.player.togglePlaying() }
                            }
                            Item { Layout.fillWidth: true }
                            Text {
                                text: "󰒭"; font.family: ThemeBackend.iconFont; font.pixelSize: 18; color: ThemeBackend.text
                                MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: if (ccPopup.player && ccPopup.player.canGoNext) ccPopup.player.next() }
                            }
                            Item { Layout.fillWidth: true }
                        }
                    }
                }
            }
        }

        // Middle Row: Focus (DND) pill + 2 circular buttons (Settings, Wallpapers)
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 64
                Rectangle {
                    anchors.fill: parent
                    radius: 32
                    color: "transparent"
                    WallpaperBlur {
                        z: -1; anchors.fill: parent; standalone: true
                        screenOverride: ccPopup.barWindow ? ccPopup.barWindow.screen : null
                        surfaceEnabled: ccPopup.open; radius: parent.radius
                    }
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 14
                        spacing: 10
                        Rectangle {
                            width: 40; height: 40; radius: 20
                            color: "#ffffff"
                            Text {
                                anchors.centerIn: parent; text: "󰖔"
                                font.family: ThemeBackend.iconFont; font.pixelSize: 18; color: "#5e5ce6"
                            }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 0
                            Text {
                                text: ccPopup.isRu ? "Не беспокоить" : "Focus"
                                font.family: ThemeBackend.fontFamily; font.weight: Font.DemiBold; font.pixelSize: 12
                                color: ThemeBackend.text; elide: Text.ElideRight; Layout.fillWidth: true
                            }
                            Text {
                                text: (typeof Notifications !== "undefined" && Notifications.dnd) ? (ccPopup.isRu ? "Вкл." : "On") : (ccPopup.isRu ? "Выкл." : "Off")
                                font.family: ThemeBackend.fontFamily; font.pixelSize: 11; color: ThemeBackend.subtext0
                            }
                        }
                    }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: Config.setSetting("notifications.dnd", !(typeof Notifications !== "undefined" && Notifications.dnd))
                    }
                }
            }

            Item {
                Layout.preferredWidth: 64; Layout.preferredHeight: 64
                Rectangle {
                    anchors.fill: parent; radius: 32; color: "transparent"
                    WallpaperBlur {
                        z: -1; anchors.fill: parent; standalone: true
                        screenOverride: ccPopup.barWindow ? ccPopup.barWindow.screen : null
                        surfaceEnabled: ccPopup.open; radius: parent.radius
                    }
                    Text { anchors.centerIn: parent; text: "󰒓"; font.family: ThemeBackend.iconFont; font.pixelSize: 22; color: ThemeBackend.text }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { ccPopup.open = false; ShellRouter.toggle("settings"); } }
                }
            }

            Item {
                Layout.preferredWidth: 64; Layout.preferredHeight: 64
                Rectangle {
                    anchors.fill: parent; radius: 32; color: "transparent"
                    WallpaperBlur {
                        z: -1; anchors.fill: parent; standalone: true
                        screenOverride: ccPopup.barWindow ? ccPopup.barWindow.screen : null
                        surfaceEnabled: ccPopup.open; radius: parent.radius
                    }
                    Text { anchors.centerIn: parent; text: "󰸉"; font.family: ThemeBackend.iconFont; font.pixelSize: 22; color: ThemeBackend.text }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { ccPopup.open = false; ShellRouter.toggle("wallpaper"); } }
                }
            }
        }

        // Display Brightness slider card
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 62
            Rectangle {
                anchors.fill: parent; radius: 26; color: "transparent"
                WallpaperBlur {
                    z: -1; anchors.fill: parent; standalone: true
                    screenOverride: ccPopup.barWindow ? ccPopup.barWindow.screen : null
                    surfaceEnabled: ccPopup.open; radius: parent.radius
                }
                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 16; anchors.rightMargin: 16; anchors.topMargin: 10; anchors.bottomMargin: 10
                    spacing: 6
                    Text {
                        text: ccPopup.isRu ? "Дисплей" : "Display"
                        font.family: ThemeBackend.fontFamily; font.weight: Font.DemiBold; font.pixelSize: 12; color: ThemeBackend.text
                    }
                    RowLayout {
                        Layout.fillWidth: true; spacing: 10
                        Text { text: "󰃞"; font.family: ThemeBackend.iconFont; font.pixelSize: 14; color: ThemeBackend.text }
                        Item {
                            Layout.fillWidth: true; Layout.preferredHeight: 16
                            Rectangle {
                                anchors.left: parent.left; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                                height: 6; radius: 3; color: Qt.rgba(1, 1, 1, 0.28)
                                Rectangle { width: parent.width * ccPopup.briVal; height: parent.height; radius: 3; color: "#ffffff" }
                            }
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                x: Math.max(0, Math.min(parent.width - width, parent.width * ccPopup.briVal - width / 2))
                                width: 22; height: 14; radius: 7; color: "#ffffff"
                            }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onPressed: mouse => {
                                    ccPopup.briVal = Math.max(0.05, Math.min(1.0, mouse.x / width));
                                    Quickshell.execDetached(["brightnessctl", "set", Math.round(ccPopup.briVal * 100) + "%"]);
                                }
                                onPositionChanged: mouse => {
                                    if (pressed) {
                                        ccPopup.briVal = Math.max(0.05, Math.min(1.0, mouse.x / width));
                                        Quickshell.execDetached(["brightnessctl", "set", Math.round(ccPopup.briVal * 100) + "%"]);
                                    }
                                }
                            }
                        }
                        Text { text: "󰃠"; font.family: ThemeBackend.iconFont; font.pixelSize: 15; color: ThemeBackend.text }
                    }
                }
            }
        }

        // Sound Volume slider card
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 62
            Rectangle {
                anchors.fill: parent; radius: 26; color: "transparent"
                WallpaperBlur {
                    z: -1; anchors.fill: parent; standalone: true
                    screenOverride: ccPopup.barWindow ? ccPopup.barWindow.screen : null
                    surfaceEnabled: ccPopup.open; radius: parent.radius
                }
                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 16; anchors.rightMargin: 16; anchors.topMargin: 10; anchors.bottomMargin: 10
                    spacing: 6
                    Text {
                        text: ccPopup.isRu ? "Звук" : "Sound"
                        font.family: ThemeBackend.fontFamily; font.weight: Font.DemiBold; font.pixelSize: 12; color: ThemeBackend.text
                    }
                    RowLayout {
                        Layout.fillWidth: true; spacing: 10
                        Text { text: "󰕿"; font.family: ThemeBackend.iconFont; font.pixelSize: 14; color: ThemeBackend.text }
                        Item {
                            Layout.fillWidth: true; Layout.preferredHeight: 16
                            readonly property real volFrac: (typeof Audio !== "undefined") ? (Audio.sinkMuted ? 0 : Math.max(0, Math.min(1, Audio.sinkVolumePercent / 100))) : 0.5
                            Rectangle {
                                anchors.left: parent.left; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                                height: 6; radius: 3; color: Qt.rgba(1, 1, 1, 0.28)
                                Rectangle { width: parent.width * parent.parent.volFrac; height: parent.height; radius: 3; color: "#ffffff" }
                            }
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                x: Math.max(0, Math.min(parent.width - width, parent.width * parent.volFrac - width / 2))
                                width: 22; height: 14; radius: 7; color: "#ffffff"
                            }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onPressed: mouse => { if (typeof Audio !== "undefined" && Audio.effectiveSink) Audio.setVolumeAndUnmute(Audio.effectiveSink, Math.round(Math.max(0, Math.min(1, mouse.x / width)) * 100), false); }
                                onPositionChanged: mouse => { if (pressed && typeof Audio !== "undefined" && Audio.effectiveSink) Audio.setVolumeAndUnmute(Audio.effectiveSink, Math.round(Math.max(0, Math.min(1, mouse.x / width)) * 100), true); }
                            }
                        }
                        Text { text: "󰕾"; font.family: ThemeBackend.iconFont; font.pixelSize: 15; color: ThemeBackend.text }
                    }
                }
            }
        }

        // Bottom 4 circular quick buttons (Theme, Terminal, Clipboard, Screenshot)
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Repeater {
                model: [
                    { icon: "󰔎", act: () => Config.setSetting("theme.mode", ThemeBackend.isLight ? "dark" : "light") },
                    { icon: "󰆍", act: () => { ccPopup.open = false; Quickshell.execDetached(["kitty"]); } },
                    { icon: "󰅌", act: () => { ccPopup.open = false; ShellRouter.toggle("clipboard"); } },
                    { icon: "󰄀", act: () => { ccPopup.open = false; Quickshell.execDetached(["/home/exieeez/Project/pizza-shell/bin/serpantinum", "screenshot"]); } }
                ]
                delegate: Item {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredHeight: 62
                    Rectangle {
                        anchors.centerIn: parent
                        width: 62; height: 62; radius: 31
                        color: "transparent"
                        WallpaperBlur {
                            z: -1; anchors.fill: parent; standalone: true
                            screenOverride: ccPopup.barWindow ? ccPopup.barWindow.screen : null
                            surfaceEnabled: ccPopup.open; radius: parent.radius
                        }
                        Text { anchors.centerIn: parent; text: modelData.icon; font.family: ThemeBackend.iconFont; font.pixelSize: 21; color: ThemeBackend.text }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: modelData.act() }
                    }
                }
            }
        }
    }
}
