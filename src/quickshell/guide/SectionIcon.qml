import QtQuick
import "../"

Item {
    id: icon
    required property string section
    property bool tile: true
    property color ink: ThemeBackend.text
    implicitWidth: 24
    implicitHeight: implicitWidth

    // Symbol offsets in the bundled SF Pro Display Regular private-use range.
    readonly property int symbolCode: {
        switch (section) {
        case "welcome": return 927;
        case "general_main":
        case "general": return 2251;
        case "general_weather": return 428;
        case "display_general":
        case "display": return 946;
        case "display_lockscreen": return 929;
        case "theme_appearance":
        case "theme": return 2;
        case "theme_apps": return 503;
        case "bar": return 3338;
        case "dock": return 946;
        case "notifications_main":
        case "notifications": return 730;
        case "notifications_styles": return 1808;
        case "screenshot": return 799;
        case "wellbeing": return 1416;
        default: return 373;
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: icon.tile
        radius: width * 0.25
        color: Qt.alpha(ThemeBackend.text, 0.07)
    }
    Text {
        anchors.centerIn: parent
        text: String.fromCodePoint(0x100000 + icon.symbolCode)
        font.family: ThemeBackend.sfProFont
        font.pixelSize: Math.round(icon.width * (icon.tile ? 0.56 : 0.76))
        color: icon.tile ? ThemeBackend.text : icon.ink
    }
}
