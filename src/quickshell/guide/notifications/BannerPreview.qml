import QtQuick
import "../../"

// Render the same face and model as NotificationPopups without a live delegate
// (no timer, actions, dismissals or sound).
Item {
    id: preview
    required property var tab
    readonly property var popups: NotificationManager.activePopupsModel
    readonly property var current: {
        if (!visible || !tab.isCurrent) return null;
        for (let i = 0; i < popups.count; ++i) {
            const message = popups.get(i);
            if (!tab.dnd || message.urgency === 2) return message;
        }
        return null;
    }
    readonly property var message: current || ({
        appName: "Pizza Shell",
        summary: I18n.t("guide.notifications.test"),
        body: I18n.t("guide.notifications.test_desc"),
        urgency: 2,
        timestamp: Date.now(),
        read: true
    })
    readonly property real factor: Math.min(1, width / face.width, height / Math.max(1, face.height))

    Loader {
        id: face
        anchors.centerIn: parent
        width: preview.tab.rootObj.s(350)
        enabled: false
        active: preview.visible && preview.tab.isCurrent
        scale: preview.factor
        source: NotificationManager.resolveType(preview.message, "../../notifications/types/").componentUrl
        onLoaded: {
            item.root = preview.tab.rootObj;
            item.model = Qt.binding(() => preview.message);
        }
    }
}
