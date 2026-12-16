import QtQuick
import QtQuick.Layouts
import "../"

Item {
    id: controls
    required property var screenRoot
    anchors.fill: parent

    readonly property bool isRu: typeof I18n !== "undefined" && I18n.currentLang === "ru"

    RowLayout {
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottomMargin: screenRoot.s(22)
        spacing: screenRoot.s(28)

        Repeater {
            model: [
                { icon: "󰒲", label: controls.isRu ? "Сон" : "Sleep", action: () => { screenRoot.suspendProcess.running = true; } },
                { icon: "󰑓", label: controls.isRu ? "Перезапуск" : "Restart", action: () => { screenRoot.reloadProcess.running = true; } },
                { icon: "󰐥", label: controls.isRu ? "Выключить" : "Shut Down", action: () => { screenRoot.poweroffProcess.running = true; } }
            ]
            delegate: ColumnLayout {
                required property var modelData
                spacing: screenRoot.s(5)

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    width: screenRoot.s(34)
                    height: screenRoot.s(34)
                    radius: width / 2
                    color: pMa.pressed
                        ? Qt.rgba(1, 1, 1, 0.34)
                        : (pMa.containsMouse ? Qt.rgba(1, 1, 1, 0.24) : Qt.rgba(1, 1, 1, 0.14))
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, 0.28)
                    Behavior on color { ColorAnimation { duration: 120 } }

                    Text {
                        anchors.centerIn: parent
                        text: modelData.icon
                        font.family: ThemeBackend.iconFont
                        font.pixelSize: screenRoot.s(15)
                        color: "#ffffff"
                    }

                    MouseArea {
                        id: pMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: modelData.action()
                    }
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: modelData.label
                    font.family: ThemeBackend.sfProFont
                    font.pixelSize: screenRoot.s(10.5)
                    font.weight: Font.Medium
                    color: Qt.rgba(1, 1, 1, 0.86)
                }
            }
        }
    }
}
