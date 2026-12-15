import QtQuick
import QtQuick.Layouts
import "../../../reusables"
import "../../../"

Item {
    id: root
    anchors.fill: parent

    property bool previewMode: false
    property real surfaceOpacity: 1.0

    property real minWidth: 280
    property real minHeight: 260
    property real maxWidth: 600
    property real maxHeight: 560
    property real minAspect: 0.8
    property real maxAspect: 1.5
    property bool isRound: false

    readonly property real cardRadius: Math.min(28, Math.min(width, height) * 0.10)
    readonly property var wData: (typeof Weather !== "undefined" && Weather.data) ? Weather.data : null
    readonly property string city: (wData && wData.city) ? String(wData.city) : "Kyiv"
    readonly property string currentTemp: (typeof Weather !== "undefined" && Weather.currentTemp !== "" && !isNaN(parseFloat(Weather.currentTemp))) ? (Math.round(parseFloat(Weather.currentTemp)) + "°") : "--°"
    readonly property string currentIcon: (typeof Weather !== "undefined" && Weather.currentIcon) ? Weather.currentIcon : "󰖕"
    readonly property string desc: (wData && wData.forecast && wData.forecast[0] && wData.forecast[0].desc) ? wData.forecast[0].desc : ((wData && wData.desc) ? wData.desc : "Clear")

    readonly property var forecastDays: {
        if (wData && Array.isArray(wData.forecast) && wData.forecast.length > 0) {
            return wData.forecast.slice(0, 5);
        }
        return [
            { day: "Wed", icon: "󰖙", min: 15, max: 29 },
            { day: "Thu", icon: "󰖐", min: 13, max: 23 },
            { day: "Fri", icon: "󰖐", min: 12, max: 23 },
            { day: "Sat", icon: "󰖐", min: 12, max: 26 },
            { day: "Sun", icon: "󰖙", min: 15, max: 30 }
        ];
    }

    readonly property real globalMin: {
        let m = 999;
        for (let i = 0; i < forecastDays.length; i++) {
            let v = Number(forecastDays[i].min ?? forecastDays[i].tempMin ?? 10);
            if (!isNaN(v) && v < m) m = v;
        }
        return m === 999 ? 10 : m;
    }

    readonly property real globalMax: {
        let m = -999;
        for (let i = 0; i < forecastDays.length; i++) {
            let v = Number(forecastDays[i].max ?? forecastDays[i].tempMax ?? 25);
            if (!isNaN(v) && v > m) m = v;
        }
        return m <= globalMin ? globalMin + 10 : m;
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
            anchors.margins: Math.max(14, Math.min(width, height) * 0.065)
            spacing: Math.max(6, root.height * 0.025)

            RowLayout {
                Layout.fillWidth: true

                ColumnLayout {
                    spacing: 0
                    Text {
                        text: root.city
                        font.family: ThemeBackend.fontFamily
                        font.weight: Font.DemiBold
                        font.pixelSize: Math.max(13, Math.min(18, root.height * 0.055))
                        color: ThemeBackend.text
                    }
                    Text {
                        text: root.currentTemp
                        font.family: ThemeBackend.fontFamily
                        font.weight: Font.Light
                        font.pixelSize: Math.max(28, Math.min(48, root.height * 0.145))
                        color: ThemeBackend.text
                    }
                }

                Item { Layout.fillWidth: true }

                ColumnLayout {
                    Layout.alignment: Qt.AlignTop | Qt.AlignRight
                    spacing: 2

                    Text {
                        Layout.alignment: Qt.AlignRight
                        text: root.currentIcon
                        font.family: ThemeBackend.iconFont
                        font.pixelSize: Math.max(22, Math.min(34, root.height * 0.095))
                        color: ThemeBackend.yellow
                    }
                    Text {
                        Layout.alignment: Qt.AlignRight
                        text: root.desc
                        font.family: ThemeBackend.fontFamily
                        font.weight: Font.Medium
                        font.pixelSize: Math.max(10, Math.min(13, root.height * 0.04))
                        color: ThemeBackend.subtext1
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.rgba(1, 1, 1, 0.14)
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 4

                Repeater {
                    model: root.forecastDays
                    delegate: RowLayout {
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 8

                        readonly property real dMin: Number(modelData.min ?? modelData.tempMin ?? 12)
                        readonly property real dMax: Number(modelData.max ?? modelData.tempMax ?? 24)
                        readonly property real span: Math.max(1, root.globalMax - root.globalMin)
                        readonly property real barStart: Math.max(0, Math.min(1, (dMin - root.globalMin) / span))
                        readonly property real barEnd: Math.max(barStart + 0.08, Math.min(1, (dMax - root.globalMin) / span))

                        Text {
                            Layout.preferredWidth: Math.max(34, root.width * 0.13)
                            text: String(modelData.day ?? modelData.name ?? ("D" + (index + 1))).slice(0, 3)
                            font.family: ThemeBackend.fontFamily
                            font.weight: Font.Medium
                            font.pixelSize: Math.max(11, Math.min(14, root.height * 0.042))
                            color: ThemeBackend.text
                        }

                        Text {
                            Layout.preferredWidth: Math.max(20, root.width * 0.08)
                            horizontalAlignment: Text.AlignHCenter
                            text: String(modelData.icon ?? "󰖕")
                            font.family: ThemeBackend.iconFont
                            font.pixelSize: Math.max(13, Math.min(18, root.height * 0.05))
                            color: ThemeBackend.yellow
                        }

                        Text {
                            Layout.preferredWidth: Math.max(26, root.width * 0.10)
                            horizontalAlignment: Text.AlignRight
                            text: Math.round(dMin) + "°"
                            font.family: ThemeBackend.fontFamily
                            font.pixelSize: Math.max(11, Math.min(13, root.height * 0.04))
                            color: ThemeBackend.subtext0
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 5

                            Rectangle {
                                anchors.fill: parent
                                radius: height / 2
                                color: Qt.rgba(1, 1, 1, 0.14)
                            }

                            Rectangle {
                                x: parent.width * barStart
                                width: Math.max(6, parent.width * (barEnd - barStart))
                                height: parent.height
                                radius: height / 2
                                gradient: Gradient {
                                    orientation: Gradient.Horizontal
                                    GradientStop { position: 0.0; color: ThemeBackend.blue }
                                    GradientStop { position: 1.0; color: ThemeBackend.mauve }
                                }
                            }
                        }

                        Text {
                            Layout.preferredWidth: Math.max(26, root.width * 0.10)
                            horizontalAlignment: Text.AlignRight
                            text: Math.round(dMax) + "°"
                            font.family: ThemeBackend.fontFamily
                            font.weight: Font.Medium
                            font.pixelSize: Math.max(11, Math.min(13, root.height * 0.04))
                            color: ThemeBackend.text
                        }
                    }
                }
            }
        }
    }
}
