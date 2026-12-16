import QtQuick
import QtQuick.Window
import QtQuick.Controls
import "../"

Row {
    id: controls
    required property var popup
    required property color ink
    readonly property bool ru: I18n.currentLang === "ru"
    spacing: popup.s(3)

    Repeater {
        model: ["minimize", "maximize", "close"]
        delegate: Rectangle {
            id: button
            required property string modelData
            readonly property bool closeButton: modelData === "close"
            readonly property bool restore: modelData === "maximize" && controls.popup.maximized
            readonly property string label: closeButton ? (controls.ru ? "Закрыть" : "Close")
                : modelData === "minimize" ? (controls.ru ? "Свернуть" : "Minimize")
                : restore ? (controls.ru ? "Восстановить" : "Restore")
                : (controls.ru ? "Развернуть" : "Maximize")
            readonly property color glyph: closeButton && pointer.containsMouse ? "white" : controls.ink
            width: controls.popup.s(31)
            height: controls.popup.s(28)
            radius: controls.popup.s(7)
            color: pointer.containsMouse ? (closeButton ? "#e44643" : Qt.alpha(controls.ink, pointer.pressed ? 0.16 : 0.09)) : "transparent"
            Behavior on color { ColorAnimation { duration: 100 } }

            function trigger() {
                if (closeButton) controls.popup.closePopup();
                else if (modelData === "minimize") controls.Window.window.showMinimized();
                else controls.popup.toggleMaximize();
            }

            Accessible.role: Accessible.Button
            Accessible.name: label
            Accessible.onPressAction: trigger()
            ToolTip.visible: pointer.containsMouse && !pointer.pressed
            ToolTip.delay: 750
            ToolTip.text: label

            Item {
                anchors.centerIn: parent
                width: controls.popup.s(12)
                height: width
                opacity: pointer.containsMouse ? 1 : 0.78
                scale: pointer.pressed ? 0.88 : 1
                Rectangle {
                    visible: button.modelData !== "maximize"
                    anchors.centerIn: parent
                    width: parent.width
                    height: controls.popup.s(1.5)
                    radius: height / 2
                    color: button.glyph
                    rotation: button.closeButton ? 45 : 0
                    antialiasing: true
                }
                Rectangle {
                    visible: button.closeButton
                    anchors.centerIn: parent
                    width: parent.width
                    height: controls.popup.s(1.5)
                    radius: height / 2
                    color: button.glyph
                    rotation: -45
                    antialiasing: true
                }
                Rectangle {
                    visible: button.modelData === "maximize"
                    anchors.centerIn: parent
                    width: controls.popup.s(button.restore ? 8 : 10)
                    height: width
                    color: "transparent"
                    border.color: button.glyph
                    radius: controls.popup.s(2)
                    anchors.horizontalCenterOffset: button.restore ? -1 : 0
                    anchors.verticalCenterOffset: button.restore ? 1 : 0
                }
                Rectangle {
                    visible: button.restore
                    anchors.right: parent.right
                    anchors.top: parent.top
                    width: parent.width * 0.7
                    height: 1
                    color: button.glyph
                    Rectangle {
                        anchors.right: parent.right
                        width: 1
                        height: controls.popup.s(8)
                        color: parent.color
                    }
                }
            }
            MouseArea {
                id: pointer
                anchors.fill: parent
                hoverEnabled: true
                onClicked: button.trigger()
            }
        }
    }
}
