import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls
import "../../"
import "../../reusables"

DisplayMainState {
    id: displayTabRoot

    GuideScrollView {
        rootObj: displayTabRoot.rootObj
        spacing: rootObj.s(12)
        enabled: !displayTabRoot.applying

        DisplayArrangement {
            tab: displayTabRoot
            visible: displayTabRoot.niri && displayTabRoot.monitorsList.length > 0
        }
        Text {
            Layout.fillWidth: true
            visible: text !== ""
            text: displayTabRoot.displayError
            color: ThemeBackend.text
            wrapMode: Text.Wrap
        }
        Repeater {
            model: displayTabRoot.monitorsList
            delegate: DisplayMonitorCard {
                tab: displayTabRoot
                visible: !tab.niri || tab.selectedOutput?.name === monName
            }
        }
    }

    Controls.Popup {
        anchors.centerIn: Controls.Overlay.overlay
        modal: true
        visible: displayTabRoot.visible && displayTabRoot.secondsLeft > 0
        closePolicy: Controls.Popup.NoAutoClose
        width: Math.min(displayTabRoot.width-16, displayTabRoot.rootObj.s(360))
        padding: 20
        background: Rectangle {
            radius: 18
            color: ThemeBackend.isLight ? "#fafafa" : "#29292d"
            border.color: Qt.alpha(ThemeBackend.text,0.14)
        }
        contentItem: ColumnLayout {
            spacing: 12
            Text {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                horizontalAlignment: Text.AlignHCenter
                text: displayTabRoot.ru ? "Сохранить настройки экрана?" : "Keep display settings?"
                color: ThemeBackend.text
                font.family: ThemeBackend.sfProFont
                font.pixelSize: 16
                font.bold: true
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: (displayTabRoot.ru ? "Возврат через " : "Reverting in ") + displayTabRoot.secondsLeft + (displayTabRoot.ru ? " с" : " s")
                color: ThemeBackend.subtext0
                font.pixelSize: 13
            }
            RowLayout {
                Layout.fillWidth: true
                Repeater {
                    model: displayTabRoot.ru ? ["Вернуть", "Сохранить"] : ["Revert", "Keep"]
                    delegate: Rectangle {
                        required property int index
                        required property string modelData
                        Layout.fillWidth: true
                        implicitHeight: 34
                        radius: 9
                        color: index ? "#0064d8" : Qt.alpha(ThemeBackend.text,0.1)
                        Text {
                            anchors.centerIn: parent
                            text: parent.modelData
                            color: parent.index ? "white" : ThemeBackend.text
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: displayTabRoot.confirm(parent.index === 1) }
                    }
                }
            }
        }
    }
}
