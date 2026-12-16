import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import "../../"
import "../../reusables"
import "../"

Notification {
    id: faceRoot
    styleType: "update"

    fullSummary: model ? (model.summary || "Update Available") : "Update Available"
    fullBody: model && model.body !== "" ? model.body : "A new version of Pizza Shell is available."
    accentColor: "#65778b"
    overrideClick: true

    onCardClicked: {
        var n = delegateWrapper ? delegateWrapper.realNotif : null;
        if (n && n.actions) {
            for (var i = 0; i < n.actions.length; i++) {
                if (n.actions[i].identifier === "default") {
                    n.actions[i].invoke();
                    break;
                }
            }
        }
        Quickshell.execDetached(["bash", Caching.serpantinumDir + "/scripts/settings.sh", "open", "about"]);
        doClose();
    }

    iconArea: [
        Text {
            anchors.centerIn: parent
            text: "󰚰"
            font.family: ThemeBackend.iconFont
            font.pixelSize: faceRoot.iconSize * 0.65
            color: "white"
        }
    ]

    headerArea: [
        Text {
            Layout.fillWidth: true
            horizontalAlignment: I18n.textAlignment
            text: model ? (model.displayName || model.appName || "Pizza Shell Updater") : "Pizza Shell Updater"
            font.family: ThemeBackend.sfProFont
            font.weight: Font.Bold
            font.pixelSize: s(11)
            color: faceRoot.bodyText
            elide: Text.ElideRight
        }
    ]
}
