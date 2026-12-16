import "BannerStyle.js" as BannerStyle
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import "../"
import "../reusables"

Rectangle {
    id: typeRoot
    width: parent ? parent.width : 0
    implicitHeight: visualItem.implicitHeight
    color: "transparent"

    property var model
    property var root
    property var delegateWrapper
    property bool expanded: false
    property real expandProgress: expanded ? 1.0 : 0.0
    Behavior on expandProgress {
        enabled: !cardHover.draggingV
        NumberAnimation { duration: 250; easing.type: Easing.OutCubic }
    }

    property bool showIcon: true
    readonly property color mutedText: ThemeBackend.blurBackground ? ThemeBackend.text : ThemeBackend.subtext1
    readonly property color bodyText: ThemeBackend.blurBackground ? ThemeBackend.text : ThemeBackend.subtext0
    property int urgency: model && typeof model.urgency !== "undefined" ? model.urgency : 1

    readonly property bool isDragging: cardHover.draggingH || cardHover.draggingV
    readonly property bool isHovered: cardHover.containsMouse || cardHover.pressed || isDragging
    readonly property bool isPopup: delegateWrapper && delegateWrapper.isPopupContext ? true : false

    property string styleType: "default"
    property string cardStyle: BannerStyle.resolve(Config.peekSetting("notifications." + styleType + "Style", "banner"))
    readonly property bool compact: cardStyle === "compact"
    readonly property bool detailed: cardStyle === "detailed"
    readonly property real iconSize: s(compact ? 28 : detailed ? 44 : 36)
    property color accentColor: urgency === 2 ? "#ff453a" : "#007aff"
    readonly property real cardRadius: s(BannerStyle.radius(cardStyle))
    readonly property real contentTopPad: s(compact ? 7 : detailed ? 14 : 11)
    readonly property real contentBottomPad: contentTopPad
    readonly property color cardSurface: BannerStyle.surface(ThemeBackend.isLight)
    property bool iconBoxVisible: true
    property string fullSummary: ""
    property string fullBody: ""
    property string combinedBodyText: fullBody
    property int msgCount: 1
    readonly property bool canExpand: fullBody.length > 50 || fullBody.indexOf("\n") !== -1 || !!(delegateWrapper && delegateWrapper.actionArray && delegateWrapper.actionArray.length > 0)

    property bool iconFullBleed: false
    property alias iconArea: iconContainer.data
    property alias headerArea: headerContentContainer.data
    default property alias faceContent: innerLayout.data

    property bool overrideClick: false
    signal cardClicked()

    property real timestamp: model && model.timestamp ? model.timestamp : Date.now()
    property string timeText: ""

    property bool readState: model && typeof model.read !== "undefined" ? Boolean(model.read) : true
    function forceRead(r) { readState = r; }
    onModelChanged: {
        if (model) {
            readState = typeof model.read !== "undefined" ? Boolean(model.read) : true;
        }
    }

    property bool _soundPlayed: false
    property bool _destroyed: false

    Component.onDestruction: _destroyed = true

    function playPopupSound() {
        if (_destroyed || _soundPlayed) return;
        if (!typeRoot.isPopup) return;
        if (Math.abs(Date.now() - typeRoot.timestamp) > 3000) return;
        let cfg = Config.getSetting("notifications", { "sound": true, "soundFile": "", "dnd": false });
        if (cfg.dnd === true) return;
        let soundEnabled = cfg.sound !== undefined ? cfg.sound : true;
        let soundFile = cfg.soundFile !== undefined ? cfg.soundFile : "";
        if (!soundEnabled || soundFile === "") return;

        if (typeof Sounds !== "undefined") {
            _soundPlayed = true;
            Sounds.play(soundFile);
        }
    }

    onDelegateWrapperChanged: Qt.callLater(playPopupSound)
    onIsPopupChanged: {
        if (isPopup) Qt.callLater(playPopupSound);
    }

    function updateTimeText() {
        let now = new Date();
        let notifDate = new Date(timestamp);
        let diffSec = Math.floor((now.getTime() - notifDate.getTime()) / 1000);

        let fmt = (typeof Config !== "undefined" && Config.rawSettings && Config.rawSettings.bar && Config.rawSettings.bar.time && Config.rawSettings.bar.time.format !== undefined) ? Config.rawSettings.bar.time.format : "HH:mm";
        let timePart = "HH:mm";
        if (fmt.includes("hh:")) {
            timePart = Qt.formatDateTime(notifDate, "hh:mm AP");
        } else {
            timePart = Qt.formatDateTime(notifDate, "HH:mm");
        }

        if (diffSec < 60) {
            timeText = I18n.t("datetime.just_now");
            return;
        }

        let diffMin = Math.floor(diffSec / 60);
        if (diffMin < 60) {
            timeText = I18n.t("datetime.minutes_ago", { mins: diffMin });
            return;
        }

        let isSameDay = now.getFullYear() === notifDate.getFullYear() &&
                        now.getMonth() === notifDate.getMonth() &&
                        now.getDate() === notifDate.getDate();

        let yesterday = new Date(now);
        yesterday.setDate(yesterday.getDate() - 1);
        let isYesterday = yesterday.getFullYear() === notifDate.getFullYear() &&
                          yesterday.getMonth() === notifDate.getMonth() &&
                          yesterday.getDate() === notifDate.getDate();

        let diffDays = Math.floor(diffSec / 86400);

        if (isSameDay) {
            timeText = timePart;
        } else if (isYesterday) {
            timeText = I18n.t("datetime.yesterday", { time: timePart });
        } else if (diffDays < 7) {
            let dayName = notifDate.toLocaleDateString(Qt.locale(I18n.qtLocaleName), "dddd");
            timeText = dayName + " " + timePart;
        } else {
            timeText = Qt.formatDateTime(notifDate, "yyyy-MM-dd ") + timePart;
        }
    }

    Connections {
        target: typeof Config !== "undefined" ? Config : null
        function onSettingsLoaded() { updateTimeText(); }
    }

    Timer {
        interval: 10000
        running: typeRoot.visible && (!typeRoot.Window.window || typeRoot.Window.window.visible)
        repeat: true
        triggeredOnStart: true
        onTriggered: updateTimeText()
    }

    onTimestampChanged: updateTimeText()
    Component.onCompleted: {
        updateTimeText();
        Qt.callLater(playPopupSound);
    }

    function s(val) { return root && typeof root.s === "function" ? root.s(val) : val; }

    function getActionIcon(idStr, textStr) {
        let i = (idStr || "").toLowerCase();
        let t = (textStr || "").toLowerCase();
        if (i.includes("reply") || t.includes("reply")) return "󰗊";
        if (i.includes("open") || t.includes("open")) return "󰏔";
        if (i.includes("close") || t.includes("close") || i.includes("dismiss") || t.includes("dismiss")) return "󰅖";
        if (i.includes("default")) return "󰍜";
        if (i.includes("accept") || t.includes("accept") || i.includes("join") || t.includes("join")) return "󰄬";
        if (i.includes("decline") || t.includes("decline") || i.includes("reject") || t.includes("reject")) return "󰅖";
        return "󰅂";
    }

    function doClose() {
        var n = delegateWrapper ? delegateWrapper.realNotif : null;
        if (n && typeof n.close === "function") {
            n.close();
        }
        if (delegateWrapper && typeof delegateWrapper.removeThisNotif === "function") {
            delegateWrapper.removeThisNotif();
        }
    }

    RetainableLock {
        object: delegateWrapper && delegateWrapper.realNotif ? delegateWrapper.realNotif : null
        locked: true
    }

    property real dragX: 0
    property real dragY: 0
    property bool isDismissing: false

    NumberAnimation {
        id: cardResetAnim
        target: typeRoot
        property: "dragX"
        from: typeRoot.dragX
        to: 0
        duration: 250
        easing.type: Easing.OutCubic
    }

    NumberAnimation {
        id: cardResetAnimY
        target: typeRoot
        property: "dragY"
        from: typeRoot.dragY
        to: 0
        duration: 250
        easing.type: Easing.OutCubic
    }

    NumberAnimation {
        id: cardDismissAnim
        target: typeRoot
        property: "dragX"
        from: typeRoot.dragX
        duration: 250
        easing.type: Easing.OutQuad
        onFinished: {
            doClose();
        }
    }

    MouseArea {
        id: cardHover
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        property real startRootX: 0
        property real startRootY: 0
        property bool draggingH: false
        property bool draggingV: false

        function getTrackingRoot() {
            if (root && typeof root.mapFromItem === "function") return root;
            if (typeRoot.Window && typeRoot.Window.contentItem) return typeRoot.Window.contentItem;
            return typeRoot;
        }

        onPressed: (mouse) => {
            if (mouse.button === Qt.RightButton) return;
            let r = getTrackingRoot();
            let pt = mapToItem(r, mouse.x, mouse.y);
            startRootX = pt.x;
            startRootY = pt.y;
            draggingH = false;
            draggingV = false;
            cardResetAnim.stop();
            cardResetAnimY.stop();
        }

        onPositionChanged: (mouse) => {
            if (!pressed || pressedButtons !== Qt.LeftButton) return;
            let r = getTrackingRoot();
            let pt = mapToItem(r, mouse.x, mouse.y);
            let dx = pt.x - startRootX;
            let dy = pt.y - startRootY;

            if (!draggingH && !draggingV) {
                if (Math.abs(dx) > s(6) && Math.abs(dx) > Math.abs(dy)) {
                    draggingH = true;
                    cardHover.preventStealing = true;
                } else if (Math.abs(dy) > s(6) && Math.abs(dy) >= Math.abs(dx)) {
                    if (typeRoot.canExpand) {
                        draggingV = true;
                        cardHover.preventStealing = true;
                    }
                }
            }

            if (draggingH) {
                typeRoot.dragX = dx;
            } else if (draggingV && typeRoot.canExpand) {
                typeRoot.dragY = dy > 0 ? Math.min(s(3.5), Math.sqrt(dy) * s(0.5)) : 0;
                let targetProg = typeRoot.expanded ? Math.max(0.0, Math.min(1.0, 1.0 + (dy / s(90)))) : Math.max(0.0, Math.min(1.0, dy / s(90)));
                typeRoot.expandProgress = targetProg;
            }
        }

        onReleased: (mouse) => {
            if (mouse.button === Qt.RightButton) {
                let cfg = Config.getSetting("notifications", {});
                if (!cfg || cfg.rightClickClose !== false) {
                    typeRoot.isDismissing = true;
                    typeRoot.doClose();
                }
                return;
            }
            cardHover.preventStealing = false;
            if (draggingH) {
                let threshold = typeRoot.width * 0.18;
                if (Math.abs(typeRoot.dragX) > threshold) {
                    typeRoot.isDismissing = true;
                    cardDismissAnim.from = typeRoot.dragX;
                    cardDismissAnim.to = typeRoot.dragX > 0 ? typeRoot.width * 1.2 : -typeRoot.width * 1.2;
                    cardDismissAnim.start();
                } else {
                    cardResetAnim.from = typeRoot.dragX;
                    cardResetAnim.start();
                }
                draggingH = false;
            } else if (draggingV) {
                cardResetAnimY.from = typeRoot.dragY;
                cardResetAnimY.start();
                if (typeRoot.canExpand) {
                    if (!typeRoot.expanded && typeRoot.expandProgress > 0.35) {
                        typeRoot.expanded = true;
                    } else if (typeRoot.expanded && typeRoot.expandProgress < 0.65) {
                        typeRoot.expanded = false;
                    }
                }
                typeRoot.expandProgress = Qt.binding(() => typeRoot.expanded ? 1.0 : 0.0);
                draggingV = false;
            } else {
                if (typeRoot.readState === false) {
                    typeRoot.forceRead(true);
                    if (model && typeof model.uid !== "undefined") {
                        NotificationManager.markAsRead(model.uid);
                    }
                }

                if (overrideClick) {
                    typeRoot.cardClicked();
                } else {
                    var n = delegateWrapper ? delegateWrapper.realNotif : null;
                    if (n && n.actions && n.actions.length > 0) {
                        var mainAction = null;
                        for (var i = 0; i < n.actions.length; i++) {
                            if (n.actions[i].identifier === "default") {
                                mainAction = n.actions[i];
                                break;
                            }
                        }
                        if (!mainAction && n.actions.length > 0) {
                            mainAction = n.actions[0];
                        }
                        if (mainAction) {
                            NotificationManager.invokeAction(n, mainAction.identifier);
                        }
                    }
                }
            }
        }

        onCanceled: {
            cardHover.preventStealing = false;
            if (draggingH) {
                cardResetAnim.from = typeRoot.dragX;
                cardResetAnim.start();
                draggingH = false;
            }
            if (draggingV) {
                cardResetAnimY.from = typeRoot.dragY;
                cardResetAnimY.start();
                typeRoot.expandProgress = Qt.binding(() => typeRoot.expanded ? 1.0 : 0.0);
                draggingV = false;
            }
        }
    }

    Rectangle {
        id: cardShadow
        anchors.fill: parent
        anchors.topMargin: s(1.5) + Math.max(0, typeRoot.dragY * 0.4)
        anchors.bottomMargin: -(s(1.5) + Math.max(0, typeRoot.dragY * 0.4))
        radius: visualItem.radius
        color: Qt.rgba(0, 0, 0, 0.12 + Math.min(0.06, Math.max(0, typeRoot.dragY / s(3.5)) * 0.06))
        visible: !ThemeBackend.glassActive
        scale: visualItem.scale
        opacity: visualItem.opacity
        transform: Translate {
            x: typeRoot.dragX
            y: typeRoot.dragY
        }
    }

    readonly property real expandBtnSpace: canExpand ? s(30) : 0

    Rectangle {
        id: cardMask
        width: visualItem.width
        height: visualItem.height
        radius: visualItem.radius
        visible: false
        layer.enabled: typeRoot.visible
    }

    Rectangle {
        id: visualItem
        readonly property Item glassBackdropItem: notifBlur
        anchors.fill: parent
        radius: typeRoot.cardRadius
        border.width: 1
        border.color: typeRoot.urgency === 2 ? "#88ff453a" : (ThemeBackend.isLight ? "#18000000" : "#30ffffff")
        clip: true
        layer.enabled: typeRoot.visible
        layer.smooth: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: cardMask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
        }
        implicitHeight: cardContent.implicitHeight + typeRoot.contentTopPad + typeRoot.contentBottomPad

        property color baseColor: typeRoot.readState === false ? Qt.lighter(typeRoot.cardSurface, 1.05) : typeRoot.cardSurface
        color: ThemeBackend.faded((cardHover.pressed && !cardHover.draggingH && !cardHover.draggingV) ? Qt.darker(baseColor, 1.1) : (cardHover.containsMouse && !cardHover.draggingH && !cardHover.draggingV ? Qt.lighter(baseColor, 1.05) : baseColor))

        scale: (cardHover.pressed && !cardHover.draggingH && !cardHover.draggingV) ? 0.98 : 1.0

        WallpaperBlur {
            id: notifBlur
            z: -1
            anchors.fill: parent
            radius: visualItem.radius
            standalone: true
            surfaceEnabled: typeRoot.visible && (!typeRoot.Window.window || typeRoot.Window.window.visible)
            screenOverride: (typeRoot.root && typeRoot.root.glassScreen) ? typeRoot.root.glassScreen : null
            useSnapshot: !!(typeRoot.root && typeRoot.root.glassScreen)
        }

        Behavior on implicitHeight {
            enabled: !cardHover.draggingV
            NumberAnimation { duration: 250; easing.type: Easing.OutCubic }
        }
        Behavior on color { enabled: !cardHover.draggingH && !cardHover.draggingV; ColorAnimation { duration: 150 } }
        Behavior on scale { enabled: !cardHover.draggingH && !cardHover.draggingV; NumberAnimation { duration: 150; easing.type: Easing.OutQuint } }

        readonly property real dragFraction: Math.min(1.0, Math.abs(typeRoot.dragX) / Math.max(1, typeRoot.width * 0.75))
        transform: [
            Scale {
                origin.x: visualItem.width / 2
                origin.y: visualItem.height / 2
                xScale: ThemeBackend.liquidGlass ? 1.0 - 0.1 * visualItem.dragFraction : 1.0
                yScale: ThemeBackend.liquidGlass ? 1.0 + 0.03 * visualItem.dragFraction : 1.0
            },
            Translate {
                x: typeRoot.dragX
                y: typeRoot.dragY
            }
        ]
        opacity: Math.max(0.0, 1.0 - (Math.abs(typeRoot.dragX) / (typeRoot.width * 0.75)))

        ColumnLayout {
            id: cardContent
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: s(typeRoot.compact ? 9 : 13)
            anchors.topMargin: typeRoot.contentTopPad
            spacing: s(4)

            RowLayout {
                Layout.fillWidth: true
                spacing: typeRoot.showIcon ? s(10) : 0
                Layout.alignment: Qt.AlignTop
                layoutDirection: I18n.layoutDirection

                Item {
                    Layout.alignment: Qt.AlignTop
                    Layout.preferredWidth: typeRoot.showIcon ? typeRoot.iconSize : 0
                    Layout.preferredHeight: typeRoot.showIcon ? typeRoot.iconSize : 0
                    visible: typeRoot.showIcon

                    readonly property real boxRadius: typeRoot.iconSize * 0.24
                    readonly property real boxPadding: s(typeRoot.compact ? 2 : 4)

                    Rectangle {
                        anchors.fill: parent
                        radius: parent.boxRadius
                        visible: typeRoot.iconBoxVisible
                        gradient: Gradient {
                            GradientStop { position: 0; color: Qt.lighter(typeRoot.accentColor, 1.15) }
                            GradientStop { position: 1; color: Qt.darker(typeRoot.accentColor, 1.12) }
                        }
                    }

                    Rectangle {
                        id: iconContainer
                        anchors.fill: parent
                        anchors.margins: typeRoot.iconFullBleed ? 0 : parent.boxPadding
                        radius: typeRoot.iconFullBleed ? parent.boxRadius : Math.max(0, parent.boxRadius - parent.boxPadding)
                        color: "transparent"
                        clip: true
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignTop
                    Layout.topMargin: -s(3)
                    spacing: 0

                    Item {
                        id: topHeaderRow
                        Layout.fillWidth: true
                        Layout.preferredHeight: typeRoot.canExpand ? s(26) : s(22)

                        RowLayout {
                            id: headerContentContainer
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.rightMargin: I18n.rtl ? 0 : topTimeLabel.width + typeRoot.expandBtnSpace + s(8)
                            anchors.leftMargin: I18n.rtl ? topTimeLabel.width + typeRoot.expandBtnSpace + s(8) : 0
                            anchors.verticalCenter: parent.verticalCenter
                            layoutDirection: I18n.layoutDirection
                            visible: typeRoot.expandProgress > 0.5 || typeRoot.detailed
                        }
                        Text {
                            anchors.left: headerContentContainer.left
                            anchors.right: headerContentContainer.right
                            anchors.verticalCenter: parent.verticalCenter
                            verticalAlignment: Text.AlignVCenter
                            horizontalAlignment: I18n.textAlignment
                            text: typeRoot.fullSummary
                            textFormat: Text.PlainText
                            font.family: ThemeBackend.sfProFont
                            font.weight: Font.DemiBold
                            font.pixelSize: s(13)
                            color: ThemeBackend.text
                            elide: Text.ElideRight
                            visible: !headerContentContainer.visible
                        }
                        Text {
                            id: topTimeLabel
                            anchors.verticalCenter: parent.verticalCenter
                            x: I18n.rtl ? typeRoot.expandBtnSpace : parent.width - width - typeRoot.expandBtnSpace
                            text: typeRoot.timeText
                            font.family: ThemeBackend.sfProFont
                            font.pixelSize: s(11)
                            color: typeRoot.mutedText
                            opacity: 0.76
                            visible: !typeRoot.compact || typeRoot.expanded
                            width: visible ? Math.min(implicitWidth, parent.width * 0.38) : 0
                            elide: Text.ElideRight
                        }

                        Loader {
                            id: expandButtonLoader
                            x: I18n.rtl ? 0 : (parent.width - width)
                            anchors.verticalCenter: parent.verticalCenter
                            width: typeRoot.canExpand ? s(28) : 0
                            height: typeRoot.canExpand ? s(28) : 0
                            active: typeRoot.canExpand
                            visible: active
                            sourceComponent: Component {
                                FlipIcon {
                                    size: s(28)
                                    cornerRadius: s(7)
                                    accentColor: ThemeBackend.surface2
                                    iconColor: isHoveredOrHighlighted ? ThemeBackend.text : typeRoot.mutedText
                                    autoToggle: false
                                    flipped: typeRoot.expandProgress > 0.5
                                    onClicked: typeRoot.expanded = !typeRoot.expanded
                                }
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        horizontalAlignment: I18n.textAlignment
                        text: typeRoot.fullSummary
                        textFormat: Text.PlainText
                        visible: text !== "" && (typeRoot.detailed || typeRoot.expandProgress > 0.5)
                        maximumLineCount: typeRoot.expanded ? 2147483647 : 2
                        elide: Text.ElideRight
                        font.family: ThemeBackend.sfProFont
                        font.weight: Font.DemiBold
                        font.pixelSize: s(13)
                        color: ThemeBackend.text
                        wrapMode: Text.Wrap
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.topMargin: -s(1)
                        Layout.preferredHeight: {
                            if (typeRoot.fullBody === "") return 0;
                            let cH = collapsedBody.implicitHeight;
                            if (typeRoot.expandProgress <= 0.001) return cH;
                            let eH = expandedBodyLoader.item ? expandedBodyLoader.item.implicitHeight : cH;
                            return cH + (eH - cH) * typeRoot.expandProgress;
                        }
                        clip: true
                        visible: typeRoot.fullBody !== ""

                        Text {
                            id: collapsedBody
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.right: parent.right
                            horizontalAlignment: I18n.textAlignment
                            text: typeRoot.fullBody
                            font.family: ThemeBackend.sfProFont
                            font.weight: Font.Normal
                            font.pixelSize: s(typeRoot.compact ? 11 : 12)
                            color: typeRoot.bodyText
                            elide: Text.ElideRight
                            maximumLineCount: typeRoot.detailed ? 3 : typeRoot.compact ? 1 : 2
                            wrapMode: Text.Wrap
                            opacity: Math.max(0.0, 1.0 - typeRoot.expandProgress * 2.5)
                            visible: opacity > 0.001
                        }

                        Loader {
                            id: expandedBodyLoader
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.right: parent.right
                            active: typeRoot.fullBody !== "" && (typeRoot.expanded || typeRoot.expandProgress > 0.001)
                            opacity: Math.max(0.0, (typeRoot.expandProgress - 0.2) / 0.8)
                            visible: active && opacity > 0.001
                            sourceComponent: Component {
                                Text {
                                    horizontalAlignment: I18n.textAlignment
                                    text: typeRoot.fullBody
                                    font.family: ThemeBackend.sfProFont
                                    font.weight: Font.Normal
                                    font.pixelSize: s(typeRoot.compact ? 11 : 12)
                                    color: typeRoot.bodyText
                                    wrapMode: Text.Wrap
                                    textFormat: Text.StyledText
                                }
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: innerLayout.implicitHeight * typeRoot.expandProgress
                        opacity: Math.max(0.0, (typeRoot.expandProgress - 0.2) / 0.8)
                        visible: opacity > 0.001
                        clip: true

                        ColumnLayout {
                            id: innerLayout
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.right: parent.right
                            spacing: s(2)
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: (actionLayoutLoader.item && delegateWrapper && delegateWrapper.actionArray && delegateWrapper.actionArray.length > 0) ? (actionLayoutLoader.item.implicitHeight + s(12)) * typeRoot.expandProgress : 0
                        opacity: Math.max(0.0, (typeRoot.expandProgress - 0.2) / 0.8)
                        visible: opacity > 0.001
                        clip: true

                        Loader {
                            id: actionLayoutLoader
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.topMargin: s(10)
                            anchors.leftMargin: I18n.rtl ? s(8) : 0
                            anchors.rightMargin: I18n.rtl ? 0 : s(8)
                            active: (typeRoot.expanded || typeRoot.expandProgress > 0.001) && Boolean(delegateWrapper && delegateWrapper.actionArray && delegateWrapper.actionArray.length > 0)
                            sourceComponent: Component {
                                RowLayout {
                                    spacing: s(8)
                                    layoutDirection: I18n.layoutDirection

                                    Item {
                                        Layout.fillWidth: true
                                    }

                                    Repeater {
                                        model: delegateWrapper ? delegateWrapper.actionArray : []
                                        delegate: ClickButton {
                                            readonly property bool isPrimary: index === 0
                                            Layout.minimumWidth: s(84)
                                            Layout.preferredHeight: s(28)
                                            cornerRadius: s(6)
                                            horizontalPadding: s(12)
                                            buttonText: modelData.text || I18n.t("notifications.types.default.action")
                                            textFontSize: s(typeRoot.compact ? 11 : 12)
                                            buttonIcon: typeRoot.getActionIcon(modelData.id, modelData.text)
                                            iconFontSize: s(11)
                                            accentColor: isPrimary ? typeRoot.accentColor : ThemeBackend.surface2
                                            textColor: isPrimary ? ThemeBackend.crust : typeRoot.mutedText
                                            onTriggered: {
                                                var n = delegateWrapper ? delegateWrapper.realNotif : null;
                                                NotificationManager.invokeAction(n, modelData.id);
                                                if (delegateWrapper && typeof delegateWrapper.removeThisNotif === "function") {
                                                    delegateWrapper.removeThisNotif();
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
