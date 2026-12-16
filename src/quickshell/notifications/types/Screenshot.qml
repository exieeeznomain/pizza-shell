import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import "../../"
import "../../reusables"
import "../"

Notification {
    id: faceRoot
    styleType: "screenshot"

    fullSummary: model ? (model.summary || I18n.t("notifications.types.screenshot.fallback_summary")) : ""
    fullBody: model && model.body !== "" ? model.body : I18n.t("notifications.types.screenshot.click_to_open")
    accentColor: "#7958d9"
    iconFullBleed: true
    overrideClick: true

    readonly property string imageSource: {
        let p = getImagePath();
        if (!p || p === "") return "";
        if (p.startsWith("file://") || p.startsWith("http://") || p.startsWith("https://") || p.startsWith("image://")) return p;
        if (p.startsWith("/")) return "file://" + p;
        return "image://icon/" + p;
    }

    function getImagePath() {
        var n = (model && model.notif) ? model.notif : (delegateWrapper ? delegateWrapper.realNotif : null);
        var p = "";
        if (n) {
            if (n.image) p = n.image.toString();
            else if (n.imagePath) p = n.imagePath;
            else if (n.appIcon) p = n.appIcon;
        }
        if (!p && model) {
            p = model.imagePath || model.image || model.iconPath || model.icon || "";
            if (typeof p === "object" && p && p.toString) p = p.toString();
        }
        return p ? p.toString() : "";
    }

    onCardClicked: {
        let p = getImagePath();
        var n = delegateWrapper ? delegateWrapper.realNotif : null;
        var folderAction = null;
        if (n && n.actions) {
            for (var a = 0; a < n.actions.length; a++) {
                if (String(n.actions[a].identifier).startsWith("open-folder:")) {
                    folderAction = n.actions[a];
                    break;
                }
            }
        }
        if (folderAction) {
            NotificationManager.invokeAction(n, folderAction.identifier);
        } else if (p !== "" && (p.startsWith("/") || p.startsWith("file://"))) {
            let filePath = p.startsWith("file://") ? p.replace("file://", "") : p;
            let folderPath = filePath.substring(0, filePath.lastIndexOf('/'));
            AppMatcher.execDetached(["xdg-open", folderPath]);
        } else {
            if (n && n.actions) {
                for (var i = 0; i < n.actions.length; i++) {
                    if (n.actions[i].identifier === "default") {
                        n.actions[i].invoke();
                        break;
                    }
                }
            }
        }
        doClose();
    }

    iconArea: [
        BoundedImage {
            id: thumbnail
            anchors.fill: parent
            source: faceRoot.imageSource
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        },
        Text {
            visible: thumbnail.status !== Image.Ready
            anchors.centerIn: parent
            text: "󰄀"
            font.family: ThemeBackend.iconFont
            font.pixelSize: faceRoot.iconSize * 0.6
            color: "white"
        }
    ]

    headerArea: [
        Text {
            Layout.fillWidth: true
            horizontalAlignment: I18n.textAlignment
            text: model ? (model.displayName || model.appName || I18n.t("notifications.types.screenshot.badge")) : I18n.t("notifications.types.screenshot.badge")
            font.family: ThemeBackend.sfProFont
            font.weight: Font.Bold
            font.pixelSize: s(11)
            color: faceRoot.bodyText
            elide: Text.ElideRight
        }
    ]
}
