import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import "../../"
import "../../reusables"
import "../"

Notification {
    id: faceRoot

    fullSummary: model ? (model.summary || I18n.t("notifications.types.default.fallback_summary")) : ""
    fullBody: model ? (model.body || "") : ""

    iconBoxVisible: !notifIcon.visible
    iconFullBleed: notifIcon.visible
    iconArea: [
        Image {
            id: notifIcon
            anchors.fill: parent
            source: AppMatcher.iconSource(model ? (model.icon || model.iconPath || "") : "")
            sourceSize: Qt.size(64, 64)
            fillMode: Image.PreserveAspectFit
            visible: status === Image.Ready && !AppMatcher.iconMissing(source)
        },
        Text {
            anchors.centerIn: parent
            visible: !notifIcon.visible
            text: "󰂚"
            font.family: ThemeBackend.iconFont
            font.pixelSize: faceRoot.iconSize * 0.6
            color: "white"
        }
    ]

    headerArea: [
        Text {
            Layout.fillWidth: true
            horizontalAlignment: I18n.textAlignment
            text: model ? (model.displayName || model.appName || "System") : "System"
            font.family: ThemeBackend.sfProFont
            font.weight: Font.Bold
            font.pixelSize: s(11)
            color: faceRoot.bodyText
            elide: Text.ElideRight
        }
    ]
}
