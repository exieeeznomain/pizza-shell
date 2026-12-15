import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import "../../../reusables"
import "../../../"

Item {
    id: root
    anchors.fill: parent

    property bool previewMode: false
    property real surfaceOpacity: 1.0

    property real minWidth: 240
    property real minHeight: 150
    property real maxWidth: 600
    property real maxHeight: 360
    property real minAspect: 1.3
    property real maxAspect: 2.8
    property bool isRound: false

    readonly property real cardRadius: Math.min(28, Math.min(width, height) * 0.14)
    readonly property var player: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null
    readonly property string trackTitle: player && player.trackTitle ? player.trackTitle : (I18n.currentLang === "ru" ? "Ничего не играет" : "Not Playing")
    readonly property string trackArtist: player && player.trackArtist ? player.trackArtist : "macOS Music"
    readonly property string artUrl: player && player.trackArtUrl ? player.trackArtUrl : ""

    property real posSec: player ? (player.position || 0) : 0
    readonly property real lenSec: player ? (player.length || 0) : 0
    readonly property real progress: lenSec > 0 ? Math.max(0, Math.min(1, posSec / lenSec)) : 0

    function fmtTime(sec) {
        const s = Math.max(0, Math.floor(sec));
        const m = Math.floor(s / 60);
        const r = s % 60;
        return m + ":" + (r < 10 ? "0" + r : r);
    }

    Timer {
        interval: 1000
        running: root.visible && !root.previewMode && root.player && root.player.isPlaying
        repeat: true
        onTriggered: {
            if (root.player) root.posSec = root.player.position || 0;
        }
    }

    Connections {
        target: root.player
        ignoreUnknownSignals: true
        function onPositionChanged() { if (root.player) root.posSec = root.player.position || 0; }
        function onTrackTitleChanged() { if (root.player) root.posSec = root.player.position || 0; }
    }

    Rectangle {
        anchors.fill: parent
        radius: root.cardRadius
        color: ThemeBackend.liquidGlass ? "transparent" : Qt.alpha(ThemeBackend.surface0, ThemeBackend.elementOpacity * root.surfaceOpacity)

        WallpaperBlur {
            z: -1
            anchors.fill: parent
            opacity: root.surfaceOpacity
            radius: parent.radius
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.max(14, root.height * 0.085)
            spacing: Math.max(6, root.height * 0.04)

            // Top: Album art + Title/Artist
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.max(12, root.width * 0.035)

                Rectangle {
                    readonly property real artSize: Math.max(44, Math.min(82, root.height * 0.36))
                    Layout.preferredWidth: artSize
                    Layout.preferredHeight: artSize
                    radius: Math.max(10, artSize * 0.20)
                    color: ThemeBackend.isLight ? Qt.rgba(0, 0, 0, 0.08) : Qt.rgba(1, 1, 1, 0.14)
                    clip: true

                    Image {
                        anchors.fill: parent
                        source: root.artUrl
                        fillMode: Image.PreserveAspectCrop
                        visible: root.artUrl !== ""
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: root.artUrl === ""
                        text: "󰎈"
                        font.family: ThemeBackend.iconFont
                        font.pixelSize: parent.height * 0.45
                        color: ThemeBackend.subtext0
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 2

                    Text {
                        text: root.trackTitle
                        font.family: ThemeBackend.fontFamily
                        font.weight: Font.DemiBold
                        font.pixelSize: Math.max(13, Math.min(19, root.height * 0.088))
                        color: ThemeBackend.text
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }

                    Text {
                        text: root.trackArtist
                        font.family: ThemeBackend.fontFamily
                        font.pixelSize: Math.max(11, Math.min(16, root.height * 0.075))
                        color: ThemeBackend.subtext0
                        opacity: 0.85
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }
            }

            Item { Layout.fillHeight: true }

            // Time + Progress slider
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 5

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: root.fmtTime(root.posSec)
                        font.family: ThemeBackend.fontFamily
                        font.weight: Font.Medium
                        font.pixelSize: Math.max(10, Math.min(12, root.height * 0.058))
                        color: ThemeBackend.subtext0
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: root.lenSec > 0 ? ("-" + root.fmtTime(Math.max(0, root.lenSec - root.posSec))) : "-0:00"
                        font.family: ThemeBackend.fontFamily
                        font.weight: Font.Medium
                        font.pixelSize: Math.max(10, Math.min(12, root.height * 0.058))
                        color: ThemeBackend.subtext0
                    }
                }

                Item {
                    id: seekTrack
                    Layout.fillWidth: true
                    Layout.preferredHeight: 14

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        height: 4
                        radius: 2
                        color: ThemeBackend.isLight ? Qt.rgba(0, 0, 0, 0.14) : Qt.rgba(1, 1, 1, 0.22)

                        Rectangle {
                            width: parent.width * root.progress
                            height: parent.height
                            radius: 2
                            color: ThemeBackend.text
                        }
                    }

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        x: Math.max(0, Math.min(parent.width - width, parent.width * root.progress - width / 2))
                        width: 10
                        height: 10
                        radius: 5
                        color: ThemeBackend.text
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: !root.previewMode && root.player && root.lenSec > 0 && root.player.canSeek
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            const frac = Math.max(0, Math.min(1, mouse.x / width));
                            root.player.position = frac * root.lenSec;
                            root.posSec = root.player.position;
                        }
                    }
                }
            }

            // Bottom transport controls
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 2

                Text {
                    text: "󰑖"
                    font.family: ThemeBackend.iconFont
                    font.pixelSize: Math.max(15, Math.min(20, root.height * 0.095))
                    color: ThemeBackend.subtext0
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -6
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (root.player && root.player.loopStatus !== undefined) {
                                root.player.loopStatus = (root.player.loopStatus === MprisLoopState.None) ? MprisLoopState.Playlist : MprisLoopState.None;
                            }
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                Row {
                    spacing: Math.max(18, root.width * 0.06)
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "󰒮"
                        font.family: ThemeBackend.iconFont
                        font.pixelSize: Math.max(18, Math.min(24, root.height * 0.115))
                        color: ThemeBackend.text
                        MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: if (root.player && root.player.canGoPrevious) root.player.previous() }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: (root.player && root.player.isPlaying) ? "󰏤" : "󰐊"
                        font.family: ThemeBackend.iconFont
                        font.pixelSize: Math.max(22, Math.min(28, root.height * 0.135))
                        color: ThemeBackend.text
                        MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: if (root.player) root.player.togglePlaying() }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "󰒭"
                        font.family: ThemeBackend.iconFont
                        font.pixelSize: Math.max(18, Math.min(24, root.height * 0.115))
                        color: ThemeBackend.text
                        MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: if (root.player && root.player.canGoNext) root.player.next() }
                    }
                }

                Item { Layout.fillWidth: true }

                Text {
                    text: "󰓃"
                    font.family: ThemeBackend.iconFont
                    font.pixelSize: Math.max(15, Math.min(20, root.height * 0.095))
                    color: ThemeBackend.subtext0
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -6
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ShellRouter.toggle("music")
                    }
                }
            }
        }
    }
}
