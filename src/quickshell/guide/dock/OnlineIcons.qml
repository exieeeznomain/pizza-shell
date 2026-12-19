import QtQuick
import QtQuick.Layouts
import "../../reusables/buttons"
import "../../reusables/inputs"
import Quickshell.Io
import "../../"
import "../../reusables"
import "../../dock/DockIcons.js" as Icons

ColumnLayout {
    id: online
    required property var ui
    required property int indexedPacks
    required property var app
    required property string selectedId
    signal chosen(string key, string value)
    readonly property bool ru: I18n.currentLang === "ru"
    property bool expanded: false
    property bool offline: false
    property string error: ""
    property var catalog: []
    property var loaded: ({})
    property int page: 0
    property int filter: 0
    property string query: ""
    readonly property int perPage: 12
    readonly property var matches: {
        const q = query.trim().toLowerCase();
        const style = ["", "dark", "light", "darkglass", "lightglass", "MacTahoe", "WhiteSur", "McMojave"][filter];
        const names = app ? [app.icon, app.desktop_id, app.name, Icons.defaultArt(app).split("/").pop()]
            .filter(Boolean).map(n => String(n).toLowerCase()) : [];
        const exact = [], other = [];
        for (const row of catalog) {
            if (style && style !== row.style && !(row.also || []).includes(style)) continue;
            const name = row.name.toLowerCase();
            const aliases = row.aliases || [];
            if (q && !name.includes(q) && !aliases.some(a => a.includes(q))) continue;
            const match = q ? name === q || aliases.includes(q)
                            : names.some(n => name === n || aliases.includes(n));
            (match ? exact : other).push(row);
        }
        return exact.concat(other);
    }
    readonly property var entries: matches.slice(page * perPage, (page + 1) * perPage)
    function command(action) {
        return ["python3", Caching.srcDir + "/scripts/system/dock_catalog.py", action, Caching.cacheDir, Caching.stateDir];
    }
    function refresh() {
        if (indexLoader.running) return;
        error = "";
        indexLoader.running = true;
    }
    function loadPage() {
        if (!visible || !expanded || !entries.length) return;
        if (previews.running) {
            previews.running = false;
            debounce.restart();
            return;
        }
        const keys = entries.map(e => e.key).filter(k => !loaded[k]);
        if (keys.length) {
            previews.command = command("preview").concat(keys);
            previews.running = true;
        }
    }
    onAppChanged: { page = 0; error = ""; query = ""; }
    onQueryChanged: page = 0
    onFilterChanged: page = 0
    onEntriesChanged: debounce.restart()
    onVisibleChanged: if (visible) debounce.restart()
    onIndexedPacksChanged: if (expanded) localIndex.running = true
    onExpandedChanged: if (expanded) {
        localIndex.running = true;
        refresh();
        debounce.restart();
    }
    Process {
        id: localIndex
        command: online.command("cached")
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text.trim()) return;
                const rows = JSON.parse(text).items;
                if (rows.length > online.catalog.length) online.catalog = rows;
            }
        }
    }
    Timer { id: debounce; interval: 300; onTriggered: online.loadPage() }
    Process {
        id: indexLoader
        command: online.command("index")
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const result = JSON.parse(text);
                    online.offline = result.offline;
                    online.page = 0;
                    online.catalog = result.items;
                } catch (_) {
                    online.error = online.ru ? "Каталог недоступен" : "Catalog unavailable";
                }
            }
        }
    }
    Process {
        id: previews
        stdout: SplitParser {
            onRead: line => {
                if (!line) return;
                const result = JSON.parse(line);
                online.loaded = Object.assign({}, online.loaded, { [result.key]: result.ready });
            }
        }
    }
    Process {
        id: install
        property string targetKey
        property string iconId
        onExited: code => {
            if (code === 0) online.chosen(targetKey, iconId);
            else online.error = online.ru ? "Не удалось сохранить значок" : "Could not save icon";
        }
    }
    visible: !!app
    spacing: ui.s(6)

    RowLayout {
        Layout.fillWidth: true
        ClickButton {
            implicitHeight: online.ui.s(28)
            buttonText: online.expanded ? (online.ru ? "Скрыть каталог" : "Hide catalog") : (online.ru ? "Онлайн-каталог" : "Online catalog")
            onClicked: online.expanded = !online.expanded
        }
        Text {
            Layout.fillWidth: true
            text: online.error || (indexLoader.running && !online.catalog.length ? (online.ru ? "Загрузка…" : "Loading…")
                  : (online.ru ? "Значков · " : "Icons · ") + online.catalog.length + (online.offline ? " · offline" : ""))
            font.pixelSize: online.ui.s(11)
            color: ThemeBackend.subtext0
            elide: Text.ElideRight
        }
        ClickButton {
            visible: online.expanded
            implicitHeight: online.ui.s(28)
            buttonText: online.ru ? "Обновить" : "Refresh"
            enabled: !indexLoader.running
            onClicked: online.refresh()
        }
    }
    ColumnLayout {
        visible: online.expanded
        Layout.fillWidth: true
        RowLayout {
            Layout.fillWidth: true
            Input {
                Layout.fillWidth: true
                implicitHeight: online.ui.s(30)
                text: online.query
                placeholderText: online.ru ? "Поиск по всему каталогу" : "Search all icons"
                showClearButton: true
                onTextEdited: t => online.query = t
                onCleared: online.query = ""
            }
            Dropdown {
                options: (online.ru ? ["Все стили", "Тёмные", "Светлые", "Тёмное стекло", "Светлое стекло"] : ["All styles", "Dark", "Light", "Clear Dark", "Clear Light"]).concat(["MacTahoe", "WhiteSur", "McMojave"])
                currentIndex: online.filter
                fuzzySearch: false
                onSelected: i => online.filter = i
            }
        }
        GridLayout {
            Layout.fillWidth: true
            columns: width < online.ui.s(430) ? 3 : 6
            Repeater {
                model: online.entries
                delegate: Rectangle {
                    id: tile
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.preferredHeight: online.ui.s(88)
                    radius: online.ui.s(10)
                    color: Qt.alpha(ThemeBackend.text, hit.containsMouse ? 0.14 : 0.06)
                    border.width: online.selectedId === modelData.key ? 2 : 0
                    border.color: "#0a84ff"
                    Image {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: online.ui.s(3)
                        width: online.ui.s(51)
                        height: width
                        asynchronous: true
                        mipmap: true
                        sourceSize: Qt.size(128,128)
                        source: online.loaded[tile.modelData.key] ? "file://" + Caching.cacheDir + "/dock-icons/" + tile.modelData.key + ".png" : ""
                    }
                    Text {
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: -online.ui.s(16)
                        visible: !online.loaded[tile.modelData.key]
                        text: online.loaded[tile.modelData.key] === false ? "↻" : "…"
                        color: ThemeBackend.text
                    }
                    Text {
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: online.ui.s(5)
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: tile.modelData.name + "\n" + tile.modelData.style + (tile.modelData.version ? " · " + tile.modelData.version : "")
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        font.pixelSize: online.ui.s(10)
                        color: ThemeBackend.text
                    }
                    MouseArea {
                        id: hit
                        anchors.fill: parent
                        enabled: !install.running
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (!online.loaded[tile.modelData.key]) { online.loadPage(); return; }
                            online.error = "";
                            install.targetKey = Icons.appKey(online.app);
                            install.iconId = tile.modelData.key;
                            install.command = online.command("install").concat([install.iconId]);
                            install.running = true;
                        }
                    }
                }
            }
        }
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            ClickButton { buttonText: "‹"; enabled: online.page > 0; onClicked: online.page-- }
            Text {
                text: online.matches.length ? online.matches.length + "  ·  " + (online.page+1) + " / " + Math.ceil(online.matches.length / online.perPage) : (online.ru ? "Нет результатов" : "No results")
                color: ThemeBackend.text
                font.pixelSize: online.ui.s(12)
            }
            ClickButton { buttonText: "›"; enabled: (online.page + 1) * online.perPage < online.matches.length; onClicked: online.page++ }
        }
    }
}
