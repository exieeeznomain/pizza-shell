import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import "../../"
import "../../reusables"
import "../"

Notification {
    id: faceRoot
    styleType: "default"

    fullSummary: model ? (model.summary || I18n.t("network.tabs.bluetooth", "Bluetooth")) : I18n.t("network.tabs.bluetooth", "Bluetooth")
    fullBody: model ? (model.body || "") : ""
    accentColor: "#007aff"
    expanded: true
    overrideClick: true

    onCardClicked: {
        if (!expanded) expanded = true;
    }

    iconArea: [
        Text {
            anchors.centerIn: parent
            text: "󰂯"
            font.family: ThemeBackend.iconFont
            font.pixelSize: faceRoot.iconSize * 0.65
            color: "white"
        }
    ]

    headerArea: [
        Text {
            Layout.fillWidth: true
            horizontalAlignment: I18n.textAlignment
            text: I18n.t("network.tabs.bluetooth", "Bluetooth")
            font.family: ThemeBackend.sfProFont
            font.weight: Font.Bold
            font.pixelSize: s(11)
            color: faceRoot.bodyText
            elide: Text.ElideRight
        }
    ]
}
