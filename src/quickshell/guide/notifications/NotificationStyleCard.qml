import QtQuick
import QtQuick.Layouts
import "../../"

Rectangle {
    id: card
    required property var tab
    required property var variant
    required property string faceFile
    required property var sampleModel
    required property bool selected
    readonly property var ui: tab.rootObj
    signal picked(string id)

    Layout.fillWidth: true
    implicitHeight: Math.max(ui.s(52), face.implicitHeight + ui.s(20))
    radius: ui.s(10)
    color: Qt.alpha(ThemeBackend.text, hover.hovered ? 0.09 : 0.045)
    border.width: selected ? 2 : 1
    border.color: selected ? "#007aff" : Qt.alpha(ThemeBackend.text, 0.08)
    activeFocusOnTab: true
    Keys.onSpacePressed: picked(variant.id)
    Keys.onReturnPressed: picked(variant.id)
    Accessible.role: Accessible.RadioButton
    Accessible.name: variant.name
    Accessible.checked: selected
    Accessible.onPressAction: picked(variant.id)

    RowLayout {
        anchors.fill: parent
        anchors.margins: card.ui.s(10)
        spacing: card.ui.s(8)
        Rectangle {
            Layout.preferredWidth: card.ui.s(16)
            Layout.preferredHeight: card.ui.s(16)
            radius: width / 2
            border.color: card.selected ? "#007aff" : ThemeBackend.subtext0
            border.width: card.selected ? card.ui.s(5) : 1
            color: card.selected ? "white" : "transparent"
        }
        Text {
            Layout.fillWidth: true
            Layout.minimumWidth: card.ui.s(60)
            text: card.variant.name
            font.family: ThemeBackend.sfProFont
            font.pixelSize: card.ui.s(13)
            color: ThemeBackend.text
            wrapMode: Text.Wrap
        }
        Loader {
            id: face
            Layout.preferredWidth: card.ui.s(350)
            Layout.minimumWidth: 0
            Layout.fillWidth: true
            Layout.maximumWidth: card.ui.s(350)
            enabled: false
            active: card.tab.visible && card.visible
            source: "../../notifications/types/" + card.faceFile
            onLoaded: {
                item.root = card.ui;
                item.cardStyle = card.variant.id;
                item.model = card.sampleModel;
            }
        }
    }

    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: card.picked(card.variant.id) }
}
