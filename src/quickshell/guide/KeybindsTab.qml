import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "ShortcutKeys.js" as ShortcutKeys
import "../"
import "../reusables"
import "../reusables/guide"
import "../reusables/buttons"

GuideTab {
    id: keybindsTabRoot

    readonly property bool isRu: typeof I18n !== "undefined" && I18n.currentLang === "ru"
    readonly property string activeCompositor: typeof Compositor !== "undefined" ? Compositor.name : "niri"
    readonly property string keybindsPath: {
        const home = Quickshell.env("HOME");
        if (activeCompositor === "hyprland") return home + "/.config/hypr/pizza-shell.conf";
        if (activeCompositor === "mango") return home + "/.config/mango/pizza-shell.conf";
        if (activeCompositor === "sway") return home + "/.config/sway/pizza-shell.conf";
        return home + "/.config/niri/config/keybinds.kdl";
    }
    property string searchQuery: ""
    onSearchQueryChanged: cancelEdit()
    property var parsedSections: []
    property int editLine: -1
    property string editError: ""

    property string captured: ""
    property var recorder: null
    readonly property bool recording: editLine >= 0 && visible && !!recorder && recorder.activeFocus && !saveProcess.running

    ShortcutInhibitor {
        window: keybindsTabRoot.QsWindow.window
        enabled: keybindsTabRoot.recording
        onCancelled: keybindsTabRoot.cancelEdit()
    }

    function cancelEdit() {
        editLine = -1;
        recorder = null;
        captured = "";
        editError = "";
    }

    function capture(event) {
        event.accepted = true;
        if (event.isAutoRepeat) return;
        const key = event.key;
        if (key === Qt.Key_Escape && !event.modifiers) {
            cancelEdit();
            return;
        }
        if ([Qt.Key_Control, Qt.Key_Shift, Qt.Key_Alt, Qt.Key_Meta, Qt.Key_Super_L, Qt.Key_Super_R, Qt.Key_AltGr].includes(key)) return;
        captured = ShortcutKeys.combination(key, event.modifiers);
        editError = captured ? "" : (isRu ? "Клавиша не поддерживается" : "Unsupported key");
    }

    function applyShortcut(row, value) {
        if (saveProcess.running || !value) return;
        editError = "";
        saveProcess.command = ["python3", Caching.srcDir + "/scripts/system/edit_keybind.py",
                               keybindsPath, String(row.lineNumber), row.original, value.trim()];
        saveProcess.running = true;
    }

    Process {
        id: saveProcess
        onExited: code => {
            if (code === 0) {
                keybindsTabRoot.cancelEdit();
                keybindsFile.reload();
            } else if (code === 3) {
                editError = isRu ? "Неверное или занятое сочетание" : "Invalid or conflicting shortcut";
            } else {
                editError = isRu ? "Не удалось сохранить. Обнови список" : "Save failed. Refresh the list";
            }
        }
    }

    FileView {
        id: keybindsFile
        path: keybindsTabRoot.keybindsPath
        watchChanges: true
        onLoaded: keybindsTabRoot.parseKdl(text())
        onFileChanged: { keybindsTabRoot.cancelEdit(); reload(); }
    }

    onVisibleChanged: {
        if (visible) keybindsFile.reload();
        else cancelEdit();
    }

    function friendlyCategory(raw) {
        const s = raw.trim().toLowerCase();
        if (!keybindsTabRoot.isRu) return raw.trim();
        if (s.indexOf("app") >= 0) return "Приложения";
        if (s.indexOf("control") >= 0 || s.indexOf("panel") >= 0) return "Панели и оболочка";
        if (s.indexOf("window") >= 0) return "Управление окнами";
        if (s.indexOf("column") >= 0 || s.indexOf("size") >= 0) return "Размеры окон";
        if (s.indexOf("nav") >= 0 || s.indexOf("focus") >= 0) return "Навигация и фокус";
        if (s.indexOf("workspace") >= 0) return "Рабочие столы";
        if (s.indexOf("screenshot") >= 0) return "Скриншоты";
        if (s.indexOf("power") >= 0 || s.indexOf("lock") >= 0) return "Питание и блокировка";
        if (s.indexOf("audio") >= 0 || s.indexOf("media") >= 0) return "Звук и медиа";
        if (s.indexOf("bright") >= 0) return "Яркость";
        return raw.trim();
    }

    function friendlyAction(actionRaw) {
        const a = actionRaw.trim();
        const ru = keybindsTabRoot.isRu;
        if (a.includes("appSwitcher")) return a.includes("previous")
            ? (ru ? "Предыдущее приложение" : "Previous application")
            : (ru ? "Следующее приложение" : "Next application");
        if (a.indexOf("launcher") >= 0) return ru ? "Открыть Spotlight" : "Toggle Spotlight";
        if (a.indexOf("clipboard") >= 0) return ru ? "Буфер обмена" : "Toggle Clipboard";
        if (a.indexOf("wallpaper") >= 0) return ru ? "Выбор обоев" : "Wallpaper Picker";
        if (a.indexOf("settings") >= 0) return ru ? "Открыть настройки" : "Open Settings";
        if (a.indexOf("network") >= 0) return ru ? "Сеть и Wi-Fi" : "Network Panel";
        if (a.indexOf("volume") >= 0 && a.indexOf("toggle") >= 0) return ru ? "Панель громкости" : "Volume Panel";
        if (a.indexOf("calendar") >= 0) return ru ? "Календарь" : "Calendar";
        if (a.indexOf("\"reload\"") >= 0) return ru ? "Перезагрузить оболочку" : "Reload Shell";
        if (a.indexOf("screenshot") >= 0 && a.indexOf("--edit") >= 0 && a.indexOf("--full") >= 0) return ru ? "Скриншот всего экрана + редактор" : "Fullscreen Screenshot + Edit";
        if (a.indexOf("screenshot") >= 0 && a.indexOf("--full") >= 0) return ru ? "Скриншот всего экрана" : "Fullscreen Screenshot";
        if (a.indexOf("screenshot") >= 0 && a.indexOf("--edit") >= 0) return ru ? "Скриншот области + редактор" : "Region Screenshot + Edit";
        if (a.indexOf("screenshot") >= 0) return ru ? "Скриншот области" : "Region Screenshot";
        if (a.indexOf("\"lock\"") >= 0) return ru ? "Экран блокировки" : "Lock Screen";
        if (a.indexOf("kitty") >= 0) return ru ? "Терминал Kitty" : "Terminal (Kitty)";
        if (a.indexOf("close-window") >= 0) return ru ? "Закрыть окно" : "Close Window";
        if (a.indexOf("maximize-column") >= 0) return ru ? "Развернуть колонку" : "Maximize Column";
        if (a.indexOf("fullscreen-window") >= 0) return ru ? "На весь экран" : "Fullscreen Window";
        if (a.indexOf("toggle-window-floating") >= 0) return ru ? "Плавающий режим окна" : "Toggle Floating Window";
        if (a.indexOf("maximize-window-to-edges") >= 0) return ru ? "Растянуть окно по краям" : "Maximize to Edges";
        if (a.indexOf("toggle-overview") >= 0) return ru ? "Обзор рабочих столов" : "Toggle Overview";
        if (a.indexOf("focus-column-left") >= 0) return ru ? "Фокус влево" : "Focus Left";
        if (a.indexOf("focus-column-right") >= 0) return ru ? "Фокус вправо" : "Focus Right";
        if (a.indexOf("focus-window-or-workspace-up") >= 0) return ru ? "Фокус вверх" : "Focus Up";
        if (a.indexOf("focus-window-or-workspace-down") >= 0) return ru ? "Фокус вниз" : "Focus Down";
        if (a.indexOf("move-column-left") >= 0) return ru ? "Переместить окно влево" : "Move Left";
        if (a.indexOf("move-column-right") >= 0) return ru ? "Переместить окно вправо" : "Move Right";
        if (a.indexOf("move-column-to-workspace-up") >= 0) return ru ? "Переместить на стол выше" : "Move Workspace Up";
        if (a.indexOf("move-column-to-workspace-down") >= 0) return ru ? "Переместить на стол ниже" : "Move Workspace Down";
        if (a.indexOf("play-pause") >= 0) return ru ? "Воспроизведение / Пауза" : "Play / Pause";
        if (a.indexOf("previous") >= 0) return ru ? "Предыдущий трек" : "Previous Track";
        if (a.indexOf("next") >= 0) return ru ? "Следующий трек" : "Next Track";
        if (a.indexOf("mute-toggle") >= 0) return ru ? "Выключить звук" : "Toggle Mute";
        if (a.indexOf("mic-toggle") >= 0) return ru ? "Выключить микрофон" : "Toggle Mic Mute";
        if (a.indexOf("\"volume\" \"raise\"") >= 0) return ru ? "Увеличить громкость" : "Volume Up";
        if (a.indexOf("\"volume\" \"lower\"") >= 0) return ru ? "Уменьшить громкость" : "Volume Down";
        if (a.indexOf("\"brightness\" \"raise\"") >= 0) return ru ? "Увеличить яркость" : "Brightness Up";
        if (a.indexOf("\"brightness\" \"lower\"") >= 0) return ru ? "Уменьшить яркость" : "Brightness Down";
        let wsMove = a.match(/"workspace"\s+"(\d+)"\s+"move"/);
        if (wsMove) return (ru ? "Перенести окно на стол " : "Move to Workspace ") + wsMove[1];
        let wsGo = a.match(/"workspace"\s+"(\d+)"/);
        if (wsGo) return (ru ? "Переключиться на стол " : "Switch to Workspace ") + wsGo[1];
        return a;
    }

    function parseKdl(rawText) {
        const lines = String(rawText || "").split("\n");
        let sections = [];
        let current = { title: keybindsTabRoot.isRu ? "Основные" : "General", items: [] };

        for (let i = 0; i < lines.length; i++) {
            const line = lines[i].trim();
            if (line === "" || line === "binds {" || line === "}") continue;
            if (line.startsWith("//") || line.startsWith("#")) {
                if (current.items.length > 0) sections.push(current);
                current = { title: friendlyCategory(line.replace(/^(\/\/|#)\s*/, "")), items: [] };
                continue;
            }
            if (keybindsTabRoot.activeCompositor === "hyprland" || keybindsTabRoot.activeCompositor === "mango") {
                const mh = line.match(/^bind[a-z]*\s*=\s*([^,]+),\s*([^,]+),\s*(.+)$/);
                if (mh) {
                    const mods = mh[1].trim().replace(/\s+/g, "+");
                    const key = mh[2].trim();
                    const combo = mods !== "" ? (mods + "+" + key) : key;
                    const act = mh[3].trim();
                    current.items.push({ combo: combo, keys: combo.split("+"), title: friendlyAction(act), rawAction: act });
                }
                continue;
            }
            if (keybindsTabRoot.activeCompositor === "sway") {
                const ms = line.match(/^bindsym(?:\s+--[a-z-]+)*\s+(\S+)\s+(.+)$/);
                if (ms) {
                    const combo = ms[1].trim();
                    const act = ms[2].trim();
                    current.items.push({ combo: combo, keys: combo.split("+"), title: friendlyAction(act), rawAction: act });
                }
                continue;
            }
            const m = line.match(/^([A-Za-z0-9_+]+)(?:\s+[^\{]+)?\s*\{\s*(.+?)\s*;?\s*\}$/);
            if (m) {
                const combo = m[1];
                const act = m[2].replace(/;\s*$/, "").trim();
                current.items.push({
                    lineNumber: i, original: lines[i],
                    combo: combo,
                    keys: combo.split("+"),
                    title: friendlyAction(act),
                    rawAction: act
                });
            }
        }
        if (current.items.length > 0) sections.push(current);
        parsedSections = sections;
    }

    readonly property var filteredSections: {
        const q = searchQuery.trim().toLowerCase();
        if (q === "") return parsedSections;
        let out = [];
        for (let i = 0; i < parsedSections.length; i++) {
            const sec = parsedSections[i];
            let hits = [];
            for (let j = 0; j < sec.items.length; j++) {
                const it = sec.items[j];
                if (it.combo.toLowerCase().indexOf(q) >= 0 ||
                    it.title.toLowerCase().indexOf(q) >= 0 ||
                    it.rawAction.toLowerCase().indexOf(q) >= 0 ||
                    sec.title.toLowerCase().indexOf(q) >= 0) {
                    hits.push(it);
                }
            }
            if (hits.length > 0) out.push({ title: sec.title, items: hits });
        }
        return out;
    }

    GuideScrollView {
        rootObj: keybindsTabRoot.rootObj

        RowLayout {
            Layout.fillWidth: true
            spacing: rootObj.s(10)

            Input {
                Layout.fillWidth: true
                implicitHeight: rootObj.s(30)
                placeholderText: keybindsTabRoot.isRu ? "Поиск по горячим клавишам..." : "Search keybinds..."
                showClearButton: true
                text: keybindsTabRoot.searchQuery
                onTextEdited: function(t) { keybindsTabRoot.searchQuery = t; }
                onCleared: keybindsTabRoot.searchQuery = ""
            }

            ClickButton {
                implicitHeight: rootObj.s(28)
                buttonText: keybindsTabRoot.isRu ? "Обновить" : "Refresh"
                buttonIcon: "󰑐"
                onClicked: keybindsFile.reload()
            }

            ClickButton {
                implicitHeight: rootObj.s(28)
                buttonText: "keybinds.kdl"
                buttonIcon: "󰈔"
                onClicked: AppMatcher.execDetached(["xdg-open", keybindsTabRoot.keybindsPath])
            }
        }

        Repeater {
            model: keybindsTabRoot.filteredSections
            delegate: ColumnLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: rootObj.s(6)

                Text {
                    text: modelData.title
                    font.family: ThemeBackend.sfProFont
                    font.weight: Font.DemiBold
                    font.pixelSize: rootObj.s(13)
                    color: ThemeBackend.text
                    Layout.leftMargin: rootObj.s(4)
                }

                SettingsBlob {
                    Repeater {
                        model: modelData.items
                        delegate: ColumnLayout {
                            required property var modelData
                            required property int index
                            Layout.fillWidth: true
                            spacing: 0

                            Rectangle {
                                visible: index > 0
                                Layout.fillWidth: true
                                Layout.leftMargin: rootObj.s(14)
                                Layout.rightMargin: rootObj.s(14)
                                Layout.preferredHeight: 1
                                color: ThemeBackend.isLight ? Qt.rgba(0, 0, 0, 0.07) : Qt.rgba(1, 1, 1, 0.08)
                            }

                            RowLayout {
                                id: bindRow
                                readonly property bool editing: keybindsTabRoot.editLine === modelData.lineNumber
                                Layout.fillWidth: true
                                Layout.leftMargin: rootObj.s(14)
                                Layout.rightMargin: rootObj.s(14)
                                Layout.topMargin: rootObj.s(9)
                                Layout.bottomMargin: rootObj.s(9)
                                spacing: rootObj.s(10)

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: rootObj.s(2)
                                    Text {
                                        text: modelData.title
                                        font.family: ThemeBackend.sfProFont
                                        font.pixelSize: rootObj.s(13)
                                        color: ThemeBackend.text
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }
                                    Text {
                                        text: bindRow.editing && keybindsTabRoot.editError ? keybindsTabRoot.editError : modelData.rawAction
                                        font.family: ThemeBackend.sfProFont
                                        font.pixelSize: rootObj.s(11)
                                        color: ThemeBackend.subtext0
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }
                                }

                                Rectangle {
                                    visible: bindRow.editing
                                    Layout.preferredWidth: rootObj.s(160)
                                    Layout.preferredHeight: rootObj.s(28)
                                    radius: rootObj.s(6)
                                    color: ThemeBackend.surface1
                                    id: shortcutInput
                                    border.width: activeFocus ? 1 : 0
                                    border.color: ThemeBackend.mauve
                                    Keys.onShortcutOverride: event => event.accepted = true
                                    Keys.onPressed: event => keybindsTabRoot.capture(event)
                                    Text {
                                        anchors.fill: parent
                                        anchors.margins: rootObj.s(4)
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                        font.pixelSize: rootObj.s(12)
                                        minimumPixelSize: 9
                                        fontSizeMode: Text.HorizontalFit
                                        color: ThemeBackend.text
                                        text: keybindsTabRoot.captured || (keybindsTabRoot.isRu ? "Нажмите сочетание" : "Press shortcut")
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        onClicked: shortcutInput.forceActiveFocus()
                                    }
                                }

                                Row {
                                    visible: !bindRow.editing
                                    spacing: rootObj.s(4)
                                    Repeater {
                                        model: modelData.keys
                                        delegate: Rectangle {
                                            required property string modelData
                                            height: rootObj.s(22)
                                            width: keyLabel.implicitWidth + rootObj.s(12)
                                            radius: rootObj.s(6)
                                            color: ThemeBackend.isLight ? "#F2F2F7" : "#3A3A3D"
                                            border.width: 1
                                            border.color: ThemeBackend.isLight ? Qt.rgba(0, 0, 0, 0.08) : Qt.rgba(1, 1, 1, 0.12)
                                            Text {
                                                id: keyLabel
                                                anchors.centerIn: parent
                                                text: modelData
                                                font.family: ThemeBackend.sfProFont
                                                font.weight: Font.Medium
                                                font.pixelSize: rootObj.s(11)
                                                color: ThemeBackend.text
                                            }
                                        }
                                    }
                                }
                                ClickButton {
                                    visible: keybindsTabRoot.activeCompositor === "niri"
                                    enabled: !saveProcess.running && (!bindRow.editing || keybindsTabRoot.captured !== "")
                                    implicitHeight: rootObj.s(27)
                                    buttonText: bindRow.editing ? (keybindsTabRoot.isRu ? "Сохранить" : "Save")
                                                                : (keybindsTabRoot.isRu ? "Изменить" : "Edit")
                                    onClicked: {
                                        if (bindRow.editing) {
                                            keybindsTabRoot.applyShortcut(modelData, keybindsTabRoot.captured);
                                            return;
                                        }
                                        keybindsTabRoot.editError = "";
                                        keybindsTabRoot.editLine = modelData.lineNumber;
                                        keybindsTabRoot.captured = "";
                                        keybindsTabRoot.recorder = shortcutInput;
                                        shortcutInput.forceActiveFocus();
                                    }
                                }
                                ClickButton {
                                    visible: bindRow.editing
                                    enabled: !saveProcess.running
                                    implicitHeight: rootObj.s(27)
                                    buttonText: "×"
                                    onClicked: keybindsTabRoot.cancelEdit()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
