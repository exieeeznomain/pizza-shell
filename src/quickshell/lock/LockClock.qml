import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import "../"
import "../reusables"

Item {
    id: clockModule
    required property var screenRoot

    property var currentTime: new Date()
    anchors.fill: parent

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: clockModule.currentTime = new Date()
    }

    // Top-right macOS lock status bar (keyboard, battery %, battery icon, Wi-Fi)
    RowLayout {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: screenRoot.s(12)
        anchors.rightMargin: screenRoot.s(18)
        spacing: screenRoot.s(10)

        Text {
            text: I18n.currentLang === "ru" ? "RU" : "U.S."
            font.family: ThemeBackend.sfProFont
            font.pixelSize: screenRoot.s(12)
            font.weight: Font.Medium
            color: Qt.rgba(1, 1, 1, 0.90)
        }

        // Battery % + clean macOS battery icon
        RowLayout {
            visible: typeof SysData !== "undefined" && !isNaN(SysData.batteryCapacity)
            spacing: screenRoot.s(5)

            Text {
                text: ((typeof SysData !== "undefined" && !isNaN(SysData.batteryCapacity)) ? Math.round(SysData.batteryCapacity) : 100) + "%"
                font.family: ThemeBackend.sfProFont
                font.pixelSize: screenRoot.s(12)
                font.weight: Font.Medium
                color: Qt.rgba(1, 1, 1, 0.90)
            }

            Row {
                spacing: 1
                Rectangle {
                    width: screenRoot.s(20)
                    height: screenRoot.s(10)
                    radius: screenRoot.s(2.5)
                    color: "transparent"
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, 0.72)

                    readonly property bool charging: typeof SysData !== "undefined" && SysData.isCharging
                    readonly property int cap: (typeof SysData !== "undefined" && !isNaN(SysData.batteryCapacity)) ? SysData.batteryCapacity : 100

                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        anchors.margins: 2
                        width: Math.max(2, (parent.width - 4) * (parent.cap / 100))
                        radius: 1
                        color: parent.charging ? "#30d158" : (parent.cap <= 20 ? "#ff453a" : Qt.rgba(1, 1, 1, 0.92))
                    }

                    Text {
                        visible: parent.charging
                        anchors.centerIn: parent
                        text: "󱐋"
                        font.family: ThemeBackend.iconFont
                        font.pixelSize: screenRoot.s(8)
                        color: "#111318"
                    }
                }
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 1.5
                    height: screenRoot.s(4)
                    radius: 0.75
                    color: Qt.rgba(1, 1, 1, 0.72)
                }
            }
        }

        Text {
            text: (typeof Connectivity !== "undefined" && Connectivity.wifiConnected === false) ? "󰤭" : "󰖩"
            font.family: ThemeBackend.iconFont
            font.pixelSize: screenRoot.s(13)
            color: Qt.rgba(1, 1, 1, 0.90)
        }
    }

    // Top-center macOS Date & Liquid Glass Clock
    ColumnLayout {
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.topMargin: screenRoot.s(58)
        spacing: screenRoot.s(2)

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: {
                let d = clockModule.currentTime;
                let loc = I18n.currentLang === "ru" ? Qt.locale("ru_RU") : Qt.locale("en_US");
                let str = d.toLocaleDateString(loc, "dddd, d MMMM");
                return str.charAt(0).toUpperCase() + str.slice(1);
            }
            font.family: ThemeBackend.sfProFont
            font.pixelSize: screenRoot.s(21)
            font.weight: Font.Medium
            font.letterSpacing: 0.2
            color: Qt.rgba(1, 1, 1, 0.92)
        }

        Item {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: clockMask.implicitWidth
            implicitHeight: clockMask.implicitHeight

            WallpaperBlur {
                id: clockGlassBg
                anchors.fill: parent
                screenOverride: screenRoot.surface.screen
                useSnapshot: true
                standalone: true
                surfaceEnabled: true
                blurStrength: 0.75
                rim: 0.9
                visible: false
            }

            Text {
                id: clockMask
                anchors.centerIn: parent
                text: Qt.formatTime(clockModule.currentTime, "HH:mm")
                font.family: ThemeBackend.sfProFont
                font.pixelSize: screenRoot.s(108)
                font.weight: Font.Bold
                font.letterSpacing: -screenRoot.s(2)
                lineHeight: 0.92
                color: "#ffffff"
                visible: false
            }

            MultiEffect {
                anchors.fill: clockMask
                source: clockGlassBg
                maskEnabled: true
                maskSource: clockMask
                maskThresholdMin: 0.3
                maskSpreadAtMin: 0.5
            }

            // Frosted Liquid Glass tint over clock digits
            Text {
                anchors.centerIn: parent
                text: clockMask.text
                font: clockMask.font
                lineHeight: clockMask.lineHeight
                color: Qt.rgba(0.84, 0.96, 1.0, 0.55)
            }
        }
    }
}
