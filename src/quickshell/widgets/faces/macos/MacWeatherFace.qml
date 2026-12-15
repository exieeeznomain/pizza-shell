import QtQuick
import QtQuick.Layouts
import "../../../reusables"
import "../../../"

Item {
    id: root
    anchors.fill: parent

    property bool previewMode: false
    property real surfaceOpacity: 1.0

    property real minWidth: 160
    property real minHeight: 160
    property real maxWidth: 600
    property real maxHeight: 500
    property real minAspect: 0.7
    property real maxAspect: 2.6
    property bool isRound: false

    readonly property real cardRadius: Math.min(28, Math.min(width, height) * 0.14)
    readonly property bool isWide: width / Math.max(1, height) >= 1.45
    readonly property var wData: (typeof Weather !== "undefined" && Weather.data) ? Weather.data : null
    readonly property string city: (wData && wData.city) ? String(wData.city) : "Kyiv"
    readonly property string temp: (typeof Weather !== "undefined" && Weather.currentTemp !== "" && !isNaN(parseFloat(Weather.currentTemp)))
        ? (Math.round(parseFloat(Weather.currentTemp)) + "°")
        : "--°"
    readonly property string icon: (typeof Weather !== "undefined" && Weather.currentIcon) ? Weather.currentIcon : "󰖕"
    readonly property string desc: (wData && wData.forecast && wData.forecast[0] && wData.forecast[0].desc)
        ? String(wData.forecast[0].desc)
        : ((wData && wData.desc) ? String(wData.desc) : "")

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
            anchors.margins: Math.max(14, Math.min(width, height) * 0.09)
            spacing: 4

            RowLayout {
                Layout.fillWidth: true

                ColumnLayout {
                    spacing: 0
                    Text {
                        text: root.city
                        font.family: ThemeBackend.fontFamily
                        font.weight: Font.DemiBold
                        font.pixelSize: Math.max(12, Math.min(20, root.height * 0.095))
                        color: ThemeBackend.text
                    }
                    Text {
                        text: root.temp
                        font.family: ThemeBackend.fontFamily
                        font.weight: Font.Light
                        font.pixelSize: Math.max(28, Math.min(54, root.height * 0.27))
                        color: ThemeBackend.text
                    }
                }

                Item { Layout.fillWidth: true }

                Text {
                    text: root.icon
                    font.family: ThemeBackend.iconFont
                    font.pixelSize: Math.max(24, Math.min(40, root.height * 0.18))
                    color: ThemeBackend.yellow
                    Layout.alignment: Qt.AlignTop
                }
            }

            Item { Layout.fillHeight: true }

            Text {
                text: root.desc
                font.family: ThemeBackend.fontFamily
                font.weight: Font.Medium
                font.pixelSize: Math.max(11, Math.min(14, root.height * 0.07))
                color: ThemeBackend.subtext1
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
        }
    }
}
