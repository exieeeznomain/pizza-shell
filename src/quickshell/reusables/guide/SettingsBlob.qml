import QtQuick
import QtQuick.Layouts
import "../../"
import "../"

Rectangle {
    id: root
    Layout.fillWidth: true

    readonly property bool isSettingsBlob: true

    property real cornerRadius: Scaler.s(10)
    property color baseColor: Qt.alpha(
        ThemeBackend.isLight ? "#ffffff" : "#28282b", ThemeBackend.liquidGlass ? 0.55 : 1)

    default property alias content: blobCol.data

    radius: root.cornerRadius
    color: root.baseColor
    border.width: 1
    border.color: ThemeBackend.isLight ? Qt.rgba(0, 0, 0, 0.06) : Qt.rgba(1, 1, 1, 0.08)
    clip: true

    implicitHeight: blobCol.implicitHeight
    Layout.preferredHeight: implicitHeight

    ColumnLayout {
        id: blobCol
        readonly property bool isBlobColumn: true
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: 0
    }
}
