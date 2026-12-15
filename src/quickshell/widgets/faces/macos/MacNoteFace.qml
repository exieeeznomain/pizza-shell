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

    property real minWidth: 160
    property real minHeight: 160
    property real maxWidth: 480
    property real maxHeight: 480
    property real minAspect: 0.7
    property real maxAspect: 1.8
    property bool isRound: false

    readonly property real cardRadius: Math.min(28, Math.min(width, height) * 0.14)
    property var notesList: []
    property bool editing: false
    readonly property bool wantsKeyboardFocus: !previewMode && editing
    property string noteTitle: ""
    property string noteBody: ""
    property string noteTime: ""

    function applyFirstNote() {
        if (Array.isArray(notesList) && notesList.length > 0) {
            const first = notesList[0];
            noteTitle = first.title ? String(first.title) : (I18n.currentLang === "ru" ? "Заметка" : "Note");
            noteBody = first.content ? String(first.content) : "";
            noteTime = first.updatedAt ? Qt.formatDateTime(new Date(first.updatedAt), "dd.MM.yyyy, HH:mm") : "";
        } else {
            noteTitle = I18n.currentLang === "ru" ? "Заметка" : "Note";
            noteBody = "";
            noteTime = "";
        }
    }

    function saveNote(newTitle, newBody) {
        let list = Array.isArray(notesList) ? notesList.slice() : [];
        const nowMs = Date.now();
        if (list.length > 0) {
            list[0] = Object.assign({}, list[0], {
                title: newTitle,
                content: newBody,
                updatedAt: nowMs
            });
        } else {
            list.unshift({
                id: "note_" + nowMs,
                title: newTitle,
                content: newBody,
                updatedAt: nowMs
            });
        }
        notesList = list;
        applyFirstNote();
        const payload = JSON.stringify(list, null, 2);
        const path = Caching.stateDir + "/quickactions/notes.json";
        Quickshell.execDetached(["bash", "-c", "mkdir -p \"$(dirname \"$1\")\" && printf '%s' \"$2\" > \"$1\"", "_", path, payload]);
    }

    FileView {
        id: notesFile
        path: Caching.stateDir + "/quickactions/notes.json"
        watchChanges: !root.previewMode
        onFileChanged: reload()
        onLoaded: {
            try {
                const raw = typeof text === "function" ? text() : text;
                const parsed = JSON.parse(raw);
                root.notesList = Array.isArray(parsed) ? parsed : [];
            } catch (e) {
                root.notesList = [];
            }
            if (!root.editing) root.applyFirstNote();
        }
        onLoadFailed: {
            root.notesList = [];
            if (!root.editing) root.applyFirstNote();
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: root.cardRadius
        clip: true
        color: ThemeBackend.liquidGlass ? "transparent" : Qt.alpha(ThemeBackend.surface0, ThemeBackend.elementOpacity * root.surfaceOpacity)

        WallpaperBlur {
            z: -1
            anchors.fill: parent
            opacity: root.surfaceOpacity
            radius: parent.radius
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.max(30, root.height * 0.21)
                topLeftRadius: root.cardRadius
                topRightRadius: root.cardRadius
                color: Qt.alpha(ThemeBackend.mauve, ThemeBackend.liquidGlass ? 0.28 : 0.22)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Math.max(12, root.width * 0.08)
                    anchors.rightMargin: Math.max(12, root.width * 0.08)
                    spacing: 6

                    TextInput {
                        id: titleInput
                        Layout.fillWidth: true
                        visible: root.editing
                        text: root.noteTitle
                        font.family: ThemeBackend.fontFamily
                        font.weight: Font.Bold
                        font.pixelSize: Math.max(12, Math.min(18, root.height * 0.085))
                        color: ThemeBackend.text
                        clip: true
                        onAccepted: bodyInput.forceActiveFocus()
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: !root.editing
                        text: root.noteTitle || (I18n.currentLang === "ru" ? "Заметка" : "Note")
                        font.family: ThemeBackend.fontFamily
                        font.weight: Font.Bold
                        font.pixelSize: Math.max(12, Math.min(18, root.height * 0.085))
                        color: ThemeBackend.text
                        elide: Text.ElideRight
                    }

                    Text {
                        visible: !root.previewMode
                        text: root.editing ? "󰄬" : "󰏫"
                        font.family: ThemeBackend.iconFont
                        font.pixelSize: Math.max(12, Math.min(16, root.height * 0.075))
                        color: ThemeBackend.text
                        opacity: editBtnMa.containsMouse ? 1.0 : 0.65

                        MouseArea {
                            id: editBtnMa
                            anchors.fill: parent
                            anchors.margins: -6
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (root.editing) {
                                    root.editing = false;
                                    root.saveNote(titleInput.text, bodyInput.text);
                                } else {
                                    root.editing = true;
                                    titleInput.text = root.noteTitle;
                                    bodyInput.text = root.noteBody;
                                    Qt.callLater(() => bodyInput.forceActiveFocus());
                                }
                            }
                        }
                    }
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.margins: Math.max(12, root.width * 0.08)

                TextEdit {
                    id: bodyInput
                    anchors.fill: parent
                    visible: root.editing
                    text: root.noteBody
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: Math.max(11, Math.min(15, root.height * 0.072))
                    color: ThemeBackend.text
                    wrapMode: TextEdit.Wrap
                    clip: true
                    Keys.onEscapePressed: {
                        root.editing = false;
                        root.applyFirstNote();
                    }
                }

                Text {
                    anchors.fill: parent
                    visible: !root.editing
                    text: root.noteBody !== "" ? root.noteBody : (I18n.currentLang === "ru" ? "Нажмите 󰏫, чтобы добавить заметку" : "Click 󰏫 to write a note")
                    font.family: ThemeBackend.fontFamily
                    font.pixelSize: Math.max(11, Math.min(15, root.height * 0.072))
                    color: root.noteBody !== "" ? ThemeBackend.subtext1 : ThemeBackend.subtext0
                    opacity: root.noteBody !== "" ? 1.0 : 0.65
                    wrapMode: Text.WordWrap
                    elide: Text.ElideRight
                    lineHeight: 1.25

                    MouseArea {
                        anchors.fill: parent
                        enabled: !root.previewMode
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.editing = true;
                            titleInput.text = root.noteTitle;
                            bodyInput.text = root.noteBody;
                            bodyInput.forceActiveFocus();
                        }
                    }
                }
            }

            Text {
                visible: root.noteTime !== "" && !root.editing
                Layout.fillWidth: true
                Layout.leftMargin: Math.max(12, root.width * 0.08)
                Layout.rightMargin: Math.max(12, root.width * 0.08)
                Layout.bottomMargin: Math.max(10, root.height * 0.06)
                text: root.noteTime
                font.family: ThemeBackend.fontFamily
                font.pixelSize: Math.max(9, Math.min(11, root.height * 0.05))
                color: ThemeBackend.subtext0
                opacity: 0.65
                elide: Text.ElideRight
            }
        }
    }
}
