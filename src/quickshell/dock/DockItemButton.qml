import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import "DockIcons.js" as DockIcons
import Quickshell
import "../"
import "../reusables"

Item {
    id: dockButton
    required property var dockWindow
    required property var dockContainer
    required property var model
    required property int index

    property bool pinned: true
    property bool draggable: pinned

    implicitWidth: dockWindow.s(dockWindow.dockElementSize)
    implicitHeight: dockWindow.s(dockWindow.dockElementSize)
    Layout.preferredWidth: dockWindow.s(dockWindow.dockElementSize)
    Layout.preferredHeight: dockWindow.s(dockWindow.dockElementSize)
    Layout.alignment: Qt.AlignCenter
    z: (dockButton.draggable && (dockButton.isBeingDragged || dockWindow.dragSourceIndex === index)) ? 99999 : Math.round(btnShape.scale * 100)

    property int itemIndex: pinned ? index : (dockWindow.dockAppsModel.count + 1 + index)
    property real popScale: 1.0
    property real flashOpacity: 0.0
    property color btnColor: ThemeBackend.surface0
    property int cornerRadius: Math.round(dockWindow.s(dockWindow.dockElementSize) * 0.28)
    property bool isDropTarget: draggable && dockWindow.dropTargetIndex === index && dockWindow.dragSourceIndex !== index
    property bool isBeingDragged: draggable && btnMa.drag.active
    property int btnSize: dockWindow.s(dockWindow.dockElementSize)

    readonly property var runningInfo: dockWindow.getRunningInfoForApp(model.desktop_id)
    readonly property bool isAppRunning: runningInfo !== null && runningInfo.hasWindows
    readonly property bool isAppHere: runningInfo !== null && runningInfo.count > 0
    readonly property bool isAppFocused: runningInfo !== null && runningInfo.isFocused
    readonly property int appWindowCount: runningInfo !== null ? runningInfo.count : 0
    readonly property bool isOnlyElsewhere: runningInfo !== null && runningInfo.count === 0 && runningInfo.elsewhere.length > 0

    readonly property bool canHoverScale: !dockWindow.editMode && dockWindow.dragSourceIndex === -1 && !isBeingDragged
    readonly property real maxHoverScale: dockWindow.dockHoverScaleMultiplier
    readonly property real hoverScaleDelta: Math.max(0.0, maxHoverScale - 1.0)

    function trackPointer(mx, my) {
        if (!canHoverScale) return;
        const point = btnMa.mapToItem(dockButton, mx, my);
        const offset = ((dockWindow.isVertical ? point.y : point.x) - btnSize / 2) / dockContainer.itemStep;
        dockContainer.hoverPosition = itemIndex + Math.max(-0.5, Math.min(0.5, offset));
    }

    property real baseHoverScale: {
        if (!canHoverScale || dockContainer.hoveredItemIndex < 0) return 1.0;
        if (!dockWindow.dockCascadeScale) return itemIndex === dockContainer.hoveredItemIndex ? maxHoverScale : 1;
        const distance = Math.min(1, Math.abs(itemIndex - dockContainer.hoverPosition) / 2.45);
        return 1 + hoverScaleDelta * (1 + Math.cos(Math.PI * distance)) / 2;
    }

    property real targetScale: {
        let s = baseHoverScale;
        if (btnMa.pressed && canHoverScale) {
            return s > 1.0 ? (s * 1.04) : 1.06;
        }
        return s;
    }

    property real animSpread: {
        if (!canHoverScale || dockContainer.hoveredItemIndex < 0) return 0.0;
        let diff = itemIndex - (dockWindow.dockCascadeScale ? dockContainer.hoverPosition : dockContainer.hoveredItemIndex);
        if (diff === 0) return 0.0;
        let sign = diff > 0 ? 1.0 : -1.0;
        let d = Math.abs(diff);
        let maxAllowedShift = Math.min(dockWindow.s(10), dockButton.btnSize * hoverScaleDelta * 0.65);
        if (dockWindow.dockCascadeScale) {
            let shift = Math.min(1, d / 1.6) * Math.min(btnSize * hoverScaleDelta * 0.98, dockWindow.s(28));
            return sign * shift;
        } else {
            return (d === 1) ? (sign * maxAllowedShift * 0.45) : 0.0;
        }
    }

    property real animLift: {
        if (!canHoverScale || targetScale <= 1.0) return 0.0;
        let liftProgress = (targetScale - 1.0) / Math.max(0.01, maxHoverScale - 1.0);
        return dockWindow.s(5) * Math.min(1.0, Math.max(0.0, liftProgress));
    }

    property real targetOffsetX: {
        if (dockWindow.isVertical) {
            if (dockWindow.dockPosition === "left") return animLift;
            if (dockWindow.dockPosition === "right") return -animLift;
            return 0.0;
        }
        return animSpread;
    }

    property real targetOffsetY: {
        if (dockWindow.isVertical) return animSpread;
        if (dockWindow.dockPosition === "bottom") return -animLift;
        if (dockWindow.dockPosition === "top") return animLift;
        return 0.0;
    }

    property real currentOffsetX: isBeingDragged ? 0 : targetOffsetX
    property real currentOffsetY: isBeingDragged ? 0 : targetOffsetY

    Behavior on currentOffsetX {
        enabled: dockWindow.initialized && !dockWindow.positionChanging
        NumberAnimation { duration: 155; easing.type: Easing.OutCubic }
    }
    Behavior on currentOffsetY {
        enabled: dockWindow.initialized && !dockWindow.positionChanging
        NumberAnimation { duration: 155; easing.type: Easing.OutCubic }
    }

    Timer {
        id: labelDelay
        interval: 340
        readonly property bool wanted: btnMa.containsMouse && !btnMa.pressed && dockButton.canHoverScale
            && dockContainer.hoveredItemIndex === dockButton.itemIndex && !DockAppMenuController.isVisible
            && Config.peekSetting("dock.showLabels", true) !== false
        running: wanted
        onTriggered: labelLoader.active = true
        onWantedChanged: if (!wanted) labelLoader.active = false
    }
    LazyLoader {
        id: labelLoader
        PopupWindow {
            anchor.window: dockButton.dockWindow
            readonly property point center: dockButton.mapToItem(null, dockButton.width/2, dockButton.height/2)
            readonly property real gap: dockButton.btnSize * dockButton.maxHoverScale/2 + 15
            readonly property string edge: dockButton.dockWindow.dockPosition
            anchor.rect.x: Math.round(center.x - (edge === "right" ? gap+implicitWidth : edge === "left" ? -gap : implicitWidth/2))
            anchor.rect.y: Math.round(center.y - (edge === "bottom" ? gap+implicitHeight : edge === "top" ? -gap : implicitHeight/2))
            implicitWidth: Math.min(240, caption.implicitWidth + 24)
            implicitHeight: 32
            visible: true
            color: "transparent"
            Rectangle {
                anchors.fill: parent
                radius: 10
                color: ThemeBackend.isLight ? "#f2fafafa" : "#f2303035"
                Text {
                    id: caption
                    anchors.centerIn: parent
                    width: Math.min(216, implicitWidth)
                    text: dockButton.model.name || dockButton.model.desktop_id
                    font.family: ThemeBackend.sfProFont
                    font.pixelSize: 13
                    color: ThemeBackend.text
                    elide: Text.ElideRight
                }
            }
        }
    }

    function openAppMenu(mode) {
        if (typeof DockAppMenuController === "undefined") return;
        let pt = dockButton.mapToItem(null, 0, 0);
        let origin = SurfaceRegistry.windowOrigin(dockWindow, dockWindow.screen);
        let globX = origin.x + pt.x + (dockButton.width / 2);
        let globY = origin.y + pt.y + (dockButton.height / 2);
        let info = dockWindow.getRunningInfoForApp(model.desktop_id);
        let winList = [];
        if (info) {
            if (info.here) winList = winList.concat(info.here);
            if (info.elsewhere) winList = winList.concat(info.elsewhere);
        }
        let fn = mode === "show" ? DockAppMenuController.show : DockAppMenuController.toggle;
        fn(
            dockWindow.screen,
            globX,
            globY,
            dockWindow.dockPosition,
            model.desktop_id,
            model.name || (info ? info.appId : ""),
            model.icon || "",
            dockButton.pinned,
            winList,
            dockButton.width
        );
    }

    Rectangle {
        anchors.fill: parent
        visible: dockButton.isBeingDragged
        radius: dockButton.cornerRadius
        color: Qt.alpha(ThemeBackend.mauve, 0.18)
    }

    Rectangle {
        id: dropIndicator
        anchors.fill: parent
        anchors.margins: -dockWindow.s(3)
        radius: dockButton.cornerRadius + dockWindow.s(3)
        color: Qt.alpha(ThemeBackend.mauve, 0.35)
        visible: opacity > 0
        opacity: dockButton.isDropTarget ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: 150 } }
    }

    Item {
        id: floatWrapper
        anchors.fill: !dockButton.isBeingDragged ? parent : undefined
        width: dockButton.btnSize
        height: dockButton.btnSize
        z: dockButton.isBeingDragged ? 999999 : 1

        transform: Translate {
            id: buttonTransform
            x: dockButton.currentOffsetX
            y: dockButton.currentOffsetY
        }

        Drag.active: dockButton.isBeingDragged
        Drag.source: dockButton
        Drag.hotSpot.x: width / 2
        Drag.hotSpot.y: height / 2

        states: [
            State {
                when: dockButton.isBeingDragged
                ParentChange { target: floatWrapper; parent: dockWindow.dragOverlay }
                PropertyChanges {
                    target: floatWrapper
                    width: dockButton.btnSize
                    height: dockButton.btnSize
                    scale: 1.15
                    opacity: 0.92
                    z: 999999
                }
            }
        ]

        Rectangle {
            id: btnShape
            anchors.fill: parent
            radius: dockButton.cornerRadius
            clip: true
            color: (dockWindow.dockIconsOnly || dockWindow.dockFloating || dockBtnGlass.active) ? "transparent" : Qt.alpha(btnMa.pressed ? Qt.darker(dockButton.btnColor, 1.12) : (btnMa.containsMouse ? Qt.lighter(dockButton.btnColor, 1.12) : dockButton.btnColor), ThemeBackend.elementOpacity)

            Behavior on color {
                ColorAnimation { duration: 150 }
            }

            GlassFill {
                id: dockBtnGlass
                allowed: !dockWindow.dockIconsOnly && !dockWindow.dockFloating
                anchors.fill: parent
                radius: parent.radius
                tintColor: dockButton.btnColor
                tintAmount: 0.3
                press: btnMa.pressed ? 1 : Math.max(btnMa.containsMouse ? 0.3 : 0, 0.3 * Math.max(0, Math.min(1, (dockButton.baseHoverScale - 1.0) / Math.max(0.01, dockButton.hoverScaleDelta))))
                Behavior on press { NumberAnimation { duration: 155; easing.type: Easing.OutCubic } }
            }

            transformOrigin: Item.Center

            scale: dockButton.targetScale * dockButton.popScale
            Behavior on scale {
                NumberAnimation { duration: 155; easing.type: Easing.OutCubic }
            }

            SequentialAnimation {
                id: btnPopAnim
                NumberAnimation { target: dockButton; property: "popScale"; to: 1.1; duration: 110; easing.type: Easing.OutQuad }
                NumberAnimation { target: dockButton; property: "popScale"; to: 1.0; duration: 400; easing.type: Easing.OutQuint }
            }

            Rectangle {
                id: squareIconMask
                anchors.fill: appIcon
                radius: width * 0.23
                antialiasing: true
                visible: false
                layer.enabled: appIcon.layer.enabled
            }

            Image {
                id: appIcon
                readonly property string packIcon: DockIcons.lookup(dockButton.model, Config.peekSetting("dock.iconStyle", "dark"), Config.peekSetting("dock.iconOverrides", {}), Caching, Config.peekSetting("dock.packIcons", {}))
                anchors.fill: parent
                readonly property bool squareArtwork: !packFailed && packIcon.endsWith("/Antigravity.png")
                anchors.margins: packIcon && !squareArtwork ? 0 : Math.round(parent.width * 0.08)
                layer.enabled: squareArtwork
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: squareIconMask
                }
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                smooth: true
                mipmap: true
                sourceSize: {
                    let s = Math.max(1, Math.ceil(dockWindow.s(dockWindow.dockElementSize) * Math.max(1.5, dockButton.maxHoverScale || 1.5) * (Screen.devicePixelRatio || 1)));
                    return packIcon ? Qt.size(s * 2, s * 2) : Qt.size(s, s);
                }
                property bool packFailed: false
                onPackIconChanged: packFailed = false
                visible: status === Image.Ready && !AppMatcher.iconMissing(source)
                source: packIcon && !packFailed ? "file://" + packIcon : AppMatcher.iconSource(dockButton.model.icon || "")
                onStatusChanged: if (status === Image.Error && packIcon) packFailed = true
            }

            Text {
                anchors.centerIn: parent
                visible: !appIcon.visible && appIcon.status !== Image.Loading
                text: model.name ? model.name.charAt(0).toUpperCase() : "?"
                font.family: ThemeBackend.fontFamily
                font.pixelSize: dockWindow.s(Math.round(dockWindow.dockElementSize * 0.42))
                font.weight: Font.Bold
                color: ThemeBackend.text
            }

            Rectangle {
                anchors.fill: parent
                radius: dockButton.cornerRadius
                color: "#ffffff"
                visible: !dockWindow.dockIconsOnly && dockButton.flashOpacity > 0.001
                opacity: dockButton.flashOpacity
            }

            NumberAnimation {
                id: btnFlashAnim
                target: dockButton
                property: "flashOpacity"
                to: 0
                duration: 400
                easing.type: Easing.OutExpo
            }
        }

        Item {
            id: indicatorContainer
            visible: dockWindow.showRunningIndicators && dockButton.isAppRunning && (!dockButton.pinned || !dockWindow.editMode)
            opacity: (visible && dockContainer.revealProgress > 0.1) ? 1.0 : 0.0
            Behavior on opacity {
                NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
            }

            anchors.horizontalCenter: !dockWindow.isVertical ? parent.horizontalCenter : undefined
            anchors.verticalCenter: dockWindow.isVertical ? parent.verticalCenter : undefined

            anchors.bottom: dockWindow.dockPosition === "bottom" ? parent.bottom : undefined
            anchors.top: dockWindow.dockPosition === "top" ? parent.top : undefined
            anchors.left: dockWindow.dockPosition === "left" ? parent.left : undefined
            anchors.right: dockWindow.dockPosition === "right" ? parent.right : undefined

            anchors.bottomMargin: dockWindow.dockPosition === "bottom" ? dockWindow.s(2) : 0
            anchors.topMargin: dockWindow.dockPosition === "top" ? dockWindow.s(2) : 0
            anchors.leftMargin: dockWindow.dockPosition === "left" ? dockWindow.s(2) : 0
            anchors.rightMargin: dockWindow.dockPosition === "right" ? dockWindow.s(2) : 0

            width: dockWindow.isVertical ? dockWindow.s(4) : contentRow.implicitWidth
            height: dockWindow.isVertical ? contentCol.implicitHeight : dockWindow.s(4)

            Rectangle {
                id: elsewhereRing
                border.width: 1
                border.color: Qt.alpha(ThemeBackend.text, 0.8)
                visible: dockButton.isOnlyElsewhere
                anchors.centerIn: parent
                width: dockWindow.s(4)
                height: dockWindow.s(4)
                radius: width / 2
                color: "transparent"
            }

            Rectangle {
                id: singlePill
                visible: !dockButton.isOnlyElsewhere && dockButton.appWindowCount === 1 && dockButton.isAppFocused
                anchors.centerIn: parent
                width: (ThemeBackend.liquidGlass && dockWindow.dockFloating) ? dockWindow.s(4) : (dockWindow.isVertical ? dockWindow.s(3.5) : dockWindow.s(14))
                height: (ThemeBackend.liquidGlass && dockWindow.dockFloating) ? dockWindow.s(4) : (dockWindow.isVertical ? dockWindow.s(14) : dockWindow.s(3.5))
                radius: (ThemeBackend.liquidGlass && dockWindow.dockFloating) ? width / 2 : dockWindow.s(2)
                color: (ThemeBackend.liquidGlass && dockWindow.dockFloating) ? Qt.alpha(ThemeBackend.text, 0.88) : ThemeBackend.mauve

                Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                Behavior on height { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            }

            Row {
                id: contentRow
                visible: !dockButton.isOnlyElsewhere && !singlePill.visible && !dockWindow.isVertical
                anchors.centerIn: parent
                spacing: dockWindow.s(2.5)

                Repeater {
                    model: Math.min(3, Math.max(1, dockButton.appWindowCount))
                    delegate: Rectangle {
                        width: dockWindow.s(3.5)
                        height: dockWindow.s(3.5)
                        radius: width / 2
                        color: (index === 0 && dockButton.isAppFocused) ? ThemeBackend.mauve : (index === 0 ? ThemeBackend.subtext0 : ThemeBackend.surface2)
                    }
                }
            }

            Column {
                id: contentCol
                visible: !dockButton.isOnlyElsewhere && !singlePill.visible && dockWindow.isVertical
                anchors.centerIn: parent
                spacing: dockWindow.s(2.5)

                Repeater {
                    model: Math.min(3, Math.max(1, dockButton.appWindowCount))
                    delegate: Rectangle {
                        width: dockWindow.s(3.5)
                        height: dockWindow.s(3.5)
                        radius: width / 2
                        color: (index === 0 && dockButton.isAppFocused) ? ThemeBackend.mauve : (index === 0 ? ThemeBackend.subtext0 : ThemeBackend.surface2)
                    }
                }
            }
        }

        MouseArea {
            id: btnMa
            anchors.fill: parent
            anchors.margins: -Math.max(dockContainer.itemSpacing / 2, (btnShape.scale - 1.0) * dockButton.btnSize / 2)
            hoverEnabled: true
            cursorShape: (dockButton.draggable && (dockWindow.editMode || inDragHold))
                ? (drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor)
                : Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton

            property bool inDragHold: false

            pressAndHoldInterval: 350

            drag.target: dockButton.draggable ? floatWrapper : null
            drag.axis: Drag.XAndYAxis
            drag.threshold: (dockButton.draggable && (dockWindow.editMode || inDragHold)) ? 5 : 99999

            onEntered: {
                dockContainer.cancelHoverReset();
                if (dockButton.canHoverScale) {
                    dockContainer.hoveredItemIndex = dockButton.itemIndex;
                    dockButton.trackPointer(mouseX, mouseY);
                }
            }

            onExited: {
                if (dockContainer.hoveredItemIndex === dockButton.itemIndex) {
                    dockContainer.checkHoverReset();
                }
            }

            onPressed: function(mouse) {
                if (!dockButton.draggable || mouse.button !== Qt.LeftButton) return;
                inDragHold = false;
                if (dockWindow.editMode) {
                    dockWindow.dragSourceIndex = dockButton.itemIndex;
                    dockWindow.dropTargetIndex = dockButton.itemIndex;
                    if (typeof Sounds !== "undefined") {
                        Sounds.playSfx("guide/barconfig/out.wav");
                    }
                }
            }

            onPressAndHold: {
                if (!dockButton.draggable) return;
                inDragHold = true;
                if (!dockWindow.editMode) {
                    dockWindow.setEditMode(true);
                }
                dockWindow.dragSourceIndex = dockButton.itemIndex;
                dockWindow.dropTargetIndex = dockButton.itemIndex;
                if (typeof Sounds !== "undefined") {
                    Sounds.playSfx("guide/barconfig/out.wav");
                }
            }

            onPositionChanged: function(mouse) {
                if (containsMouse && !pressed) dockButton.trackPointer(mouse.x, mouse.y);
                if (dockButton.draggable && (dockWindow.editMode || inDragHold) && drag.active) {
                    let pt = mapToItem(dockContainer, mouse.x, mouse.y);
                    dockWindow.dropTargetIndex = dockContainer.calculateDropIndex(pt.x, pt.y);
                }
            }

            onReleased: {
                if (!dockButton.draggable) return;
                let wasHold = inDragHold;
                inDragHold = false;
                if (dockWindow.editMode || wasHold) {
                    let wasDragging = drag.active;
                    floatWrapper.Drag.drop();
                    if (wasDragging) {
                        let pt = btnMa.mapToItem(dockContainer, btnMa.mouseX, btnMa.mouseY);
                        let fwPos = floatWrapper.mapToItem(dockContainer, 0, 0);
                        let completelyOutside = (fwPos.x + floatWrapper.width <= 0 || fwPos.x >= dockContainer.width ||
                                                 fwPos.y + floatWrapper.height <= 0 || fwPos.y >= dockContainer.height) ||
                                                (pt.x < -dockWindow.s(16) || pt.x > dockContainer.width + dockWindow.s(16) ||
                                                 pt.y < -dockWindow.s(16) || pt.y > dockContainer.height + dockWindow.s(16));
                        if (completelyOutside) {
                            if (typeof Sounds !== "undefined") {
                                Sounds.playSfx("guide/barconfig/in.wav");
                            }
                            if (model.desktop_id && model.desktop_id !== "") {
                                dockWindow.removeAppByDesktopId(model.desktop_id);
                            } else if (dockWindow.dragSourceIndex >= 0 && dockWindow.dragSourceIndex < dockWindow.dockAppsModel.count) {
                                dockWindow.dockAppsModel.remove(dockWindow.dragSourceIndex, 1);
                                dockWindow.saveApps();
                                dockWindow._syncRunningApps();
                            }
                        } else if (dockWindow.dragSourceIndex !== -1 && dockWindow.dropTargetIndex !== -1 && dockWindow.dragSourceIndex !== dockWindow.dropTargetIndex) {
                            if (typeof Sounds !== "undefined") {
                                Sounds.playSfx("guide/barconfig/in.wav");
                            }
                            dockWindow.dockAppsModel.move(dockWindow.dragSourceIndex, dockWindow.dropTargetIndex, 1);
                            dockWindow.saveApps();
                        } else if (typeof Sounds !== "undefined") {
                            Sounds.playSfx("guide/barconfig/in.wav");
                        }
                    }
                    dockWindow.dragSourceIndex = -1;
                    dockWindow.dropTargetIndex = -1;
                    floatWrapper.x = 0;
                    floatWrapper.y = 0;
                }
            }

            onClicked: function(mouse) {
                if (dockWindow.editMode || inDragHold || drag.active) return;

                if (mouse.button === Qt.MiddleButton) {
                    if (dockButton.pinned) {
                        btnPopAnim.start();
                        dockButton.flashOpacity = 0.4;
                        btnFlashAnim.start();
                        if (typeof Sounds !== "undefined") Sounds.playSfx("reusables/iconbutton/click.wav");
                    }
                    dockWindow.launchApp(model.desktop_id);
                    return;
                }

                if (mouse.button === Qt.RightButton) {
                    dockButton.openAppMenu("toggle");
                    return;
                }

                if (mouse.button === Qt.LeftButton) {
                    if (typeof DockAppMenuController !== "undefined" && DockAppMenuController.isVisible && !DockAppMenuController.isSameApp(DockAppMenuController.desktopId, model.desktop_id)) {
                        dockButton.openAppMenu("show");
                        return;
                    }

                    if (typeof DockAppMenuController !== "undefined" && DockAppMenuController.isVisible && DockAppMenuController.isSameApp(DockAppMenuController.desktopId, model.desktop_id)) {
                        DockAppMenuController.hide();
                    }

                    if (dockButton.pinned) btnPopAnim.start();
                    dockButton.flashOpacity = 0.4;
                    btnFlashAnim.start();
                    if (typeof Sounds !== "undefined") Sounds.playSfx("reusables/iconbutton/click.wav");
                    dockWindow.activateOrLaunch(model.desktop_id, mouse.modifiers);
                }
            }
        }
    }
}
