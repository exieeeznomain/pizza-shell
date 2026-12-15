import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../../../reusables"
import "../../../"

Item {
    id: root
    anchors.fill: parent

    property bool previewMode: false
    property real surfaceOpacity: 1.0

    property real minWidth: 240
    property real minHeight: 140
    property real maxWidth: 620
    property real maxHeight: 400
    property real minAspect: 1.2
    property real maxAspect: 3.2
    property bool isRound: false

    readonly property real cardRadius: Math.min(28, Math.min(width, height) * 0.16)
    readonly property color accentCol: ThemeBackend.mauve
    readonly property string storePath: Caching.stateDir + "/quickactions/reminders.json"

    property var items: []
    property bool adding: false
    readonly property bool wantsKeyboardFocus: !previewMode && adding

    function saveItems() {
        const payload = JSON.stringify(items, null, 2);
        Quickshell.execDetached(["bash", "-c", "mkdir -p \"$(dirname \"$1\")\" && printf '%s' \"$2\" > \"$1\"", "_", storePath, payload]);
    }

    function addItem(title) {
        const t = String(title || "").trim();
        if (t === "") return;
        let copy = items.slice();
        copy.push({ title: t, done: false });
        items = copy;
        saveItems();
    }

    function toggleItem(idx) {
        let copy = items.slice();
        copy[idx] = { title: copy[idx].title, done: !copy[idx].done };
        items = copy;
        saveItems();
    }

    function removeItem(idx) {
        let copy = items.slice();
        copy.splice(idx, 1);
        items = copy;
        saveItems();
    }

    FileView {
        path: root.storePath
        watchChanges: !root.previewMode
        onFileChanged: reload()
        onLoaded: {
            try {
                const raw = typeof text === "function" ? text() : text;
                const parsed = JSON.parse(raw);
                root.items = Array.isArray(parsed) ? parsed : [];
            } catch (e) {
                root.items = [];
            }
        }
        onLoadFailed: root.items = []
    }

    readonly property int remainingCount: {
        let c = 0;
        for (let i = 0; i < items.length; i++) if (!items[i].done) c++;
        return c;
    }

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

        RowLayout {
            anchors.fill: parent
            anchors.margins: Math.max(14, Math.min(width, height) * 0.09)
            spacing: Math.max(12, root.width * 0.04)

            ColumnLayout {
                Layout.preferredWidth: Math.max(64, root.width * 0.24)
                Layout.fillHeight: true
                spacing: 4

                Rectangle {
                    visible: !root.previewMode
                    width: Math.max(24, Math.min(30, root.height * 0.17))
                    height: width
                    radius: width / 2
                    color: addBtnMa.containsMouse ? Qt.alpha(root.accentCol, 0.30) : Qt.alpha(root.accentCol, 0.16)

                    Text {
                        anchors.centerIn: parent
                        text: root.adding ? "×" : "+"
                        font.family: ThemeBackend.fontFamily
                        font.weight: Font.Bold
                        font.pixelSize: parent.width * 0.6
                        color: root.accentCol
                    }

                    MouseArea {
                        id: addBtnMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.adding = !root.adding;
                            if (root.adding) {
                                newTaskInput.text = "";
                                Qt.callLater(() => newTaskInput.forceActiveFocus());
                            }
                        }
                    }
                }

                Item { Layout.fillHeight: true }

                Text {
                    text: String(root.remainingCount)
                    font.family: ThemeBackend.fontFamily
                    font.weight: Font.Bold
                    font.pixelSize: Math.max(24, Math.min(42, root.height * 0.24))
                    color: ThemeBackend.text
                }

                Text {
                    text: I18n.currentLang === "ru" ? "Список" : "List"
                    font.family: ThemeBackend.fontFamily
                    font.weight: Font.DemiBold
                    font.pixelSize: Math.max(11, Math.min(15, root.height * 0.085))
                    color: root.accentCol
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 0

                Item {
                    visible: root.adding
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.max(26, root.height * 0.22)

                    RowLayout {
                        anchors.fill: parent
                        spacing: 8

                        TextInput {
                            id: newTaskInput
                            Layout.fillWidth: true
                            font.family: ThemeBackend.fontFamily
                            font.pixelSize: Math.max(11, Math.min(14, root.height * 0.08))
                            color: ThemeBackend.text
                            clip: true
                            onAccepted: {
                                root.addItem(text);
                                text = "";
                                root.adding = false;
                            }
                            Keys.onEscapePressed: root.adding = false

                            Text {
                                anchors.fill: parent
                                verticalAlignment: Text.AlignVCenter
                                visible: parent.text === ""
                                text: I18n.currentLang === "ru" ? "Новая задача..." : "New reminder..."
                                font: parent.font
                                color: ThemeBackend.subtext0
                                opacity: 0.6
                            }
                        }
                    }

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: 1
                        color: Qt.alpha(root.accentCol, 0.5)
                    }
                }

                Text {
                    visible: !root.adding && root.items.length === 0
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    verticalAlignment: Text.AlignVCenter
                    text: I18n.currentLang === "ru" ? "Нет задач — нажмите +" : "No reminders — click +"
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: Math.max(11, Math.min(14, root.height * 0.08))
                    color: ThemeBackend.subtext0
                    opacity: 0.65

                    MouseArea {
                        anchors.fill: parent
                        enabled: !root.previewMode
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.adding = true;
                            newTaskInput.text = "";
                            Qt.callLater(() => newTaskInput.forceActiveFocus());
                        }
                    }
                }

                Repeater {
                    model: root.items.slice(0, 4)
                    delegate: Item {
                        id: taskRow
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        RowLayout {
                            anchors.fill: parent
                            spacing: 8

                            Rectangle {
                                width: Math.max(14, Math.min(18, root.height * 0.11))
                                height: width
                                radius: width / 2
                                color: modelData.done ? root.accentCol : "transparent"
                                border.width: 1.5
                                border.color: modelData.done ? root.accentCol : ThemeBackend.subtext0

                                Text {
                                    visible: modelData.done
                                    anchors.centerIn: parent
                                    text: "✓"
                                    font.pixelSize: parent.width * 0.65
                                    font.weight: Font.Bold
                                    color: ThemeBackend.crust
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    anchors.margins: -6
                                    enabled: !root.previewMode
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.toggleItem(index)
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                text: modelData.title
                                font.family: ThemeBackend.fontFamily
                                font.pixelSize: Math.max(11, Math.min(14, root.height * 0.08))
                                font.strikeout: modelData.done
                                color: modelData.done ? ThemeBackend.subtext0 : ThemeBackend.text
                                opacity: modelData.done ? 0.55 : 1.0
                                elide: Text.ElideRight

                                MouseArea {
                                    anchors.fill: parent
                                    enabled: !root.previewMode
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.toggleItem(index)
                                }
                            }

                            Text {
                                visible: !root.previewMode && rowHover.containsMouse
                                text: "×"
                                font.family: ThemeBackend.fontFamily
                                font.pixelSize: Math.max(12, Math.min(16, root.height * 0.09))
                                color: ThemeBackend.subtext0

                                MouseArea {
                                    anchors.fill: parent
                                    anchors.margins: -4
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.removeItem(index)
                                }
                            }
                        }

                        MouseArea {
                            id: rowHover
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.NoButton
                        }

                        Rectangle {
                            visible: index < Math.min(root.items.length, 4) - 1
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: 1
                            color: ThemeBackend.isLight ? Qt.rgba(0, 0, 0, 0.10) : Qt.rgba(1, 1, 1, 0.12)
                        }
                    }
                }
            }
        }
    }
}
