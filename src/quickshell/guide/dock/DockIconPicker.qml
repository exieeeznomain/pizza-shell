import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../reusables"
import "../../"
import "../../dock/DockIcons.js" as Icons

ColumnLayout {
    id: picker
    required property var ui
    readonly property bool ru: I18n.currentLang === "ru"
    readonly property var apps: Config.peekSetting("dock.apps", [])
    readonly property string style: Config.peekSetting("dock.iconStyle", "dark")
    readonly property var overrides: Config.peekSetting("dock.iconOverrides", {})
    property string selectedKey: ""
    property string search: ""
    readonly property var pack: Config.peekSetting("dock.packIcons", {})
    readonly property var installed: {
        const list = apps.slice();
        const seen = new Set(list.map(row => Icons.appKey(row)));
        for (const e of DesktopEntries.applications.values) {
            if (e.noDisplay || !e.id) continue;
            const row = { desktop_id: e.id, name: e.name, icon: e.icon || "", startup: e.startupClass || "" };
            const key = Icons.appKey(row);
            if (!seen.has(key)) { list.push(row); seen.add(key); }
        }
        return list;
    }
    readonly property var selected: installed.find(app => Icons.appKey(app) === selectedKey) || null
    readonly property var results: {
        const term = search.trim().toLowerCase();
        return term ? installed.filter(a => (a.name + " " + a.desktop_id).toLowerCase().includes(term)).slice(0, 12) : apps;
    }
    readonly property var examples: apps.filter(app => Icons.defaultArt(app)).slice(0, 3)
    Layout.fillWidth: true
    spacing: ui.s(8)

    function label(code) {
        const labels = ru ? {dark:"Тёмные", light:"Светлые", classic:"Классика", system:"Системные",
                             darkglass:"Тёмное стекло", lightglass:"Светлое стекло", extra:"Другой"}
                          : {dark:"Dark", light:"Light", classic:"Classic", system:"System",
                             darkglass:"Dark glass", lightglass:"Light glass", extra:"Alternate"};
        return labels[code] || code;
    }

    function choose(code) {
        if (!selected) return;
        const next = Object.assign({}, overrides);
        if (code) next[selectedKey] = code;
        else delete next[selectedKey];
        Config.setSetting("dock.iconOverrides", next);
    }

    component Caption: Text {
        font.family: ThemeBackend.sfProFont
        font.pixelSize: picker.ui.s(12)
        color: ThemeBackend.text
        elide: Text.ElideRight
    }

    component Sample: Image {
        required property var entry
        required property string variant
        readonly property string art: Icons.lookup(entry, variant, {}, Caching)
        property bool failed: false
        onArtChanged: failed = false
        onStatusChanged: if (status === Image.Error && art) failed = true
        source: art && !failed ? "file://" + art : AppMatcher.iconSource(entry.icon || "")
        fillMode: Image.PreserveAspectFit
        sourceSize: Qt.size(128, 128)
        asynchronous: true
        mipmap: true
        height: width
    }

    RowLayout {
        Layout.fillWidth: true
        Caption {
            Layout.fillWidth: true
            text: picker.ru ? "Значки дока" : "Dock icons"
            font.weight: Font.DemiBold
            font.pixelSize: picker.ui.s(13)
        }
        Caption {
            visible: Object.keys(picker.overrides).length > 0
            text: picker.ru ? "Сбросить исключения" : "Reset overrides"
            color: ThemeBackend.blue
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Config.setSetting("dock.iconOverrides", {})
            }
        }
    }

    GridLayout {
        Layout.fillWidth: true
        columns: width < picker.ui.s(440) ? 2 : 4
        columnSpacing: picker.ui.s(7)
        rowSpacing: columnSpacing
        Repeater {
            model: Icons.styles
            delegate: Rectangle {
                id: card
                required property string modelData
                readonly property bool chosen: picker.style === modelData
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.preferredHeight: picker.ui.s(76)
                radius: picker.ui.s(13)
                color: chosen ? "#26007aff" : Qt.alpha(ThemeBackend.text, hover.containsMouse ? 0.11 : 0.055)
                border.width: chosen ? 2 : 0
                border.color: "#0a84ff"
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: picker.ui.s(9)
                    spacing: picker.ui.s(2)
                    Repeater {
                        model: picker.examples
                        delegate: Sample {
                            required property var modelData
                            entry: modelData
                            variant: card.modelData
                            width: Math.min(picker.ui.s(37), (card.width - picker.ui.s(16)) / 3)
                        }
                    }
                }
                Caption {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: picker.ui.s(8)
                    text: picker.label(card.modelData)
                    font.weight: card.chosen ? Font.DemiBold : Font.Normal
                }
                MouseArea {
                    id: hover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Config.setSetting("dock.iconStyle", card.modelData)
                }
            }
        }
    }

    PackSearch { id: packSearch; ui: picker.ui; apps: picker.installed }

    Input {
        Layout.fillWidth: true
        implicitHeight: picker.ui.s(32)
        placeholderText: (picker.ru ? "Найти приложение" : "Find application") + " · " + picker.installed.length
        showClearButton: true
        text: picker.search
        onTextEdited: t => picker.search = t
        onCleared: picker.search = ""
    }

    Caption {
        visible: picker.installed.length > 0
        Layout.fillWidth: true
        text: picker.selected ? (picker.ru ? "Значок для " : "Icon for ") + picker.selected.name
                              : (picker.ru ? "Выберите приложение, чтобы изменить только его значок" : "Select an app to change just its icon")
        color: ThemeBackend.subtext0
    }

    Flow {
        Layout.fillWidth: true
        Layout.preferredHeight: childrenRect.height
        spacing: picker.ui.s(5)
        Repeater {
            model: picker.results
            delegate: Rectangle {
                id: pinned
                required property var modelData
                readonly property string key: Icons.appKey(modelData)
                width: picker.ui.s(46)
                height: width
                radius: picker.ui.s(11)
                color: picker.selectedKey === key ? "#400a84ff" : Qt.alpha(ThemeBackend.text, mouse.containsMouse ? 0.15 : 0.05)
                Sample {
                    anchors.centerIn: parent
                    width: picker.ui.s(38)
                    entry: pinned.modelData
                    variant: Icons.variantFor(pinned.modelData, picker.style, picker.overrides, picker.pack)
                }
                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: picker.selectedKey = picker.selectedKey === pinned.key ? "" : pinned.key
                }
            }
        }
    }

    OnlineIcons {
        indexedPacks: packSearch.results.length
        Layout.fillWidth: true
        ui: picker.ui
        app: picker.selected
        selectedId: picker.overrides[picker.selectedKey] || ""
        onChosen: (key, value) => {
            const next = Object.assign({}, picker.overrides);
            next[key] = value;
            Config.setSetting("dock.iconOverrides", next);
        }
    }

    Flow {
        visible: !!picker.selected
        Layout.fillWidth: true
        Layout.preferredHeight: childrenRect.height
        spacing: picker.ui.s(6)
        Repeater {
            model: picker.selected ? [""].concat(Icons.choices(picker.selected)) : []
            delegate: Rectangle {
                id: option
                required property string modelData
                width: picker.ui.s(88)
                height: picker.ui.s(70)
                radius: picker.ui.s(10)
                color: Qt.alpha(ThemeBackend.text, 0.06)
                border.width: (picker.overrides[picker.selectedKey] || "") === modelData ? 2 : 0
                border.color: "#0a84ff"
                Sample {
                    entry: picker.selected || ({})
                    variant: option.modelData || Icons.variantFor(entry, picker.style, {}, picker.pack)
                    width: picker.ui.s(38)
                    y: picker.ui.s(6)
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                Caption {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: picker.ui.s(48)
                    text: option.modelData ? picker.label(option.modelData) : (picker.ru ? "Как у дока" : "Use Dock")
                    font.pixelSize: picker.ui.s(11)
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: picker.choose(option.modelData)
                }
            }
        }
    }
}
