import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../reusables"
import "../singletons/widgetcontrols"
import "../"

PopoutMenuWindow {
    id: desktopMenuWindow

    screen: DesktopMenuController.screen
    WlrLayershell.namespace: "desktopmenu"
    WlrLayershell.layer: WlrLayer.Overlay
    focusable: desktopMenuWindow.isVisible

    menuOpen: DesktopMenuController.isVisible
    anchorX: DesktopMenuController.targetX
    anchorY: DesktopMenuController.targetY
    menuX: clampedX
    menuY: clampedY
    menuWidth: s(224)
    menuHeight: menuCard.implicitHeight
    closeDuration: 75

    readonly property bool isVisible: DesktopMenuController.isVisible
    readonly property bool isWidgetMode: DesktopMenuController.mode === "widget"
    readonly property bool isDark: !ThemeBackend.isLight
    readonly property bool isRu: I18n.currentLang === "ru"
    readonly property real targetX: DesktopMenuController.targetX
    readonly property real targetY: DesktopMenuController.targetY

    onMenuOpenChanged: {
        if (menuOpen) rootContainerItem.forceActiveFocus();
    }

    Component.onCompleted: {
        if (menuOpen) Qt.callLater(() => rootContainerItem.forceActiveFocus());
    }

    Connections {
        target: DesktopMenuController
        function onMenuTriggered() {
            rootContainerItem.forceActiveFocus();
            desktopMenuWindow.restartOpenAnim();
        }
    }

    Connections {
        target: desktopMenuWindow.rootContainerItem
        function onActiveFocusChanged() {
            if (!desktopMenuWindow.rootContainerItem.activeFocus && desktopMenuWindow.isVisible && desktopMenuWindow.animProgress > 0.5) {
                DesktopMenuController.hide();
            }
        }
    }

    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        enabled: desktopMenuWindow.isVisible
        onActivated: DesktopMenuController.hide()
    }

    property real menuOffset: s(4)
    readonly property var dockInfo: SurfaceRegistry.dockAvoidance(desktopMenuWindow.screen)
    readonly property real dockLeft: (dockInfo.enabled && !dockInfo.autohide && dockInfo.position === "left") ? dockInfo.thickness : 0
    readonly property real dockRight: (dockInfo.enabled && !dockInfo.autohide && dockInfo.position === "right") ? dockInfo.thickness : 0
    readonly property real dockTop: (dockInfo.enabled && !dockInfo.autohide && dockInfo.position === "top") ? dockInfo.thickness : 0
    readonly property real dockBottom: (dockInfo.enabled && !dockInfo.autohide && dockInfo.position === "bottom") ? dockInfo.thickness : 0

    readonly property real clampedX: {
        let w = menuWidth;
        let margin = s(8);
        let maxRight = desktopMenuWindow.width - margin - dockRight;
        let minLeft = margin + dockLeft;
        let off = (targetX + w > maxRight) ? -menuOffset : menuOffset;
        if (targetX + w > maxRight) return Math.max(minLeft, targetX - w + off);
        return Math.max(minLeft, Math.min(maxRight - w, targetX + off));
    }

    readonly property real clampedY: {
        let h = menuHeight;
        let margin = s(8);
        let maxBottom = desktopMenuWindow.height - margin - dockBottom;
        let minTop = margin + dockTop;
        let off = (targetY + h > maxBottom) ? -menuOffset : menuOffset;
        if (targetY + h > maxBottom) return Math.max(minTop, targetY - h + off);
        return Math.max(minTop, Math.min(maxBottom - h, targetY + off));
    }

    function shuffleWallpaper() {
        let scr = desktopMenuWindow.screen || DesktopMenuController.screen;
        let scrName = (scr && scr.name) ? scr.name : "all";
        if (typeof Wallpaper.setRandomWallpaper === "function") {
            Wallpaper.setRandomWallpaper(scrName, "fade");
        }
    }

    // Unified macOS Tahoe 26 Liquid Glass Context Menu
    Rectangle {
        id: menuCard
        width: desktopMenuWindow.menuWidth
        implicitHeight: contentCol.implicitHeight + s(12)
        radius: s(14)
        color: desktopMenuWindow.isDark ? Qt.rgba(0.08, 0.09, 0.11, 0.44) : Qt.rgba(0.96, 0.97, 0.99, 0.48)
        border.width: 1
        border.color: desktopMenuWindow.isDark ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(0, 0, 0, 0.12)

        WallpaperBlur {
            z: -1
            anchors.fill: parent
            alwaysOn: true
            surfaceEnabled: desktopMenuWindow.isVisible
            radius: parent.radius
        }

        ColumnLayout {
            id: contentCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: s(6)
            spacing: s(2)

            Repeater {
                model: desktopMenuWindow.isWidgetMode
                    ? [
                        { id: "edit_widgets", label: desktopMenuWindow.isRu ? "Редактировать виджеты..." : "Edit Widgets...", icon: "󰕮" },
                        { id: "wallpapers", label: desktopMenuWindow.isRu ? "Сменить обои..." : "Change Wallpaper...", icon: "󰸉" },
                        { sep: true },
                        { id: "settings", label: desktopMenuWindow.isRu ? "Настройки виджетов..." : "Widget Settings...", icon: "󰒓" }
                    ]
                    : [
                        { id: "wallpapers", label: desktopMenuWindow.isRu ? "Сменить обои..." : "Change Wallpaper...", icon: "󰸉" },
                        { id: "random_wall", label: desktopMenuWindow.isRu ? "Случайные обои" : "Random Wallpaper", icon: "󰒟" },
                        { id: "edit_widgets", label: desktopMenuWindow.isRu ? "Редактировать виджеты..." : "Edit Widgets...", icon: "󰕮" },
                        { sep: true },
                        { id: "theme_mode", label: desktopMenuWindow.isDark ? (desktopMenuWindow.isRu ? "Светлая тема" : "Light Mode") : (desktopMenuWindow.isRu ? "Тёмная тема" : "Dark Mode"), icon: "󰔎" },
                        { id: "terminal", label: desktopMenuWindow.isRu ? "Новый терминал" : "New Terminal", icon: "󰆍" },
                        { sep: true },
                        { id: "settings", label: desktopMenuWindow.isRu ? "Системные настройки..." : "System Settings...", icon: "󰒓" }
                    ]

                delegate: Item {
                    required property var modelData
                    Layout.fillWidth: true
                    height: modelData.sep ? s(9) : s(30)

                    Rectangle {
                        visible: Boolean(modelData.sep)
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: s(8)
                        anchors.rightMargin: s(8)
                        height: 1
                        color: desktopMenuWindow.isDark ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(0, 0, 0, 0.10)
                    }

                    Rectangle {
                        visible: !modelData.sep
                        anchors.fill: parent
                        radius: s(8)
                        color: itemMa.containsMouse ? ThemeBackend.mauve : "transparent"

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: s(10)
                            anchors.rightMargin: s(10)
                            spacing: s(8)

                            Text {
                                text: modelData.icon || ""
                                font.family: ThemeBackend.iconFont
                                font.pixelSize: s(14)
                                color: itemMa.containsMouse ? ThemeBackend.crust : ThemeBackend.text
                            }

                            Text {
                                Layout.fillWidth: true
                                text: modelData.label || ""
                                font.family: ThemeBackend.fontFamily
                                font.weight: Font.Medium
                                font.pixelSize: s(12)
                                color: itemMa.containsMouse ? ThemeBackend.crust : ThemeBackend.text
                                elide: Text.ElideRight
                            }
                        }

                        MouseArea {
                            id: itemMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const mon = (DesktopMenuController.screen && DesktopMenuController.screen.name) ? DesktopMenuController.screen.name : "";
                                DesktopMenuController.hide();
                                const id = modelData.id;
                                if (id === "wallpapers") ShellRouter.toggle("wallpaper");
                                else if (id === "random_wall") desktopMenuWindow.shuffleWallpaper();
                                else if (id === "edit_widgets") WidgetSync.toggleRedactor(mon, "");
                                else if (id === "theme_mode") Config.set("color_mode", desktopMenuWindow.isDark ? "light" : "dark");
                                else if (id === "terminal") Quickshell.execDetached(["sh", "-c", "command -v ghostty >/dev/null && ghostty || command -v kitty >/dev/null && kitty || alacritty"]);
                                else if (id === "settings") ShellRouter.toggle("settings");
                            }
                        }
                    }
                }
            }
        }
    }
}
