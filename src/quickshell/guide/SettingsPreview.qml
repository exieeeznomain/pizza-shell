import QtQuick
import QtQuick.Layouts
import "../"
import "notifications"

// Preview the notification position on the current wallpaper.
Rectangle {
    id: desktop
    required property var tab
    readonly property var ui: tab.rootObj
    Layout.fillWidth: true
    Layout.preferredHeight: ui.s(174)
    radius: ui.s(11)
    gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0; color: "#413da3" }
        GradientStop { position: 0.52; color: "#7860de" }
        GradientStop { position: 1; color: "#ef877e" }
    }

    Image {
        anchors.fill: parent
        anchors.margins: ui.s(6)
        readonly property string path: Wallpaper.getWallpaperPath("")
        source: /\.(png|jpe?g|webp|avif)$/i.test(path) ? "file://" + path : ""
        sourceSize.width: 960
        asynchronous: true
        fillMode: Image.PreserveAspectCrop
        clip: true
    }

    BannerPreview {
        tab: desktop.tab
        width: Math.min(desktop.ui.s(350), desktop.width - desktop.ui.s(24))
        height: desktop.ui.s(96)
        readonly property string position: tab.position
        readonly property real h: position === "custom" ? tab.horizontalPosition / 100
            : position.includes("center") ? 0.5 : position.includes("left") ? 0 : 1
        readonly property real v: position === "custom" ? tab.verticalPosition / 100
            : position.includes("top") ? 0 : 1
        x: desktop.ui.s(12) + (desktop.width - width - desktop.ui.s(24)) * h
        y: desktop.ui.s(8) + (desktop.height - height - desktop.ui.s(16)) * v
        Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        Behavior on y { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
    }
}
