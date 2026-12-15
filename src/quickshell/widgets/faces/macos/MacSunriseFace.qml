import QtQuick
import QtQuick.Layouts
import "../../../reusables"
import "../../../"

Item {
    id: root
    anchors.fill: parent

    property bool previewMode: false
    property real surfaceOpacity: 1.0

    property real minWidth: 80
    property real minHeight: 80
    property real maxWidth: 260
    property real maxHeight: 260
    property real minAspect: 0.85
    property real maxAspect: 1.2
    property bool isRound: false

    readonly property real cardRadius: Math.min(26, Math.min(width, height) * 0.20)
    readonly property string sunriseText: {
        if (typeof Weather !== "undefined" && Weather.data && Weather.data.sunrise) return String(Weather.data.sunrise);
        return "06:20";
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
            anchors.centerIn: parent
            spacing: Math.max(2, root.height * 0.04)

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "󰖜"
                font.family: ThemeBackend.iconFont
                font.pixelSize: Math.max(18, Math.min(36, root.height * 0.32))
                color: ThemeBackend.yellow
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: root.sunriseText
                font.family: ThemeBackend.fontFamily
                font.weight: Font.DemiBold
                font.pixelSize: Math.max(11, Math.min(20, root.height * 0.17))
                color: ThemeBackend.text
            }
        }
    }
}
