import QtQuick
import QtQuick.Layouts
import "../../"
import "../"

Rectangle {
    id: root
    Layout.fillWidth: true

    readonly property bool isSettingsBlob: true

    property real cornerRadius: Scaler.s(10)
    property color baseColor: "transparent"

    default property alias content: blobCol.data

    radius: root.cornerRadius
    color: "transparent"
    border.width: 0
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
