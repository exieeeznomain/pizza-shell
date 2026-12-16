import QtQuick
import QtQuick.Layouts
import "../"

Item {
    id: controls
    required property var screenRoot
    anchors.fill: parent

    readonly property bool isRu: typeof I18n !== "undefined" && I18n.currentLang === "ru"

    RowLayout {
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottomMargin: screenRoot.s(20)
        spacing: screenRoot.s(30)

        Repeater {
            model: [
                { kind: "sleep", label: controls.isRu ? "Сон" : "Sleep", action: () => { screenRoot.suspendProcess.running = true; } },
                { kind: "restart", label: controls.isRu ? "Перезапуск" : "Restart", action: () => { screenRoot.reloadProcess.running = true; } },
                { kind: "power", label: controls.isRu ? "Выключить" : "Shut Down", action: () => { screenRoot.poweroffProcess.running = true; } }
            ]
            delegate: ColumnLayout {
                required property var modelData
                spacing: screenRoot.s(5)

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    width: screenRoot.s(34)
                    height: screenRoot.s(34)
                    radius: width / 2
                    color: pMa.pressed
                        ? Qt.rgba(1, 1, 1, 0.34)
                        : (pMa.containsMouse ? Qt.rgba(1, 1, 1, 0.24) : Qt.rgba(1, 1, 1, 0.14))
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, 0.30)
                    Behavior on color { ColorAnimation { duration: 120 } }

                    Canvas {
                        anchors.centerIn: parent
                        width: screenRoot.s(16)
                        height: screenRoot.s(16)
                        antialiasing: true
                        onPaint: {
                            const ctx = getContext("2d");
                            ctx.clearRect(0, 0, width, height);
                            ctx.strokeStyle = "#ffffff";
                            ctx.fillStyle = "#ffffff";
                            ctx.lineWidth = Math.max(1.5, width * 0.11);
                            ctx.lineCap = "round";
                            ctx.lineJoin = "round";
                            const cx = width / 2;
                            const cy = height / 2;
                            const r = width * 0.34;

                            if (modelData.kind === "sleep") {
                                // Crescent moon
                                ctx.beginPath();
                                ctx.arc(cx, cy, r, 0.35 * Math.PI, 1.85 * Math.PI, false);
                                ctx.arc(cx + r * 0.45, cy - r * 0.35, r * 0.78, 1.65 * Math.PI, 0.55 * Math.PI, true);
                                ctx.closePath();
                                ctx.stroke();
                            } else if (modelData.kind === "restart") {
                                // Circular arrow
                                ctx.beginPath();
                                ctx.arc(cx, cy, r, -0.35 * Math.PI, 1.35 * Math.PI, false);
                                ctx.stroke();
                                const ax = cx + r * Math.cos(-0.35 * Math.PI);
                                const ay = cy + r * Math.sin(-0.35 * Math.PI);
                                ctx.beginPath();
                                ctx.moveTo(ax, ay);
                                ctx.lineTo(ax - r * 0.45, ay - r * 0.10);
                                ctx.moveTo(ax, ay);
                                ctx.lineTo(ax - r * 0.05, ay - r * 0.45);
                                ctx.stroke();
                            } else {
                                // Power symbol
                                ctx.beginPath();
                                ctx.arc(cx, cy + r * 0.08, r * 0.92, -0.30 * Math.PI, 1.30 * Math.PI, false);
                                ctx.stroke();
                                ctx.beginPath();
                                ctx.moveTo(cx, cy - r * 0.95);
                                ctx.lineTo(cx, cy + r * 0.05);
                                ctx.stroke();
                            }
                        }
                    }

                    MouseArea {
                        id: pMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: modelData.action()
                    }
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: modelData.label
                    font.family: ThemeBackend.sfProFont
                    font.pixelSize: screenRoot.s(10.5)
                    font.weight: Font.Medium
                    color: Qt.rgba(1, 1, 1, 0.88)
                }
            }
        }
    }
}
