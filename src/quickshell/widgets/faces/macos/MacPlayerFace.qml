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

    property real minWidth: 220
    property real minHeight: 110
    property real maxWidth: 550
    property real maxHeight: 260
    property real minAspect: 1.4
    property real maxAspect: 3.0
    property bool isRound: false

    readonly property real cardRadius: Math.min(28, Math.min(width, height) * 0.14)
    readonly property var player: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null
    readonly property string trackTitle: player && player.trackTitle ? player.trackTitle : (I18n.currentLang === "ru" ? "Ничего не играет" : "Not Playing")
    readonly property string trackArtist: player && player.trackArtist ? player.trackArtist : "macOS Music"
    readonly property string artUrl: player && player.trackArtUrl ? player.trackArtUrl : ""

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

        RowLayout {
            anchors.fill: parent
            anchors.margins: Math.max(12, root.height * 0.10)
            spacing: Math.max(12, root.height * 0.09)

            Rectangle {
                Layout.fillHeight: true
                Layout.preferredWidth: height
                radius: Math.max(8, root.cardRadius * 0.55)
                color: Qt.rgba(1, 1, 1, 0.12)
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
                    color: Qt.rgba(1, 1, 1, 0.65)
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 4

                Item { Layout.fillHeight: true }

                Text {
                    text: root.trackTitle
                    font.family: ThemeBackend.fontFamily
                    font.weight: Font.Bold
                    font.pixelSize: Math.max(12, root.height * 0.10)
                    color: ThemeBackend.text
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                Text {
                    text: root.trackArtist
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: Math.max(10, root.height * 0.08)
                    color: Qt.rgba(1, 1, 1, 0.72)
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                RowLayout {
                    spacing: 14
                    Layout.topMargin: 4

                    Text {
                        text: "󰒮"
                        font.family: ThemeBackend.iconFont
                        font.pixelSize: Math.max(16, root.height * 0.13)
                        color: ThemeBackend.text
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (root.player && root.player.canGoPrevious) root.player.previous() }
                    }
                    Text {
                        text: (root.player && root.player.isPlaying) ? "󰏤" : "󰐊"
                        font.family: ThemeBackend.iconFont
                        font.pixelSize: Math.max(20, root.height * 0.16)
                        color: ThemeBackend.text
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (root.player) root.player.togglePlaying() }
                    }
                    Text {
                        text: "󰒭"
                        font.family: ThemeBackend.iconFont
                        font.pixelSize: Math.max(16, root.height * 0.13)
                        color: ThemeBackend.text
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (root.player && root.player.canGoNext) root.player.next() }
                    }
                }

                Item { Layout.fillHeight: true }
            }
        }
    }
}
