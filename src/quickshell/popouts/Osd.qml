import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../reusables"
import "../"

PanelWindow {
    id: osdWindow

    screen: OsdController.screen

    WlrLayershell.namespace: "osd"
    WlrLayershell.layer: WlrLayer.Overlay
    focusable: false
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    visible: osdWindow.isVisible || osdCard.animProgress > 0.001

    mask: Region {
        item: (osdWindow.isVisible || osdCard.animProgress > 0.001) ? osdCard : null
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    function s(val) {
        return (typeof Scaler !== "undefined") ? Scaler.s(val) : val;
    }

    readonly property var osdSettings: {
        let sObj = (typeof Config !== "undefined" && Config.rawSettings) ? Config.rawSettings.osd : null;
        if (!sObj && typeof Config !== "undefined" && typeof Config.getSetting === "function") {
            sObj = Config.getSetting("osd", null);
        }
        return sObj || ({});
    }

    readonly property real horizontalPosition: osdSettings.horizontalPosition !== undefined ? osdSettings.horizontalPosition : 50
    readonly property real verticalPosition: osdSettings.verticalPosition !== undefined ? osdSettings.verticalPosition : 90
    readonly property bool showCapsLock: osdSettings.showCapsLock !== undefined ? osdSettings.showCapsLock : true
    readonly property bool showNumLock: osdSettings.showNumLock !== undefined ? osdSettings.showNumLock : true
    readonly property bool showAirplane: osdSettings.showAirplane !== undefined ? osdSettings.showAirplane : true
    readonly property bool showKeyboardLayout: osdSettings.showKeyboardLayout !== undefined ? osdSettings.showKeyboardLayout : false

    readonly property string kind: OsdController.kind
    readonly property int briVal: OsdController.briVal
    readonly property string stateVal: OsdController.stateVal
    readonly property int volVal: Audio.sinkVolumePercent
    readonly property bool isMuted: Audio.sinkMuted
    readonly property int micVal: Audio.sourceVolumePercent
    readonly property bool isMicMuted: Audio.sourceMuted

    readonly property string layoutCode: (kind === "layout" && stateVal !== "") ? stateVal : KeyboardLayout.layout
    readonly property string layoutTitle: {
        let name = OsdController.layoutName || KeyboardLayout.fullLayout || "";
        if (name !== "" && name.toUpperCase() !== osdWindow.layoutCode.toUpperCase()) return name;
        return I18n.t("osd.keyboard_layout", "Keyboard layout");
    }

    readonly property var osdKinds: ({
        "volume": {
            toggle: false,
            allowed: true,
            accent: Qt.lighter(ThemeBackend.sapphire, 1.35),
            muted: osdWindow.isMuted,
            value: osdWindow.volVal,
            icon: osdWindow.isMuted || osdWindow.volVal === 0 ? "󰖁" : (osdWindow.volVal > 50 ? "󰕾" : "󰖀"),
            title: ""
        },
        "mic": {
            toggle: false,
            allowed: true,
            accent: Qt.lighter(ThemeBackend.mauve, 1.25),
            muted: osdWindow.isMicMuted,
            value: osdWindow.micVal,
            icon: osdWindow.isMicMuted || osdWindow.micVal === 0 ? "󰍭" : "󰍬",
            title: ""
        },
        "brightness": {
            toggle: false,
            allowed: true,
            accent: Qt.lighter(ThemeBackend.peach, 1.15),
            muted: false,
            value: osdWindow.briVal,
            icon: osdWindow.briVal > 66 ? "󰃠" : (osdWindow.briVal > 33 ? "󰃟" : "󰃞"),
            title: ""
        },
        "capslock": {
            toggle: true,
            allowed: osdWindow.showCapsLock,
            accent: Qt.lighter(ThemeBackend.peach, 1.2),
            icon: "󰪛",
            title: "Caps Lock"
        },
        "numlock": {
            toggle: true,
            allowed: osdWindow.showNumLock,
            accent: Qt.lighter(ThemeBackend.sapphire, 1.3),
            icon: "󰎠",
            title: "Num Lock"
        },
        "airplane": {
            toggle: true,
            allowed: osdWindow.showAirplane,
            accent: Qt.lighter(ThemeBackend.red, 1.2),
            icon: "󰀝",
            title: I18n.t("osd.airplane", "Airplane Mode")
        },
        "layout": {
            toggle: true,
            allowed: osdWindow.showKeyboardLayout,
            accent: Qt.lighter(ThemeBackend.teal, 1.2),
            icon: "󰌌",
            title: osdWindow.layoutTitle
        }
    })

    readonly property var currentKind: osdKinds[kind] || osdKinds["volume"]
    readonly property bool isToggleKind: Boolean(currentKind.toggle)
    readonly property bool isToggleActive: kind === "layout" || stateVal === "on" || stateVal === "true" || stateVal === "1"
    readonly property bool isVisible: OsdController.isVisible && Boolean(currentKind.allowed)
    readonly property bool isMutedState: Boolean(currentKind.muted)
    readonly property int currentVal: Math.max(0, Math.min(100, Number(currentKind.value) || 0))
    readonly property color accentColor: currentKind.accent || ThemeBackend.sapphire
    readonly property string toggleBadge: kind === "layout"
        ? layoutCode
        : (isToggleActive ? I18n.t("osd.on", "On") : I18n.t("osd.off", "Off"))

    function triggerPrimaryAction() {
        OsdController.restartTimer();
        if (osdWindow.kind === "volume" && Audio.effectiveSink) {
            Audio.toggleMute(Audio.effectiveSink);
        } else if (osdWindow.kind === "mic" && Audio.effectiveSource) {
            Audio.toggleMute(Audio.effectiveSource);
        } else if (osdWindow.kind === "airplane") {
            Connectivity.toggleAirplaneMode();
        } else if (osdWindow.kind === "layout") {
            KeyboardLayout.switchNext();
        } else if (osdWindow.kind === "brightness") {
            Brightness.toggle();
            OsdController.briVal = Brightness.value;
        }
    }

    function applySliderValue(pct) {
        OsdController.restartTimer();
        let clamped = Math.max(0, Math.min(100, Math.round(pct)));
        if (osdWindow.kind === "brightness") {
            OsdController.briVal = clamped;
            Brightness.set(clamped);
        } else if (osdWindow.kind === "volume" && Audio.effectiveSink) {
            Audio.setVolumeAndUnmute(Audio.effectiveSink, clamped, true);
        } else if (osdWindow.kind === "mic" && Audio.effectiveSource) {
            Audio.setVolumeAndUnmute(Audio.effectiveSource, clamped, true);
        }
    }

    function finishSliderDrag() {
        OsdController.restartTimer();
        if (osdWindow.kind === "brightness") {
            Brightness.flush();
        } else if (osdWindow.kind === "volume" || osdWindow.kind === "mic") {
            Audio.flushVolume();
        }
    }

    Item {
        id: osdCard

        property real animProgress: osdWindow.isVisible ? 1.0 : 0.0
        Behavior on animProgress {
            NumberAnimation {
                duration: osdWindow.isVisible ? 210 : 180
                easing.type: osdWindow.isVisible ? Easing.OutCubic : Easing.InCubic
            }
        }

        readonly property real marginPad: osdWindow.s(20)
        readonly property real usableW: Math.max(0, osdWindow.width - width - marginPad * 2)
        readonly property real usableH: Math.max(0, osdWindow.height - height - marginPad * 2)

        width: osdWindow.isToggleKind ? Math.max(osdWindow.s(190), toggleRow.implicitWidth + osdWindow.s(28)) : osdWindow.s(250)
        height: osdWindow.s(36)

        x: Math.round(marginPad + usableW * (Math.max(0, Math.min(100, osdWindow.horizontalPosition)) / 100.0))
        y: Math.round(marginPad + usableH * (Math.max(0, Math.min(100, osdWindow.verticalPosition)) / 100.0))

        opacity: animProgress
        scale: 0.92 + 0.08 * animProgress
        transform: Translate {
            y: (1.0 - osdCard.animProgress) * osdWindow.s(14)
        }

        Rectangle {
            id: cardBg
            anchors.fill: parent
            radius: osdWindow.s(18)
            color: ThemeBackend.isLight
                ? Qt.rgba(0.96, 0.97, 0.99, 0.68)
                : Qt.rgba(0.08, 0.09, 0.12, 0.68)
            border.width: 1
            border.color: ThemeBackend.isLight
                ? Qt.rgba(1, 1, 1, 0.65)
                : Qt.rgba(1, 1, 1, 0.14)
            clip: true

            WallpaperBlur {
                id: osdBlur
                z: -1
                anchors.fill: parent
                opacity: 0.88
                standalone: true
                alwaysOn: true
                screenOverride: osdWindow.screen
                surfaceEnabled: osdWindow.visible
                radius: cardBg.radius
            }

            Connections {
                target: osdWindow
                function onVisibleChanged() {
                    if (osdWindow.visible) osdBlur.refreshGeometry();
                }
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.NoButton
                onEntered: {
                    OsdController.isHovered = true;
                    OsdController.cancelHide();
                }
                onExited: {
                    OsdController.isHovered = false;
                    OsdController.requestHide();
                }
            }

            // Slider OSD (volume, mic, brightness)
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: osdWindow.s(12)
                anchors.rightMargin: osdWindow.s(14)
                spacing: osdWindow.s(10)
                visible: !osdWindow.isToggleKind

                Item {
                    Layout.preferredWidth: osdWindow.s(22)
                    Layout.preferredHeight: osdWindow.s(22)

                    Text {
                        anchors.centerIn: parent
                        text: osdWindow.currentKind.icon || "󰕾"
                        font.family: ThemeBackend.iconFont
                        font.pixelSize: osdWindow.s(15)
                        color: osdWindow.isMutedState
                            ? (ThemeBackend.isLight ? Qt.rgba(0, 0, 0, 0.45) : Qt.rgba(1, 1, 1, 0.45))
                            : ThemeBackend.text
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: osdWindow.triggerPrimaryAction()
                    }
                }

                Item {
                    id: sliderTrackWrap
                    Layout.fillWidth: true
                    Layout.preferredHeight: osdWindow.s(20)

                    Rectangle {
                        id: sliderTrack
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        height: osdWindow.s(5)
                        radius: height / 2
                        color: ThemeBackend.isLight
                            ? Qt.rgba(0, 0, 0, 0.14)
                            : Qt.rgba(1, 1, 1, 0.16)
                        clip: true

                        Rectangle {
                            id: sliderFill
                            height: parent.height
                            radius: parent.radius
                            width: osdWindow.isMutedState ? 0 : Math.round(parent.width * (osdWindow.currentVal / 100.0))
                            color: osdWindow.isMutedState
                                ? (ThemeBackend.isLight ? Qt.rgba(0, 0, 0, 0.3) : Qt.rgba(1, 1, 1, 0.3))
                                : (ThemeBackend.isLight ? "#1d1d1f" : "#ffffff")

                            Behavior on width {
                                NumberAnimation {
                                    duration: 110
                                    easing.type: Easing.OutCubic
                                }
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        function updateFromMouse(mx) {
                            let pct = (mx / Math.max(1, width)) * 100;
                            osdWindow.applySliderValue(pct);
                        }
                        onPressed: mouse => updateFromMouse(mouse.x)
                        onPositionChanged: mouse => {
                            if (pressed) updateFromMouse(mouse.x);
                        }
                        onReleased: osdWindow.finishSliderDrag()
                    }
                }

                Text {
                    Layout.preferredWidth: osdWindow.s(32)
                    horizontalAlignment: Text.AlignRight
                    text: osdWindow.isMutedState ? "0%" : (osdWindow.currentVal + "%")
                    font.family: ThemeBackend.sfProFont
                    font.weight: Font.DemiBold
                    font.pixelSize: osdWindow.s(11)
                    font.features: ({ "tnum": 1 })
                    color: ThemeBackend.isLight
                        ? Qt.rgba(0, 0, 0, 0.72)
                        : Qt.rgba(1, 1, 1, 0.85)
                }
            }

            // Toggle OSD (layout, capslock, numlock, airplane)
            RowLayout {
                id: toggleRow
                anchors.centerIn: parent
                spacing: osdWindow.s(10)
                visible: osdWindow.isToggleKind

                Text {
                    text: osdWindow.currentKind.icon || "󰌌"
                    font.family: ThemeBackend.iconFont
                    font.pixelSize: osdWindow.s(18)
                    color: osdWindow.isToggleActive ? osdWindow.accentColor : ThemeBackend.text
                }

                Text {
                    text: osdWindow.currentKind.title || ""
                    font.family: ThemeBackend.sfProFont
                    font.weight: Font.Medium
                    font.pixelSize: osdWindow.s(13)
                    color: ThemeBackend.text
                    elide: Text.ElideRight
                    Layout.maximumWidth: osdWindow.s(180)
                }

                Rectangle {
                    radius: osdWindow.s(9)
                    color: osdWindow.isToggleActive
                        ? Qt.rgba(osdWindow.accentColor.r, osdWindow.accentColor.g, osdWindow.accentColor.b, 0.22)
                        : (ThemeBackend.isLight ? Qt.rgba(0, 0, 0, 0.1) : Qt.rgba(1, 1, 1, 0.12))
                    implicitWidth: badgeLbl.implicitWidth + osdWindow.s(14)
                    implicitHeight: osdWindow.s(22)

                    Text {
                        id: badgeLbl
                        anchors.centerIn: parent
                        text: osdWindow.toggleBadge
                        font.family: ThemeBackend.sfProFont
                        font.weight: Font.DemiBold
                        font.pixelSize: osdWindow.s(11)
                        color: osdWindow.isToggleActive ? osdWindow.accentColor : ThemeBackend.text
                    }
                }
            }
        }
    }
}
