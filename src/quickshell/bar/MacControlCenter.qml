import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris
import qs.config
import qs.services
import qs.theme
import qs.widgets

PopupWindow {
    id: ccPopup
    property var barWindow: null
    property bool open: false
    property int anchorX: 1600
    property int anchorY: 36

    visible: open
    anchor.window: barWindow
    anchor.rect.x: Math.max(8, Math.min((barWindow ? barWindow.width : 1920) - 356, anchorX - 290))
    anchor.rect.y: anchorY
    implicitWidth: 344
    implicitHeight: ccCol.implicitHeight + 16
    color: "transparent"

    readonly property bool isRu: I18n.currentLang === "ru"
    readonly property var player: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null
    readonly property string trackTitle: player && player.trackTitle ? player.trackTitle : (isRu ? "Исполняется" : "Not Playing")
    readonly property string trackArtist: player && player.trackArtist ? player.trackArtist : (isRu ? "Медиаплеер" : "Media Player")
    readonly property string artUrl: player && player.trackArtUrl ? player.trackArtUrl : ""
    property real briVal: (typeof Brightness !== "undefined" && !isNaN(Brightness.value)) ? Brightness.value : 0.75
    property bool btOn: true

    // Reusable Liquid Glass surface component
    component GlassCard: Rectangle {
        property color tintColor: ThemeBackend.isDark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(1, 1, 1, 0.22)
        property color rimColor: Qt.rgba(1, 1, 1, ThemeBackend.isDark ? 0.26 : 0.48)
        color: "transparent"
        WallpaperBlur {
            z: -1
            anchors.fill: parent
            standalone: true
            screenOverride: ccPopup.barWindow ? ccPopup.barWindow.screen : null
            surfaceEnabled: ccPopup.open
            radius: parent.radius
        }
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: parent.tintColor
            border.width: 1
            border.color: parent.rimColor
        }
    }

    // Reusable wide pill control (height 52, radius 26)
    component GlassPill: GlassCard {
        id: pillRoot
        property string icon: ""
        property string title: ""
        property string subtitle: ""
        property bool active: false
        property color activeColor: "#0A84FF"
        signal clicked()
        signal rightClicked()

        Layout.fillWidth: true
        Layout.preferredHeight: 52
        radius: 26
        tintColor: pillMa.containsMouse
            ? Qt.rgba(1, 1, 1, ThemeBackend.isDark ? 0.16 : 0.34)
            : (ThemeBackend.isDark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(1, 1, 1, 0.22))

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 12
            spacing: 10

            Rectangle {
                width: 36
                height: 36
                radius: 18
                color: pillRoot.active ? pillRoot.activeColor : Qt.rgba(1, 1, 1, ThemeBackend.isDark ? 0.18 : 0.40)
                Behavior on color { ColorAnimation { duration: 140 } }

                Text {
                    anchors.centerIn: parent
                    text: pillRoot.icon
                    font.family: ThemeBackend.iconFont
                    font.pixelSize: 16
                    color: pillRoot.active ? "#ffffff" : ThemeBackend.text
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1
                Text {
                    Layout.fillWidth: true
                    text: pillRoot.title
                    font.family: ThemeBackend.font
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    color: ThemeBackend.text
                    elide: Text.ElideRight
                }
                Text {
                    Layout.fillWidth: true
                    visible: pillRoot.subtitle !== ""
                    text: pillRoot.subtitle
                    font.family: ThemeBackend.font
                    font.pixelSize: 10
                    color: ThemeBackend.subtext
                    elide: Text.ElideRight
                }
            }
        }

        MouseArea {
            id: pillMa
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton) pillRoot.rightClicked();
                else pillRoot.clicked();
            }
        }
    }

    // Reusable circular quick action button (62x62)
    component GlassCircleBtn: GlassCard {
        id: cBtn
        property string icon: ""
        property bool active: false
        property color activeColor: "#0A84FF"
        signal clicked()

        width: 62
        height: 62
        radius: 31
        tintColor: cMa.containsMouse
            ? Qt.rgba(1, 1, 1, ThemeBackend.isDark ? 0.18 : 0.36)
            : (active ? activeColor : (ThemeBackend.isDark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(1, 1, 1, 0.22)))

        Text {
            anchors.centerIn: parent
            text: cBtn.icon
            font.family: ThemeBackend.iconFont
            font.pixelSize: 22
            color: cBtn.active ? "#ffffff" : ThemeBackend.text
        }

        MouseArea {
            id: cMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: cBtn.clicked()
        }
    }

    ColumnLayout {
        id: ccCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 8
        spacing: 10

        // Top 2-column grid (4 left pills, Now Playing + 2 right pills)
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            // Left column: 4 stacked pills
            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                spacing: 10

                GlassPill {
                    icon: "󰖩"
                    title: "Wi-Fi"
                    subtitle: Network.wifiSsid && Network.wifiSsid !== "" ? Network.wifiSsid : (isRu ? "Выкл." : "Off")
                    active: Network.wifiSsid && Network.wifiSsid !== ""
                    onClicked: Quickshell.execDetached(["sh", "-c", "nmcli radio wifi | grep -q enabled && nmcli radio wifi off || nmcli radio wifi on"])
                    onRightClicked: { ccPopup.open = false; ShellRouter.open("guide", { section: "network" }); }
                }

                GlassPill {
                    icon: "󰂯"
                    title: "Bluetooth"
                    subtitle: ccPopup.btOn ? (isRu ? "Вкл." : "On") : (isRu ? "Выкл." : "Off")
                    active: ccPopup.btOn
                    onClicked: {
                        ccPopup.btOn = !ccPopup.btOn;
                        Quickshell.execDetached(["bluetoothctl", "power", ccPopup.btOn ? "on" : "off"]);
                    }
                    onRightClicked: { ccPopup.open = false; ShellRouter.open("guide", { section: "network" }); }
                }

                GlassPill {
                    icon: "󰀻"
                    title: isRu ? "Сеть" : "AirDrop"
                    subtitle: isRu ? "Всем" : "Everyone"
                    active: true
                    onClicked: { ccPopup.open = false; ShellRouter.open("guide", { section: "network" }); }
                }

                GlassPill {
                    icon: "󰍷"
                    title: isRu ? "Фокус" : "Focus"
                    subtitle: Notifications.dnd ? (isRu ? "Вкл." : "On") : (isRu ? "Выкл." : "Off")
                    active: Notifications.dnd
                    activeColor: "#5E5CE6"
                    onClicked: Notifications.dnd = !Notifications.dnd
                }
            }

            // Right column: Now Playing (114px) + 2 stacked pills
            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                spacing: 10

                // Now Playing square card (52 + 10 + 52 = 114)
                GlassCard {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 114
                    radius: 24

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 11
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Rectangle {
                                width: 34
                                height: 34
                                radius: 9
                                color: Qt.rgba(1, 1, 1, ThemeBackend.isDark ? 0.14 : 0.30)
                                clip: true
                                Image {
                                    anchors.fill: parent
                                    source: ccPopup.artUrl
                                    fillMode: Image.PreserveAspectCrop
                                    visible: ccPopup.artUrl !== ""
                                }
                                Text {
                                    anchors.centerIn: parent
                                    text: "󰎈"
                                    font.family: ThemeBackend.iconFont
                                    font.pixelSize: 16
                                    color: ThemeBackend.text
                                    visible: ccPopup.artUrl === ""
                                }
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1
                                Text {
                                    Layout.fillWidth: true
                                    text: ccPopup.trackTitle
                                    font.family: ThemeBackend.font
                                    font.pixelSize: 11
                                    font.weight: Font.DemiBold
                                    color: ThemeBackend.text
                                    elide: Text.ElideRight
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: ccPopup.trackArtist
                                    font.family: ThemeBackend.font
                                    font.pixelSize: 10
                                    color: ThemeBackend.subtext
                                    elide: Text.ElideRight
                                }
                            }
                        }

                        Item { Layout.fillHeight: true }

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignHCenter
                            spacing: 18

                            Text {
                                text: "󰒮"
                                font.family: ThemeBackend.iconFont
                                font.pixelSize: 17
                                color: prevMa.containsMouse ? ThemeBackend.text : ThemeBackend.subtext
                                MouseArea {
                                    id: prevMa
                                    anchors.fill: parent
                                    anchors.margins: -5
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: if (ccPopup.player) ccPopup.player.previous()
                                }
                            }
                            Text {
                                text: ccPopup.player && ccPopup.player.isPlaying ? "󰏤" : "󰐊"
                                font.family: ThemeBackend.iconFont
                                font.pixelSize: 22
                                color: ThemeBackend.text
                                MouseArea {
                                    anchors.fill: parent
                                    anchors.margins: -5
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: if (ccPopup.player) ccPopup.player.togglePlaying()
                                }
                            }
                            Text {
                                text: "󰒭"
                                font.family: ThemeBackend.iconFont
                                font.pixelSize: 17
                                color: nextMa.containsMouse ? ThemeBackend.text : ThemeBackend.subtext
                                MouseArea {
                                    id: nextMa
                                    anchors.fill: parent
                                    anchors.margins: -5
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: if (ccPopup.player) ccPopup.player.next()
                                }
                            }
                        }
                    }
                }

                GlassPill {
                    icon: "󰍹"
                    title: isRu ? "Экран" : "Mirroring"
                    subtitle: ThemeBackend.isDark ? (isRu ? "Темная" : "Dark") : (isRu ? "Светлая" : "Light")
                    active: false
                    onClicked: { ccPopup.open = false; ShellRouter.open("guide", { section: "theme" }); }
                }

                GlassPill {
                    icon: "󰕮"
                    title: isRu ? "Виджеты" : "Stage Mgr"
                    subtitle: isRu ? "Показать" : "Active"
                    active: false
                    onClicked: { ccPopup.open = false; ShellRouter.open("guide", { section: "widgets" }); }
                }
            }
        }

        // Display slider capsule
        GlassCard {
            Layout.fillWidth: true
            Layout.preferredHeight: 62
            radius: 24

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                anchors.topMargin: 10
                anchors.bottomMargin: 10
                spacing: 6

                Text {
                    text: isRu ? "Дисплей" : "Display"
                    font.family: ThemeBackend.font
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    color: ThemeBackend.text
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Text { text: "󰃞"; font.family: ThemeBackend.iconFont; font.pixelSize: 14; color: ThemeBackend.subtext }
                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 16
                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            height: 6
                            radius: 3
                            color: Qt.rgba(1, 1, 1, 0.28)
                            Rectangle {
                                width: parent.width * ccPopup.briVal
                                height: parent.height
                                radius: 3
                                color: "#ffffff"
                            }
                        }
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            x: Math.max(0, Math.min(parent.width - width, parent.width * ccPopup.briVal - width / 2))
                            width: 24
                            height: 14
                            radius: 7
                            color: "#ffffff"
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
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

        // Sound slider capsule
        GlassCard {
            Layout.fillWidth: true
            Layout.preferredHeight: 62
            radius: 24

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                anchors.topMargin: 10
                anchors.bottomMargin: 10
                spacing: 6

                Text {
                    text: isRu ? "Звук" : "Sound"
                    font.family: ThemeBackend.font
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    color: ThemeBackend.text
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Text {
                        text: Audio.sinkMuted ? "󰝟" : "󰕿"
                        font.family: ThemeBackend.iconFont
                        font.pixelSize: 15
                        color: ThemeBackend.subtext
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -4
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Audio.toggleMute()
                        }
                    }
                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 16
                        property real volFrac: Math.min(1.0, Math.max(0.0, Audio.sinkVolumePercent / 100.0))
                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            height: 6
                            radius: 3
                            color: Qt.rgba(1, 1, 1, 0.28)
                            Rectangle {
                                width: parent.width * parent.parent.volFrac
                                height: parent.height
                                radius: 3
                                color: "#ffffff"
                            }
                        }
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            x: Math.max(0, Math.min(parent.width - width, parent.width * parent.volFrac - width / 2))
                            width: 24
                            height: 14
                            radius: 7
                            color: "#ffffff"
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onPressed: mouse => Audio.setVolumeAndUnmute(Math.round(Math.max(0, Math.min(1, mouse.x / width)) * 100))
                            onPositionChanged: mouse => {
                                if (pressed) Audio.setVolumeAndUnmute(Math.round(Math.max(0, Math.min(1, mouse.x / width)) * 100));
                            }
                        }
                    }
                    Text { text: "󰕾"; font.family: ThemeBackend.iconFont; font.pixelSize: 15; color: ThemeBackend.text }
                }
            }
        }

        // Bottom 2x4 circular quick actions
        GridLayout {
            Layout.alignment: Qt.AlignHCenter
            columns: 4
            rowSpacing: 12
            columnSpacing: 16

            GlassCircleBtn {
                icon: "󰔎"
                active: ThemeBackend.isDark
                activeColor: "#5E5CE6"
                onClicked: Config.set("color_mode", ThemeBackend.isDark ? "light" : "dark")
            }
            GlassCircleBtn {
                icon: "󰸉"
                onClicked: { ccPopup.open = false; ShellRouter.open("guide", { section: "wallpaper" }); }
            }
            GlassCircleBtn {
                icon: "󰹑"
                onClicked: { ccPopup.open = false; Quickshell.execDetached(["/home/exieeez/Project/pizza-shell/bin/serpantinum", "ipc", "call", "screenshot", "toggle"]); }
            }
            GlassCircleBtn {
                icon: "󰅍"
                onClicked: { ccPopup.open = false; Quickshell.execDetached(["/home/exieeez/Project/pizza-shell/bin/serpantinum", "ipc", "call", "clipboard", "toggle"]); }
            }

            GlassCircleBtn {
                icon: "󰆍"
                onClicked: { ccPopup.open = false; Quickshell.execDetached(["sh", "-c", "command -v ghostty >/dev/null && ghostty || command -v kitty >/dev/null && kitty || alacritty"]); }
            }
            GlassCircleBtn {
                icon: "󰎈"
                onClicked: {
                    if (ccPopup.player) ccPopup.player.togglePlaying();
                    else { ccPopup.open = false; ShellRouter.open("guide", { section: "audio" }); }
                }
            }
            GlassCircleBtn {
                icon: "󰒓"
                onClicked: { ccPopup.open = false; ShellRouter.open("guide", {}); }
            }
            GlassCircleBtn {
                icon: "󰌾"
                onClicked: { ccPopup.open = false; Quickshell.execDetached(["/home/exieeez/Project/pizza-shell/bin/serpantinum", "ipc", "call", "lock", "lock"]); }
            }
        }

        // Edit Controls pill
        GlassCard {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 2
            implicitWidth: editLbl.implicitWidth + 28
            implicitHeight: 28
            radius: 14
            tintColor: editMa.containsMouse
                ? Qt.rgba(1, 1, 1, ThemeBackend.isDark ? 0.18 : 0.36)
                : (ThemeBackend.isDark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(1, 1, 1, 0.22))

            Text {
                id: editLbl
                anchors.centerIn: parent
                text: isRu ? "Настроить" : "Edit Controls"
                font.family: ThemeBackend.font
                font.pixelSize: 11
                font.weight: Font.Medium
                color: ThemeBackend.text
            }

            MouseArea {
                id: editMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: { ccPopup.open = false; ShellRouter.open("guide", {}); }
            }
        }
    }
}
