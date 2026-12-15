import QtQuick
import "../../../reusables"
import "../../../"

Item {
    id: root
    anchors.fill: parent

    property bool previewMode: false
    property real surfaceOpacity: 1.0

    property real minWidth: 80
    property real minHeight: 80
    property real maxWidth: 260
    property real maxHeight: 260
    property real minAspect: 0.85
    property real maxAspect: 1.2
    property bool isRound: false

    readonly property real cardRadius: Math.min(26, Math.min(width, height) * 0.20)
    readonly property string currentTemp: (typeof Weather !== "undefined" && Weather.currentTemp !== "") ? String(Math.round(parseFloat(Weather.currentTemp))) : "--"
    readonly property real tempFraction: {
        if (typeof Weather === "undefined" || Weather.currentTemp === "") return 0.5;
        const cur = parseFloat(Weather.currentTemp);
        const f0 = (Weather.data && Weather.data.forecast && Weather.data.forecast[0]) ? Weather.data.forecast[0] : null;
        const tMin = f0 ? Number(f0.min ?? f0.tempMin ?? (cur - 5)) : (cur - 5);
        const tMax = f0 ? Number(f0.max ?? f0.tempMax ?? (cur + 5)) : (cur + 5);
        const span = Math.max(1, tMax - tMin);
        return Math.max(0.08, Math.min(0.95, (cur - tMin) / span));
    }
    readonly property color accentCol: ThemeBackend.mauve

    onTempFractionChanged: miniCanvas.requestPaint()
    onAccentColChanged: miniCanvas.requestPaint()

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

        Canvas {
            id: miniCanvas
            anchors.fill: parent
            anchors.margins: Math.max(8, root.width * 0.10)
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const cx = width / 2;
                const cy = height / 2;
                const lw = Math.max(3, width * 0.085);
                const r = Math.max(4, Math.min(cx, cy) - lw / 2 - 1);
                const startA = Math.PI * 0.72;
                const endA = Math.PI * 2.28;

                ctx.lineCap = "round";
                ctx.lineWidth = lw;

                ctx.beginPath();
                ctx.arc(cx, cy, r, startA, endA);
                ctx.strokeStyle = ThemeBackend.isLight ? "rgba(0,0,0,0.12)" : "rgba(255,255,255,0.18)";
                ctx.stroke();

                ctx.beginPath();
                ctx.arc(cx, cy, r, startA, startA + (endA - startA) * root.tempFraction);
                ctx.strokeStyle = root.accentCol;
                ctx.stroke();
            }
        }

        Text {
            anchors.centerIn: parent
            text: root.currentTemp
            font.family: ThemeBackend.fontFamily
            font.weight: Font.Bold
            font.pixelSize: Math.max(18, Math.min(44, root.height * 0.34))
            color: ThemeBackend.text
        }
    }
}
