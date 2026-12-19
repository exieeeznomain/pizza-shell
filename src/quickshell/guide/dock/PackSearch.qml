import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../../"
import "../../reusables"
import "../../dock/DockIcons.js" as Icons

ColumnLayout {
    id: packs
    property bool scanned: false
    Timer {
        interval: 350
        running: packs.visible && packs.apps.length > 0 && !packs.scanned
        onTriggered: packs.scan(false)
    }
    required property var apps
    required property var ui
    readonly property bool ru: I18n.currentLang === "ru"
    property var results: []
    property string error: ""
    Layout.fillWidth: true

    function scan(refresh) {
        if (worker.running) return;
        scanned = true;
        error = "";
        results = [];
        worker.command = ["python3", Caching.srcDir + "/scripts/system/dock_packs.py",
                          Caching.cacheDir, Caching.stateDir, refresh ? "refresh" : "scan"];
        worker.running = true;
    }

    Process {
        id: worker
        stdinEnabled: true
        onStarted: {
            const rows = packs.apps.map(app => ({
                key: Icons.appKey(app),
                names: [app.icon, app.desktop_id, app.startup, app.name].filter(v => !!v)
            }));
            write(JSON.stringify(rows) + "\n");
        }
        stdout: SplitParser {
            onRead: line => {
                if (!line) return;
                const data = JSON.parse(line);
                if (data.error) {
                    packs.error = (packs.ru ? "Не удалось загрузить " : "Could not fetch ") + data.name;
                    return;
                }
                packs.results = packs.results.concat([data]);
            }
        }
        onExited: code => {
            if (code === 2) packs.error = packs.ru ? "Нужен rsvg-convert из librsvg" : "Install librsvg for rsvg-convert";
            else if (code !== 0) packs.error = packs.ru ? "Не удалось проверить наборы" : "Could not check packs";
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Text {
            Layout.fillWidth: true
            font.family: ThemeBackend.sfProFont
            font.pixelSize: packs.ui.s(12)
            color: ThemeBackend.text
            wrapMode: Text.Wrap
            text: worker.running ? (packs.ru ? "Сопоставляю значки…" : "Matching icons…")
                  : (packs.ru ? "Наборы для всех приложений" : "Packs for all apps") + " · " + packs.apps.length
        }
        ClickButton {
            implicitHeight: packs.ui.s(29)
            enabled: !worker.running
            buttonText: packs.results.length ? (packs.ru ? "Обновить" : "Refresh") : (packs.ru ? "Найти наборы" : "Find packs")
            onClicked: packs.scan(packs.results.length > 0)
        }
    }
    Text {
        visible: text !== ""
        text: packs.error
        font.pixelSize: packs.ui.s(12)
        color: ThemeBackend.red
    }
    Repeater {
        model: packs.results
        delegate: Rectangle {
            id: packRow
            required property var modelData
            readonly property var matched: Object.keys(modelData.matches)
            readonly property bool current: Config.peekSetting("dock.iconStyle", "dark") === modelData.name
            Layout.fillWidth: true
            Layout.preferredHeight: packs.ui.s(58)
            radius: packs.ui.s(12)
            color: current ? "#26007aff" : Qt.alpha(ThemeBackend.text, 0.06)
            RowLayout {
                anchors.fill: parent
                anchors.margins: packs.ui.s(9)
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Text {
                        text: packRow.modelData.name + (packRow.modelData.offline ? " · offline" : "")
                        font { pixelSize: packs.ui.s(13); weight: Font.DemiBold }
                        color: ThemeBackend.text
                    }
                    Text {
                        text: packRow.matched.length + (packs.ru ? " из " : " of ") + packs.apps.length
                        font.pixelSize: packs.ui.s(11)
                        color: ThemeBackend.subtext0
                    }
                }
                Repeater {
                    model: packs.apps.map(app => Icons.appKey(app)).filter(key => !!packRow.modelData.matches[key]).slice(0, packRow.width > packs.ui.s(460) ? 5 : 2)
                    delegate: Image {
                        required property string modelData
                        Layout.preferredWidth: packs.ui.s(35)
                        Layout.preferredHeight: packs.ui.s(35)
                        source: "file://" + Caching.stateDir + "/dock-icons/" + packRow.modelData.matches[modelData] + ".png"
                        mipmap: true
                    }
                }
                ClickButton {
                    implicitHeight: packs.ui.s(28)
                    enabled: packRow.matched.length > 0
                    buttonText: packRow.current ? (packs.ru ? "Обновить значки" : "Reapply") : (packs.ru ? "Применить" : "Apply")
                    onClicked: Config.updateJsonBulk({"dock.iconStyle": packRow.modelData.name, "dock.packIcons": packRow.modelData.matches})
                }
            }
        }
    }
}
