import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import "../reusables"
import "../"

PopupWindow {
    id: ccPopup
    property var barWindow: null
    property bool open: false
    property int anchorX: 1600
    property int anchorY: 36
    signal closeRequested()

    visible: open
    anchor.window: barWindow
    anchor.rect.x: Math.max(12, (barWindow ? barWindow.width : 1920) - implicitWidth - 14)
    anchor.rect.y: anchorY
    implicitWidth: 340
    implicitHeight: ccCol.implicitHeight + 16
    color: "transparent"

    readonly property bool isDark: !ThemeBackend.isLight
    readonly property bool isRu: I18n.currentLang === "ru"
    readonly property var player: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null
    readonly property string trackTitle: player && player.trackTitle ? player.trackTitle : (isRu ? "Исполняется" : "Now Playing")
    readonly property string trackArtist: player && player.trackArtist ? player.trackArtist : ""
    readonly property string artUrl: player && player.trackArtUrl ? player.trackArtUrl : ""
    property real briVal: (typeof Brightness !== "undefined" && !isNaN(Brightness.value))
        ? Math.max(0.05, Math.min(1.0, Brightness.value > 1.0 ? Brightness.value / 100.0 : Brightness.value))
        : 0.75
    property bool wifiOn: true
    property string wifiSsid: "Wi-Fi"
    property bool btOn: true
    property bool dndOn: (typeof NotificationManager !== "undefined" && NotificationManager.dnd !== undefined) ? NotificationManager.dnd : false

    Process {
        id: wifiPoll
        command: ["sh", "-c", "nmcli -t -f ACTIVE,SSID dev wifi | grep '^yes:' | head -n1 | cut -d: -f2-"]
        running: ccPopup.open
        stdout: StdioCollector {
            onStreamFinished: {
                let s = text.trim();
                if (s !== "") {
                    ccPopup.wifiOn = true;
                    ccPopup.wifiSsid = s;
                } else {
                    ccPopup.wifiSsid = ccPopup.isRu ? "Откл." : "Off";
                }
            }
        }
    }

    // Exact same Liquid Glass as desktop widgets + soft adaptive scrim for text legibility (no harsh borders)
    component GlassCard: Rectangle {
        property color tintColor: ccPopup.isDark ? Qt.rgba(0.06, 0.07, 0.09, 0.32) : Qt.rgba(0.96, 0.97, 0.99, 0.36)
        color: "transparent"
        WallpaperBlur {
            id: cardBlur
            z: -1
            anchors.fill: parent
            standalone: true
            alwaysOn: true
            screenOverride: ccPopup.barWindow ? ccPopup.barWindow.screen : null
            surfaceEnabled: ccPopup.open
            radius: parent.radius
        }
        Connections {
            target: ccPopup
            function onOpenChanged() { if (ccPopup.open) cardBlur.refreshGeometry(); }
            function onAnchorXChanged() { cardBlur.refreshGeometry(); }
        }
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: parent.tintColor
        }
    }

    // Wide pill control (height 56, radius 28)
    component GlassPill: GlassCard {
        id: pillRoot
        property string icon: ""
        property string title: ""
        property string subtitle: ""
        property bool active: false
        property color activeColor: "#ffffff"
        property color activeIconColor: "#0A84FF"
        signal clicked()
        signal rightClicked()

        Layout.fillWidth: true
        Layout.preferredHeight: 56
        radius: 28
        tintColor: pillMa.containsMouse
            ? (ccPopup.isDark ? Qt.rgba(0.14, 0.15, 0.18, 0.48) : Qt.rgba(1, 1, 1, 0.52))
            : (ccPopup.isDark ? Qt.rgba(0.06, 0.07, 0.09, 0.32) : Qt.rgba(0.96, 0.97, 0.99, 0.36))

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 12
            spacing: 10

            Rectangle {
                width: 40
                height: 40
                radius: 20
                color: pillRoot.active ? pillRoot.activeColor : Qt.rgba(1, 1, 1, ccPopup.isDark ? 0.14 : 0.28)
                Behavior on color { ColorAnimation { duration: 140 } }

                Text {
                    anchors.centerIn: parent
                    text: pillRoot.icon
                    font.family: ThemeBackend.iconFont
                    font.pixelSize: 17
                    color: pillRoot.active ? pillRoot.activeIconColor : ThemeBackend.text
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1
                Text {
                    Layout.fillWidth: true
                    text: pillRoot.title
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    color: ThemeBackend.text
                    elide: Text.ElideRight
                }
                Text {
                    Layout.fillWidth: true
                    visible: pillRoot.subtitle !== ""
                    text: pillRoot.subtitle
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: 11
                    color: ThemeBackend.subtext0
                    elide: Text.ElideRight
                }
            }
        }

        MouseArea {
            id: pillMa
            z: 10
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

    // True circular quick action button (56x56)
    component GlassCircleBtn: GlassCard {
        id: cBtn
        property string icon: ""
        property bool active: false
        property color activeColor: "#ffffff"
        property color activeIconColor: "#0A84FF"
        property int btnSize: 56
        property int iconSize: 20
        signal clicked()
        signal rightClicked()

        width: btnSize
        height: btnSize
        radius: btnSize / 2
        tintColor: cMa.containsMouse
            ? (ccPopup.isDark ? Qt.rgba(0.14, 0.15, 0.18, 0.48) : Qt.rgba(1, 1, 1, 0.52))
            : (active ? activeColor : (ccPopup.isDark ? Qt.rgba(0.06, 0.07, 0.09, 0.32) : Qt.rgba(0.96, 0.97, 0.99, 0.36)))

        Text {
            anchors.centerIn: parent
            text: cBtn.icon
            font.family: ThemeBackend.iconFont
            font.pixelSize: cBtn.iconSize
            color: cBtn.active ? cBtn.activeIconColor : ThemeBackend.text
        }

        MouseArea {
            id: cMa
            z: 10
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton) cBtn.rightClicked();
                else cBtn.clicked();
            }
        }
    }

    ColumnLayout {
        id: ccCol
        readonly property Item glassCoordSpace: ccCol
        readonly property point glassCoordOffset: Qt.point(ccPopup.anchor.rect.x, ccPopup.anchor.rect.y)
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 8
        spacing: 10

        // Top 2-column grid matching 0-ss/MacShell Control Center
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            // Left column: Wi-Fi, Screenshot/Record, Focus, (Terminal + Theme circles)
            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                spacing: 10

                GlassPill {
                    icon: "󰖩"
                    title: "Wi-Fi"
                    subtitle: ccPopup.wifiOn ? ccPopup.wifiSsid : (ccPopup.isRu ? "Выкл." : "Off")
                    active: ccPopup.wifiOn
                    onClicked: {
                        ccPopup.wifiOn = !ccPopup.wifiOn;
                        Quickshell.execDetached(["nmcli", "radio", "wifi", ccPopup.wifiOn ? "on" : "off"]);
                    }
                    onRightClicked: { ccPopup.closeRequested(); ShellRouter.toggle("settings"); }
                }

                GlassPill {
                    icon: "󰹑"
                    title: ccPopup.isRu ? "Снимок" : "Record"
                    subtitle: ccPopup.isRu ? "Экран" : "Screen"
                    active: false
                    onClicked: {
                        ccPopup.closeRequested();
                        Quickshell.execDetached(["/home/exieeez/Project/pizza-shell/bin/serpantinum", "ipc", "call", "screenshot", "toggle"]);
                    }
                }

                GlassPill {
                    icon: "󰍷"
                    title: ccPopup.isRu ? "Фокус" : "Focus"
                    subtitle: ccPopup.dndOn ? (ccPopup.isRu ? "Вкл." : "On") : (ccPopup.isRu ? "Выкл." : "Off")
                    active: ccPopup.dndOn
                    activeColor: "#ffffff"
                    activeIconColor: "#5E5CE6"
                    onClicked: {
                        ccPopup.dndOn = !ccPopup.dndOn;
                        if (typeof NotificationManager !== "undefined" && NotificationManager.dnd !== undefined) {
                            NotificationManager.dnd = ccPopup.dndOn;
                        }
                    }
                }

                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 16

                    GlassCircleBtn {
                        Layout.preferredWidth: 56
                        Layout.preferredHeight: 56
                        btnSize: 56
                        icon: "󰆍"
                        onClicked: {
                            ccPopup.closeRequested();
                            Quickshell.execDetached(["sh", "-c", "command -v ghostty >/dev/null && ghostty || command -v kitty >/dev/null && kitty || alacritty"]);
                        }
                    }

                    GlassCircleBtn {
                        Layout.preferredWidth: 56
                        Layout.preferredHeight: 56
                        btnSize: 56
                        icon: "󰔎"
                        active: false
                        onClicked: Config.set("color_mode", ccPopup.isDark ? "light" : "dark")
                    }
                }
            }

            // Right column: Now Playing (122px = 56 + 10 + 56), Wallpapers pill, Bluetooth pill
            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                spacing: 10

                GlassCard {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 122
                    radius: 26

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Rectangle {
                                width: 42
                                height: 42
                                radius: 10
                                color: Qt.rgba(1, 1, 1, ccPopup.isDark ? 0.16 : 0.28)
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
                                    font.pixelSize: 20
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
                                    font.family: ThemeBackend.fontFamily
                                    font.pixelSize: 12
                                    font.weight: Font.DemiBold
                                    color: ThemeBackend.text
                                    elide: Text.ElideRight
                                }
                                Text {
                                    Layout.fillWidth: true
                                    visible: ccPopup.trackArtist !== ""
                                    text: ccPopup.trackArtist
                                    font.family: ThemeBackend.fontFamily
                                    font.pixelSize: 10
                                    color: ThemeBackend.subtext0
                                    elide: Text.ElideRight
                                }
                            }
                        }

                        Item { Layout.fillHeight: true }

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignHCenter
                            spacing: 20

                            Text {
                                text: "󰒮"
                                font.family: ThemeBackend.iconFont
                                font.pixelSize: 18
                                color: prevMa.containsMouse ? ThemeBackend.text : ThemeBackend.subtext0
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
                                font.pixelSize: 24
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
                                font.pixelSize: 18
                                color: nextMa.containsMouse ? ThemeBackend.text : ThemeBackend.subtext0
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
                    icon: "󰸉"
                    title: ccPopup.isRu ? "Обои" : "Wallpapers"
                    subtitle: ccPopup.isRu ? "Выбрать" : "Auto"
                    active: false
                    onClicked: { ccPopup.closeRequested(); ShellRouter.toggle("wallpaper"); }
                }

                GlassPill {
                    icon: "󰂯"
                    title: "Bluetooth"
                    subtitle: ccPopup.btOn ? (ccPopup.isRu ? "Вкл." : "On") : (ccPopup.isRu ? "Выкл." : "Off")
                    active: ccPopup.btOn
                    onClicked: {
                        ccPopup.btOn = !ccPopup.btOn;
                        Quickshell.execDetached(["bluetoothctl", "power", ccPopup.btOn ? "on" : "off"]);
                    }
                    onRightClicked: { ccPopup.closeRequested(); ShellRouter.toggle("settings"); }
                }
            }
        }

        // Sound slider capsule
        GlassCard {
            Layout.fillWidth: true
            Layout.preferredHeight: 62
            radius: 26

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 12
                anchors.topMargin: 10
                anchors.bottomMargin: 10
                spacing: 6

                Text {
                    text: ccPopup.isRu ? "Звук" : "Sound"
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    color: ThemeBackend.text
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Text {
                        text: (typeof Audio !== "undefined" && Audio.sinkMuted) ? "󰝟" : "󰕿"
                        font.family: ThemeBackend.iconFont
                        font.pixelSize: 14
                        color: ThemeBackend.subtext0
                    }
                    Item {
                        id: volSlider
                        Layout.fillWidth: true
                        Layout.preferredHeight: 16
                        readonly property real volFrac: (typeof Audio !== "undefined") ? Math.min(1.0, Math.max(0.0, Audio.sinkVolumePercent / 100.0)) : 0.5
                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            height: 6
                            radius: 3
                            clip: true
                            color: Qt.rgba(1, 1, 1, 0.26)
                            Rectangle {
                                width: parent.width * volSlider.volFrac
                                height: parent.height
                                radius: 3
                                color: "#ffffff"
                            }
                        }
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            x: Math.max(0, Math.min(volSlider.width - width, volSlider.width * volSlider.volFrac - width / 2))
                            width: 22
                            height: 14
                            radius: 7
                            color: "#ffffff"
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onPressed: mouse => {
                                if (typeof Audio !== "undefined" && Audio.effectiveSink) {
                                    Audio.setVolumeAndUnmute(Audio.effectiveSink, Math.round(Math.max(0, Math.min(1, mouse.x / width)) * 100), false);
                                }
                            }
                            onPositionChanged: mouse => {
                                if (pressed && typeof Audio !== "undefined" && Audio.effectiveSink) {
                                    Audio.setVolumeAndUnmute(Audio.effectiveSink, Math.round(Math.max(0, Math.min(1, mouse.x / width)) * 100), true);
                                }
                            }
                        }
                    }
                    Text { text: "󰕾"; font.family: ThemeBackend.iconFont; font.pixelSize: 14; color: ThemeBackend.text }
                    Rectangle {
                        width: 24
                        height: 24
                        radius: 12
                        color: Qt.rgba(1, 1, 1, ccPopup.isDark ? 0.14 : 0.24)
                        Text {
                            anchors.centerIn: parent
                            text: (typeof Audio !== "undefined" && Audio.sinkMuted) ? "󰝟" : "󰕾"
                            font.family: ThemeBackend.iconFont
                            font.pixelSize: 12
                            color: ThemeBackend.text
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (typeof Audio !== "undefined" && Audio.effectiveSink) Audio.toggleMute(Audio.effectiveSink)
                        }
                    }
                }
            }
        }

        // Display slider capsule
        GlassCard {
            Layout.fillWidth: true
            Layout.preferredHeight: 62
            radius: 26

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                anchors.topMargin: 10
                anchors.bottomMargin: 10
                spacing: 6

                Text {
                    text: ccPopup.isRu ? "Дисплей" : "Display"
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    color: ThemeBackend.text
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Text { text: "󰃞"; font.family: ThemeBackend.iconFont; font.pixelSize: 14; color: ThemeBackend.subtext0 }
                    Item {
                        id: briSlider
                        Layout.fillWidth: true
                        Layout.preferredHeight: 16
                        readonly property real briFrac: Math.max(0.0, Math.min(1.0, ccPopup.briVal))
                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            height: 6
                            radius: 3
                            clip: true
                            color: Qt.rgba(1, 1, 1, 0.26)
                            Rectangle {
                                width: parent.width * briSlider.briFrac
                                height: parent.height
                                radius: 3
                                color: "#ffffff"
                            }
                        }
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            x: Math.max(0, Math.min(briSlider.width - width, briSlider.width * briSlider.briFrac - width / 2))
                            width: 22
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

        // Edit Controls pill
        GlassCard {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 2
            implicitWidth: editLbl.implicitWidth + 28
            implicitHeight: 30
            radius: 15
            tintColor: editMa.containsMouse
                ? (ccPopup.isDark ? Qt.rgba(0.14, 0.15, 0.18, 0.48) : Qt.rgba(1, 1, 1, 0.52))
                : (ccPopup.isDark ? Qt.rgba(0.06, 0.07, 0.09, 0.32) : Qt.rgba(0.96, 0.97, 0.99, 0.36))

            Text {
                id: editLbl
                anchors.centerIn: parent
                text: ccPopup.isRu ? "Настроить" : "Edit Controls"
                font.family: ThemeBackend.fontFamily
                font.pixelSize: 11
                font.weight: Font.Medium
                color: ThemeBackend.text
            }

            MouseArea {
                id: editMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: { ccPopup.closeRequested(); ShellRouter.toggle("settings"); }
            }
        }
    }
}
