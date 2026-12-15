import QtQuick
import "../../../reusables"
import "../../../"

Item {
    id: root
    anchors.fill: parent

    property bool previewMode: false
    property real surfaceOpacity: 1.0

    property real minWidth: 160
    property real minHeight: 160
    property real maxWidth: 460
    property real maxHeight: 460
    property real minAspect: 0.85
    property real maxAspect: 1.2
    property bool isRound: false

    readonly property real cardRadius: Math.min(28, Math.min(width, height) * 0.14)
    property date now: new Date()

    Timer {
        interval: 1000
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

        Item {
            id: dial
            anchors.centerIn: parent
            width: Math.min(parent.width, parent.height) * 0.78
            height: width

            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: ThemeBackend.isLight ? Qt.rgba(0, 0, 0, 0.06) : Qt.rgba(1, 1, 1, 0.10)
                border.width: 1
                border.color: ThemeBackend.isLight ? Qt.rgba(0, 0, 0, 0.12) : Qt.rgba(1, 1, 1, 0.12)
            }

            Repeater {
                model: 12
                Item {
                    required property int index
                    anchors.fill: parent
                    rotation: index * 30
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: dial.height * 0.05
                        width: (index % 3 === 0) ? 2 : 1
                        height: (index % 3 === 0) ? dial.height * 0.07 : dial.height * 0.04
                        radius: width / 2
                        color: Qt.alpha(ThemeBackend.text, (index % 3 === 0) ? 0.9 : 0.45)
                    }
                }
            }

            Item {
                anchors.fill: parent
                rotation: ((root.now.getHours() % 12) + root.now.getMinutes() / 60) * 30
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: dial.height * 0.24
                    width: Math.max(2.5, dial.width * 0.028)
                    height: dial.height * 0.28
                    radius: width / 2
                    color: ThemeBackend.text
                }
            }

            Item {
                anchors.fill: parent
                rotation: (root.now.getMinutes() + root.now.getSeconds() / 60) * 6
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: dial.height * 0.12
                    width: Math.max(2, dial.width * 0.02)
                    height: dial.height * 0.40
                    radius: width / 2
                    color: ThemeBackend.text
                }
            }

            Item {
                anchors.fill: parent
                rotation: root.now.getSeconds() * 6
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: dial.height * 0.10
                    width: 1.5
                    height: dial.height * 0.44
                    radius: 1
                    color: ThemeBackend.peach
                }
            }

            Rectangle {
                anchors.centerIn: parent
                width: Math.max(5, dial.width * 0.055)
                height: width
                radius: width / 2
                color: ThemeBackend.peach
            }
        }
    }
}
