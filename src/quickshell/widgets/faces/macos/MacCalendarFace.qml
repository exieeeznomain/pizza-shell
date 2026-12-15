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
    property real maxWidth: 500
    property real maxHeight: 500
    property real minAspect: 0.8
    property real maxAspect: 1.3
    property bool isRound: false

    readonly property real cardRadius: Math.min(28, Math.min(width, height) * 0.14)
    readonly property date today: new Date()
    readonly property int todayDate: today.getDate()
    readonly property string monthName: Qt.formatDate(today, "MMMM").toUpperCase()
    readonly property var dayNames: I18n.currentLang === "ru" ? ["П", "В", "С", "Ч", "П", "С", "В"] : ["M", "T", "W", "T", "F", "S", "S"]
    readonly property var daysModel: {
        let y = today.getFullYear();
        let m = today.getMonth();
        let first = (new Date(y, m, 1).getDay() + 6) % 7;
        let total = new Date(y, m + 1, 0).getDate();
        let arr = [];
        for (let i = 0; i < first; i++) arr.push(0);
        for (let d = 1; d <= total; d++) arr.push(d);
        return arr;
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
            anchors.margins: Math.max(12, Math.min(width, height) * 0.08)
            spacing: 4

            Text {
                text: root.monthName
                font.family: ThemeBackend.fontFamily
                font.weight: Font.Bold
                font.pixelSize: Math.max(10, root.height * 0.065)
                color: ThemeBackend.red
            }

            GridLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                columns: 7
                columnSpacing: 0
                rowSpacing: 2

                Repeater {
                    model: root.dayNames
                    Text {
                        required property string modelData
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData
                        font.family: ThemeBackend.fontFamily
                        font.weight: Font.DemiBold
                        font.pixelSize: Math.max(8, root.height * 0.048)
                        color: ThemeBackend.subtext0
                        opacity: 0.7
                    }
                }

                Repeater {
                    model: root.daysModel
                    Item {
                        required property int modelData
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        Rectangle {
                            visible: parent.modelData === root.todayDate
                            anchors.centerIn: parent
                            width: Math.min(parent.width, parent.height) * 0.85
                            height: width
                            radius: width / 2
                            color: ThemeBackend.red
                        }

                        Text {
                            visible: parent.modelData > 0
                            anchors.centerIn: parent
                            text: parent.modelData
                            font.family: ThemeBackend.fontFamily
                            font.weight: Font.Medium
                            font.pixelSize: Math.max(9, root.height * 0.055)
                            color: parent.modelData === root.todayDate ? "#ffffff" : ThemeBackend.text
                        }
                    }
                }
            }
        }
    }
}
