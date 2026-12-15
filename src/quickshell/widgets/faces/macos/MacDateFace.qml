import QtQuick
import QtQuick.Layouts
import "../../../reusables"
import "../../../"

Item {
    id: root
    anchors.fill: parent

    property bool previewMode: false
    property real surfaceOpacity: 1.0

    property real minWidth: 140
    property real minHeight: 140
    property real maxWidth: 420
    property real maxHeight: 420
    property real minAspect: 0.75
    property real maxAspect: 1.35
    property bool isRound: false

    readonly property real cardRadius: Math.min(28, Math.min(width, height) * 0.14)
    property date now: new Date()

    Timer {
        interval: 30000
        running: root.visible && !root.previewMode
        repeat: true
        onTriggered: root.now = new Date()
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
            anchors.margins: Math.max(12, Math.min(width, height) * 0.10)
            spacing: 0

            Row {
                Layout.alignment: Qt.AlignHCenter
                spacing: Math.max(4, root.width * 0.03)

                Text {
                    text: Qt.formatDate(root.now, "ddd")
                    font.family: ThemeBackend.fontFamily
                    font.weight: Font.Bold
                    font.pixelSize: Math.max(12, Math.min(22, root.height * 0.12))
                    color: ThemeBackend.red
                }

                Text {
                    text: Qt.formatDate(root.now, "MMM")
                    font.family: ThemeBackend.fontFamily
                    font.weight: Font.DemiBold
                    font.pixelSize: Math.max(12, Math.min(22, root.height * 0.12))
                    color: ThemeBackend.subtext1
                }
            }

            Item { Layout.fillHeight: true }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: Qt.formatDate(root.now, "d")
                font.family: ThemeBackend.fontFamily
                font.weight: Font.DemiBold
                font.pixelSize: Math.max(36, Math.min(110, root.height * 0.48))
                lineHeight: 0.92
                color: ThemeBackend.text
            }

            Item { Layout.fillHeight: true }
        }
    }
}
