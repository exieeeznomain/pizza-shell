import QtQuick
import QtQuick.Layouts
import "../../../reusables"
import "../../../"

Item {
    id: root
    anchors.fill: parent

    property bool previewMode: false
    property real surfaceOpacity: 1.0

    property real minWidth: 130
    property real minHeight: 130
    property real maxWidth: 360
    property real maxHeight: 360
    property real minAspect: 0.8
    property real maxAspect: 1.3
    property bool isRound: false

    property string icon: "󰍛"
    property real progress: 0.0
    property string valueText: "0%"
    property color ringColor: ThemeBackend.blue

    readonly property real cardRadius: Math.min(28, Math.min(width, height) * 0.15)

    onProgressChanged: ringCanvas.requestPaint()
    onRingColorChanged: ringCanvas.requestPaint()

    Rectangle {
        anchors.fill: parent
        radius: root.cardRadius
        color: ThemeBackend.liquidGlass ? "transparent" : Qt.alpha(ThemeBackend.surface0, ThemeBackend.elementOpacity * root.surfaceOpacity)

        WallpaperBlur {
            z: -1
            anchors.fill: parent
            opacity: root.surfaceOpacity
            radius: parent.radius
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.max(12, Math.min(width, height) * 0.10)
            spacing: 4

            Item {
                Layout.preferredWidth: Math.max(38, Math.min(width, root.height * 0.40))
                Layout.preferredHeight: Layout.preferredWidth

                Canvas {
                    id: ringCanvas
                    anchors.fill: parent
                    onWidthChanged: requestPaint()
                    onHeightChanged: requestPaint()
                    onPaint: {
                        const ctx = getContext("2d");
                        ctx.reset();
                        const cx = width / 2;
                        const cy = height / 2;
                        const lw = Math.max(4, width * 0.12);
                        const r = Math.max(4, Math.min(cx, cy) - lw / 2 - 1);

                        ctx.lineCap = "round";
                        ctx.lineWidth = lw;

                        ctx.beginPath();
                        ctx.arc(cx, cy, r, 0, Math.PI * 2);
                        ctx.strokeStyle = ThemeBackend.liquidGlass ? "rgba(255,255,255,0.16)" : Qt.alpha(ThemeBackend.surface2, 0.7);
                        ctx.stroke();

                        const p = Math.max(0, Math.min(1, root.progress));
                        if (p > 0.005) {
                            ctx.beginPath();
                            ctx.arc(cx, cy, r, -Math.PI / 2, -Math.PI / 2 + p * Math.PI * 2);
                            ctx.strokeStyle = root.ringColor;
                            ctx.stroke();
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    text: root.icon
                    font.family: ThemeBackend.iconFont
                    font.pixelSize: Math.max(14, parent.width * 0.42)
                    color: ThemeBackend.text
                }
            }

            Item { Layout.fillHeight: true }

            Text {
                text: root.valueText
                font.family: ThemeBackend.fontFamily
                font.weight: Font.Medium
                font.pixelSize: Math.max(22, Math.min(48, root.height * 0.25))
                color: ThemeBackend.text
            }
        }
    }
}
