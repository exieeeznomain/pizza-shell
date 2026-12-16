import QtQuick
import "../"

Item {
    id: icon
    required property string section
    property bool tile: true
    property color ink: "white"
    implicitWidth: 24
    implicitHeight: implicitWidth

    // Symbol offsets in the bundled SF Pro Display Regular private-use range.
    readonly property var symbol: {
        switch (section) {
        case "welcome": return [927, "#f07821"];
        case "general_main":
        case "general": return [2251, "#828a97"];
        case "general_weather": return [428, "#039ee7"];
        case "display_general":
        case "display": return [946, "#1478ed"];
        case "display_lockscreen": return [929, "#506683"];
        case "theme_appearance":
        case "theme": return [2, "#5856d6"];
        case "theme_apps": return [503, "#7057cf"];
        case "bar": return [3338, "#008da4"];
        case "notifications_main":
        case "notifications": return [730, "#f03249"];
        case "notifications_styles": return [1808, "#ea354c"];
        case "screenshot": return [799, "#2684dc"];
        case "wellbeing": return [1416, "#9253db"];
        default: return [373, "#727e90"];
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: icon.tile
        radius: width * 0.26
        color: icon.symbol[1]
    }
    Text {
        anchors.centerIn: parent
        text: String.fromCodePoint(0x100000 + icon.symbol[0])
        font.family: ThemeBackend.sfProFont
        font.pixelSize: Math.round(icon.width * (icon.tile ? 0.59 : 0.76))
        color: icon.ink
    }
}
