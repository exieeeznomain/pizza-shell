import QtQuick
import QtQuick.Layouts
import "../"
import "../reusables"

GuideTab {
    id: welcome
    revealed: true

    ColumnLayout {
        anchors.centerIn: parent
        spacing: rootObj.s(5)

        Image {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: Math.min(rootObj.s(156), welcome.height * 0.38, welcome.width * 0.6)
            Layout.preferredHeight: Layout.preferredWidth
            Layout.bottomMargin: rootObj.s(10)
            source: "file://" + Caching.serpantinumDir + "/assets/pizza-logo.png"
            fillMode: Image.PreserveAspectFit
            mipmap: true
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "Pizza Shell"
            font.family: ThemeBackend.sfProFont
            font.weight: Font.Bold
            font.pixelSize: rootObj.s(28)
            color: ThemeBackend.text
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "v0.1 beta"
            font.family: ThemeBackend.sfProFont
            font.pixelSize: rootObj.s(14)
            color: ThemeBackend.subtext1
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: I18n.t("guide.welcome.by_author", { author: "exieeeznomain" })
            font.family: ThemeBackend.sfProFont
            font.pixelSize: rootObj.s(12)
            color: ThemeBackend.subtext0
        }

        ClickButton {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: rootObj.s(16)
            Layout.preferredHeight: rootObj.s(28)
            horizontalPadding: rootObj.s(16)
            cornerRadius: rootObj.s(7)
            buttonText: I18n.t("guide.welcome.about")
            textFontSize: rootObj.s(13)
            accentColor: ThemeBackend.isLight ? "#007aff" : "#0a84ff"
            textColor: "white"
            onTriggered: rootObj.gotoTab("About")
        }
    }
}
