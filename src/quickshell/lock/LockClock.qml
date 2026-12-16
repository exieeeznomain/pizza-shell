import QtQuick
import QtQuick.Layouts
import "../"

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

    // Top-right macOS lock status bar (keyboard layout, battery, Wi-Fi)
    RowLayout {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: screenRoot.s(10)
        anchors.rightMargin: screenRoot.s(18)
        spacing: screenRoot.s(12)

        Text {
            visible: text !== ""
            text: {
                if (typeof KeyboardLayout !== "undefined" && KeyboardLayout.currentLayout) {
                    let s = String(KeyboardLayout.currentLayout);
                    if (s.toLowerCase().indexOf("ru") >= 0) return "RU";
                    if (s.toLowerCase().indexOf("us") >= 0 || s.toLowerCase().indexOf("en") >= 0) return "U.S.";
                    return s.slice(0, 4).toUpperCase();
                }
                return "";
            }
            font.family: ThemeBackend.sfProFont
            font.pixelSize: screenRoot.s(12)
            font.weight: Font.DemiBold
            color: Qt.rgba(1, 1, 1, 0.92)
            style: Text.Outline
            styleColor: Qt.rgba(0, 0, 0, 0.25)
        }

        RowLayout {
            visible: typeof BatteryInfo !== "undefined" && BatteryInfo.hasBattery
            spacing: screenRoot.s(4)
            Text {
                text: (typeof BatteryInfo !== "undefined" ? Math.round(BatteryInfo.percentage) : 100) + "%"
                font.family: ThemeBackend.sfProFont
                font.pixelSize: screenRoot.s(12)
                font.weight: Font.Medium
                color: Qt.rgba(1, 1, 1, 0.92)
                style: Text.Outline
                styleColor: Qt.rgba(0, 0, 0, 0.25)
            }
            Text {
                text: (typeof BatteryInfo !== "undefined" && BatteryInfo.isCharging) ? "󰂄" : "󰁹"
                font.family: ThemeBackend.iconFont
                font.pixelSize: screenRoot.s(15)
                color: Qt.rgba(1, 1, 1, 0.92)
            }
        }

        Text {
            visible: typeof Connectivity !== "undefined"
            text: (typeof Connectivity !== "undefined" && Connectivity.wifiConnected) ? "󰤨" : "󰤭"
            font.family: ThemeBackend.iconFont
            font.pixelSize: screenRoot.s(15)
            color: Qt.rgba(1, 1, 1, 0.92)
        }
    }

    // Top-center macOS Date & Giant Clock
    ColumnLayout {
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.topMargin: screenRoot.s(62)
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
            font.pixelSize: screenRoot.s(22)
            font.weight: Font.DemiBold
            color: Qt.rgba(1, 1, 1, 0.90)
            style: Text.Raised
            styleColor: Qt.rgba(0, 0, 0, 0.22)
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: Qt.formatTime(clockModule.currentTime, "H:mm")
            font.family: ThemeBackend.sfProFont
            font.pixelSize: screenRoot.s(106)
            font.weight: Font.Bold
            font.letterSpacing: -screenRoot.s(2)
            lineHeight: 0.92
            color: Qt.rgba(1, 1, 1, 0.86)
            style: Text.Raised
            styleColor: Qt.rgba(0, 0, 0, 0.18)
        }
    }
}
