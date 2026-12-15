import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import "../reusables"
import "../singletons/widgetcontrols"
import "../"

PopupWindow {
    id: ccPopup
    property var barWindow: null
    property bool open: false
    property int anchorX: 1600
    property int anchorY: 36
    property string ccPage: "" // "", "wifi", "bluetooth"
    signal closeRequested()

    visible: open
    anchor.window: barWindow
    anchor.rect.x: Math.max(12, (barWindow ? barWindow.width : 1920) - implicitWidth - 14)
    anchor.rect.y: anchorY
    implicitWidth: 344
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
    property var wifiList: []
    property bool btOn: true
    property var btDevices: []
    property string btConnectedName: ""
    property bool dndOn: (typeof NotificationManager !== "undefined" && NotificationManager.dnd !== undefined) ? NotificationManager.dnd : false

    onOpenChanged: {
        if (open) {
            wifiPoll.running = true;
            btPoll.running = true;
            if (ccPage === "wifi") wifiListPoll.running = true;
            if (ccPage === "bluetooth") btListPoll.running = true;
        }
    }

    onCcPageChanged: {
        if (open && ccPage === "wifi") wifiListPoll.running = true;
        if (open && ccPage === "bluetooth") btListPoll.running = true;
    }

    Process {
        id: wifiPoll
        command: ["sh", "-c", "state=$(nmcli radio wifi 2>/dev/null); ssid=$(nmcli -t -f ACTIVE,SSID dev wifi 2>/dev/null | grep '^yes:' | head -n1 | cut -d: -f2-); echo \"$state|$ssid\""]
        running: ccPopup.open
        stdout: StdioCollector {
            onStreamFinished: {
                let parts = text.trim().split("|");
                let state = (parts[0] || "").trim();
                let ssid = (parts[1] || "").trim();
                ccPopup.wifiOn = (state === "enabled");
                ccPopup.wifiSsid = ssid !== "" ? ssid : (ccPopup.wifiOn ? (ccPopup.isRu ? "Не подключено" : "Not Connected") : (ccPopup.isRu ? "Выкл." : "Off"));
            }
        }
    }

    Process {
        id: wifiListPoll
        command: ["sh", "-c", "nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY dev wifi list 2>/dev/null | head -n 14"]
        stdout: StdioCollector {
            onStreamFinished: {
                let lines = text.trim().split("\n");
                let out = [];
                let seen = {};
                for (let i = 0; i < lines.length; i++) {
                    let line = lines[i];
                    if (!line) continue;
                    let p = line.split(":");
                    let active = (p[0] === "*");
                    let ssid = (p[1] || "").trim();
                    if (!ssid || seen[ssid]) continue;
                    seen[ssid] = true;
                    let sig = parseInt(p[2] || "0") || 0;
                    let sec = (p[3] || "").trim();
                    out.push({ active: active, ssid: ssid, signal: sig, secured: sec !== "" && sec !== "--" });
                }
                out.sort((a, b) => (b.active ? 1 : 0) - (a.active ? 1 : 0) || b.signal - a.signal);
                ccPopup.wifiList = out;
            }
        }
    }

    Process {
        id: btPoll
        command: ["sh", "-c", "pw=$(bluetoothctl show 2>/dev/null | awk '/Powered:/{print $2; exit}'); conn=$(bluetoothctl devices Connected 2>/dev/null | head -n1 | cut -d' ' -f3-); echo \"$pw|$conn\""]
        running: ccPopup.open
        stdout: StdioCollector {
            onStreamFinished: {
                let parts = text.trim().split("|");
                let pw = (parts[0] || "").trim();
                let conn = (parts[1] || "").trim();
                ccPopup.btOn = (pw === "yes");
                ccPopup.btConnectedName = conn;
            }
        }
    }

    Process {
        id: btListPoll
        command: ["sh", "-c", "conn=$(bluetoothctl devices Connected 2>/dev/null | awk '{print $2}'); bluetoothctl devices 2>/dev/null | while read -r _ mac name; do c=0; echo \"$conn\" | grep -qx \"$mac\" && c=1; echo \"$c|$mac|$name\"; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                let lines = text.trim().split("\n");
                let out = [];
                for (let i = 0; i < lines.length; i++) {
                    if (!lines[i]) continue;
                    let p = lines[i].split("|");
                    if (p.length >= 3) {
                        out.push({ connected: p[0] === "1", mac: p[1], name: p.slice(2).join("|") });
                    }
                }
                out.sort((a, b) => (b.connected ? 1 : 0) - (a.connected ? 1 : 0));
                ccPopup.btDevices = out;
            }
        }
    }

    // Exact same Liquid Glass as desktop widgets + soft adaptive scrim for text legibility
    component GlassCard: Rectangle {
        property color tintColor: ccPopup.isDark ? Qt.rgba(0.06, 0.07, 0.09, 0.34) : Qt.rgba(0.96, 0.97, 0.99, 0.38)
        color: "transparent"
        Behavior on tintColor { ColorAnimation { duration: 140 } }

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
            function onCcPageChanged() { cardBlur.refreshGeometry(); }
        }
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: parent.tintColor
        }
    }

    // Wide pill control (height 58, radius 29)
    component GlassPill: GlassCard {
        id: pillRoot
        property string icon: ""
        property string title: ""
        property string subtitle: ""
        property bool active: false
        property bool hasArrow: false
        property color activeColor: "#ffffff"
        property color activeIconColor: ThemeBackend.mauve
        signal iconClicked()
        signal clicked()
        signal rightClicked()

        Layout.fillWidth: true
        Layout.preferredHeight: 58
        radius: 29
        scale: pillMa.pressed ? 0.96 : (pillMa.containsMouse ? 1.02 : 1.0)
        Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
        tintColor: pillMa.containsMouse
            ? (ccPopup.isDark ? Qt.rgba(0.14, 0.15, 0.18, 0.48) : Qt.rgba(1, 1, 1, 0.52))
            : (ccPopup.isDark ? Qt.rgba(0.06, 0.07, 0.09, 0.34) : Qt.rgba(0.96, 0.97, 0.99, 0.38))

        MouseArea {
            id: pillMa
            z: 5
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton) pillRoot.rightClicked();
                else pillRoot.clicked();
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 9
            anchors.rightMargin: 12
            spacing: 10

            Rectangle {
                width: 40
                height: 40
                radius: 20
                z: 10
                color: pillRoot.active ? pillRoot.activeColor : Qt.rgba(1, 1, 1, ccPopup.isDark ? 0.14 : 0.28)
                Behavior on color { ColorAnimation { duration: 140 } }

                Text {
                    anchors.centerIn: parent
                    text: pillRoot.icon
                    font.family: ThemeBackend.iconFont
                    font.pixelSize: 17
                    color: pillRoot.active ? pillRoot.activeIconColor : ThemeBackend.text
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: pillRoot.iconClicked()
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

            Text {
                visible: pillRoot.hasArrow
                text: "›"
                font.family: ThemeBackend.fontFamily
                font.pixelSize: 16
                color: ThemeBackend.subtext0
            }
        }
    }

    // True circular quick action button
    component GlassCircleBtn: GlassCard {
        id: cBtn
        property string icon: ""
        property bool active: false
        property color activeColor: "#ffffff"
        property color activeIconColor: ThemeBackend.mauve
        property int btnSize: 64
        property int iconSize: 21
        signal clicked()
        signal rightClicked()

        width: btnSize
        height: btnSize
        radius: btnSize / 2
        scale: cMa.pressed ? 0.92 : (cMa.containsMouse ? 1.04 : 1.0)
        Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
        tintColor: cMa.containsMouse
            ? (ccPopup.isDark ? Qt.rgba(0.14, 0.15, 0.18, 0.48) : Qt.rgba(1, 1, 1, 0.52))
            : (active ? activeColor : (ccPopup.isDark ? Qt.rgba(0.06, 0.07, 0.09, 0.34) : Qt.rgba(0.96, 0.97, 0.99, 0.38)))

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

    // macOS pill toggle switch
    component MacSwitch: Rectangle {
        id: msw
        property bool checked: false
        signal toggled(bool value)
        width: 42
        height: 24
        radius: 12
        color: checked ? ThemeBackend.mauve : (ccPopup.isDark ? Qt.rgba(1, 1, 1, 0.22) : Qt.rgba(0, 0, 0, 0.16))
        Behavior on color { ColorAnimation { duration: 150 } }

        Rectangle {
            width: 20
            height: 20
            radius: 10
            anchors.verticalCenter: parent.verticalCenter
            x: msw.checked ? parent.width - width - 2 : 2
            color: "#ffffff"
            Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: msw.toggled(!msw.checked)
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
        spacing: 12

        opacity: ccPopup.open ? 1.0 : 0.0
        scale: ccPopup.open ? 1.0 : 0.95
        transformOrigin: Item.TopRight
        Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

        // ── Main Control Center View ──
        ColumnLayout {
            Layout.fillWidth: true
            visible: ccPopup.ccPage === ""
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                // Left column: exact 158px
                ColumnLayout {
                    Layout.preferredWidth: 158
                    Layout.maximumWidth: 158
                    spacing: 12

                    GlassPill {
                        icon: "󰖩"
                        title: "Wi-Fi"
                        subtitle: ccPopup.wifiOn ? ccPopup.wifiSsid : (ccPopup.isRu ? "Выкл." : "Off")
                        active: ccPopup.wifiOn
                        hasArrow: true
                        onIconClicked: {
                            ccPopup.wifiOn = !ccPopup.wifiOn;
                            Quickshell.execDetached(["nmcli", "radio", "wifi", ccPopup.wifiOn ? "on" : "off"]);
                        }
                        onClicked: ccPopup.ccPage = "wifi"
                        onRightClicked: { ccPopup.closeRequested(); ShellRouter.toggle("settings"); }
                    }

                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 16

                        GlassCircleBtn {
                            Layout.preferredWidth: 64
                            Layout.preferredHeight: 64
                            btnSize: 64
                            icon: "󰂯"
                            active: ccPopup.btOn
                            activeColor: Qt.rgba(1, 1, 1, ccPopup.isDark ? 0.90 : 0.92)
                            activeIconColor: ThemeBackend.mauve
                            onClicked: ccPopup.ccPage = "bluetooth"
                            onRightClicked: {
                                ccPopup.btOn = !ccPopup.btOn;
                                Quickshell.execDetached(["bluetoothctl", "power", ccPopup.btOn ? "on" : "off"]);
                            }
                        }

                        GlassCircleBtn {
                            Layout.preferredWidth: 64
                            Layout.preferredHeight: 64
                            btnSize: 64
                            icon: "󰀻"
                            active: true
                            activeColor: Qt.rgba(1, 1, 1, ccPopup.isDark ? 0.90 : 0.92)
                            activeIconColor: ThemeBackend.mauve
                            onClicked: { ccPopup.closeRequested(); ShellRouter.toggle("launcher"); }
                        }
                    }

                    GlassPill {
                        icon: "󰍷"
                        title: ccPopup.isRu ? "Фокус" : "Focus"
                        subtitle: ccPopup.dndOn ? (ccPopup.isRu ? "Вкл." : "On") : (ccPopup.isRu ? "Выкл." : "Off")
                        active: ccPopup.dndOn
                        activeColor: "#ffffff"
                        activeIconColor: "#5E5CE6"
                        onIconClicked: {
                            ccPopup.dndOn = !ccPopup.dndOn;
                            if (typeof NotificationManager !== "undefined" && NotificationManager.dnd !== undefined) NotificationManager.dnd = ccPopup.dndOn;
                        }
                        onClicked: {
                            ccPopup.dndOn = !ccPopup.dndOn;
                            if (typeof NotificationManager !== "undefined" && NotificationManager.dnd !== undefined) NotificationManager.dnd = ccPopup.dndOn;
                        }
                    }
                }

                // Right column: exact 158px
                ColumnLayout {
                    Layout.preferredWidth: 158
                    Layout.maximumWidth: 158
                    spacing: 12

                    // Player (58 + 12 + 64 = 134px tall)
                    GlassCard {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 134
                        radius: 26

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 4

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
                                text: ccPopup.trackArtist !== "" ? ccPopup.trackArtist : (ccPopup.isRu ? "Медиаплеер" : "Media Player")
                                font.family: ThemeBackend.fontFamily
                                font.pixelSize: 11
                                color: ThemeBackend.subtext0
                                elide: Text.ElideRight
                            }

                            Item { Layout.fillHeight: true }

                            RowLayout {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignHCenter
                                spacing: 20

                                Text {
                                    text: "󰒮"
                                    font.family: ThemeBackend.iconFont
                                    font.pixelSize: 19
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
                                    font.pixelSize: 23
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
                                    font.pixelSize: 19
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

                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 16

                        GlassCircleBtn {
                            Layout.preferredWidth: 58
                            Layout.preferredHeight: 58
                            btnSize: 58
                            icon: "󰕮"
                            onClicked: { ccPopup.closeRequested(); ShellRouter.toggle("settings", "widgets"); }
                        }

                        GlassCircleBtn {
                            Layout.preferredWidth: 58
                            Layout.preferredHeight: 58
                            btnSize: 58
                            icon: "󰍹"
                            onClicked: { ccPopup.closeRequested(); ShellRouter.toggle("settings", "themes"); }
                        }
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

            // Bottom 1x4 circular quick actions (64*4 + 24*3 = 328px exact)
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 24

                GlassCircleBtn {
                    Layout.preferredWidth: 64
                    Layout.preferredHeight: 64
                    btnSize: 64
                    icon: "󰔎"
                    active: ccPopup.isDark
                    activeColor: ThemeBackend.mauve
                    activeIconColor: ThemeBackend.crust
                    onClicked: Config.set("color_mode", ccPopup.isDark ? "light" : "dark")
                }

                GlassCircleBtn {
                    Layout.preferredWidth: 64
                    Layout.preferredHeight: 64
                    btnSize: 64
                    icon: "󰸉"
                    onClicked: { ccPopup.closeRequested(); ShellRouter.toggle("wallpaper"); }
                }

                GlassCircleBtn {
                    Layout.preferredWidth: 64
                    Layout.preferredHeight: 64
                    btnSize: 64
                    icon: "󰅌"
                    onClicked: { ccPopup.closeRequested(); ShellRouter.toggle("clipboard"); }
                }

                GlassCircleBtn {
                    Layout.preferredWidth: 64
                    Layout.preferredHeight: 64
                    btnSize: 64
                    icon: "󰹑"
                    onClicked: {
                        ccPopup.closeRequested();
                        Quickshell.execDetached(["/home/exieeez/Project/pizza-shell/bin/serpantinum", "ipc", "call", "screenshot", "toggle"]);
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
                scale: editMa.pressed ? 0.94 : (editMa.containsMouse ? 1.04 : 1.0)
                Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
                tintColor: editMa.containsMouse
                    ? (ccPopup.isDark ? Qt.rgba(0.14, 0.15, 0.18, 0.48) : Qt.rgba(1, 1, 1, 0.52))
                    : (ccPopup.isDark ? Qt.rgba(0.06, 0.07, 0.09, 0.34) : Qt.rgba(0.96, 0.97, 0.99, 0.38))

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
                    z: 10
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { ccPopup.closeRequested(); ShellRouter.toggle("settings"); }
                }
            }
        }

        // ── Apple-style Wi-Fi Subpage ──
        GlassCard {
            Layout.fillWidth: true
            visible: ccPopup.ccPage === "wifi"
            implicitHeight: wifiPageCol.implicitHeight + 24
            radius: 24

            ColumnLayout {
                id: wifiPageCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 12
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: "‹"
                        font.family: ThemeBackend.fontFamily
                        font.pixelSize: 20
                        color: ThemeBackend.text
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -6
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ccPopup.ccPage = ""
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: "Wi-Fi"
                        font.family: ThemeBackend.fontFamily
                        font.weight: Font.Bold
                        font.pixelSize: 14
                        color: ThemeBackend.text
                    }

                    MacSwitch {
                        checked: ccPopup.wifiOn
                        onToggled: val => {
                            ccPopup.wifiOn = val;
                            Quickshell.execDetached(["nmcli", "radio", "wifi", val ? "on" : "off"]);
                            if (val) wifiListPoll.running = true;
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: Qt.rgba(1, 1, 1, ccPopup.isDark ? 0.12 : 0.24)
                }

                Text {
                    visible: !ccPopup.wifiOn || ccPopup.wifiList.length === 0
                    Layout.fillWidth: true
                    Layout.topMargin: 12
                    Layout.bottomMargin: 12
                    horizontalAlignment: Text.AlignHCenter
                    text: !ccPopup.wifiOn ? (ccPopup.isRu ? "Wi-Fi выключен" : "Wi-Fi Off") : (ccPopup.isRu ? "Поиск сетей..." : "Scanning...")
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: 12
                    color: ThemeBackend.subtext0
                }

                Repeater {
                    model: ccPopup.wifiOn ? ccPopup.wifiList : []
                    delegate: Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        height: 36
                        radius: 10
                        color: wfMa.containsMouse ? Qt.rgba(1, 1, 1, ccPopup.isDark ? 0.14 : 0.28) : "transparent"

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            spacing: 10

                            Rectangle {
                                width: 26
                                height: 26
                                radius: 13
                                color: Qt.rgba(1, 1, 1, modelData.active ? 0.24 : 0.10)
                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.signal >= 70 ? "󰖩" : (modelData.signal >= 45 ? "󰤥" : "󰤢")
                                    font.family: ThemeBackend.iconFont
                                    font.pixelSize: 14
                                    color: ThemeBackend.text
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                text: modelData.ssid
                                font.family: ThemeBackend.fontFamily
                                font.pixelSize: 12
                                font.weight: modelData.active ? Font.DemiBold : Font.Normal
                                color: ThemeBackend.text
                                elide: Text.ElideRight
                            }

                            Text {
                                visible: modelData.secured
                                text: "󰌾"
                                font.family: ThemeBackend.iconFont
                                font.pixelSize: 12
                                color: ThemeBackend.subtext0
                            }
                        }

                        MouseArea {
                            id: wfMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                Quickshell.execDetached(["nmcli", "dev", "wifi", "connect", modelData.ssid]);
                                ccPopup.wifiSsid = modelData.ssid;
                                ccPopup.ccPage = "";
                            }
                        }
                    }
                }
            }
        }

        // ── Apple-style Bluetooth Subpage ──
        GlassCard {
            Layout.fillWidth: true
            visible: ccPopup.ccPage === "bluetooth"
            implicitHeight: btPageCol.implicitHeight + 24
            radius: 24

            ColumnLayout {
                id: btPageCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 12
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: "‹"
                        font.family: ThemeBackend.fontFamily
                        font.pixelSize: 20
                        color: ThemeBackend.text
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -6
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ccPopup.ccPage = ""
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: "Bluetooth"
                        font.family: ThemeBackend.fontFamily
                        font.weight: Font.Bold
                        font.pixelSize: 14
                        color: ThemeBackend.text
                    }

                    MacSwitch {
                        checked: ccPopup.btOn
                        onToggled: val => {
                            ccPopup.btOn = val;
                            Quickshell.execDetached(["bluetoothctl", "power", val ? "on" : "off"]);
                            if (val) btListPoll.running = true;
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: Qt.rgba(1, 1, 1, ccPopup.isDark ? 0.12 : 0.24)
                }

                Text {
                    visible: !ccPopup.btOn || ccPopup.btDevices.length === 0
                    Layout.fillWidth: true
                    Layout.topMargin: 12
                    Layout.bottomMargin: 12
                    horizontalAlignment: Text.AlignHCenter
                    text: !ccPopup.btOn ? (ccPopup.isRu ? "Bluetooth выключен" : "Bluetooth Off") : (ccPopup.isRu ? "Нет устройств" : "No Devices")
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: 12
                    color: ThemeBackend.subtext0
                }

                Repeater {
                    model: ccPopup.btOn ? ccPopup.btDevices : []
                    delegate: Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        height: 36
                        radius: 10
                        color: btMa.containsMouse ? Qt.rgba(1, 1, 1, ccPopup.isDark ? 0.14 : 0.28) : "transparent"

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            spacing: 10

                            Rectangle {
                                width: 26
                                height: 26
                                radius: 13
                                color: Qt.rgba(1, 1, 1, modelData.connected ? 0.24 : 0.10)
                                Text {
                                    anchors.centerIn: parent
                                    text: "󰂯"
                                    font.family: ThemeBackend.iconFont
                                    font.pixelSize: 14
                                    color: ThemeBackend.text
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                text: modelData.name
                                font.family: ThemeBackend.fontFamily
                                font.pixelSize: 12
                                font.weight: modelData.connected ? Font.DemiBold : Font.Normal
                                color: ThemeBackend.text
                                elide: Text.ElideRight
                            }

                            Text {
                                visible: modelData.connected
                                text: ccPopup.isRu ? "Подкл." : "Conn."
                                font.family: ThemeBackend.fontFamily
                                font.pixelSize: 11
                                color: ThemeBackend.subtext0
                            }
                        }

                        MouseArea {
                            id: btMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                Quickshell.execDetached(["bluetoothctl", modelData.connected ? "disconnect" : "connect", modelData.mac]);
                                btListPoll.running = true;
                            }
                        }
                    }
                }
            }
        }
    }
}
