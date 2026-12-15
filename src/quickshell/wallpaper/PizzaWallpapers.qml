import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import "../"
import "../reusables"

Item {
    id: root
    focus: true
    signal dismissRequested()

    readonly property bool isDark: !ThemeBackend.isLight
    readonly property bool isRu: I18n.currentLang === "ru"
    readonly property bool handlesEscape: false

    function handleEscape() {
        if (ctxMenu.visible) {
            ctxMenu.visible = false;
            return true;
        }
        return false;
    }

    property string activeTab: "all" // "all", "macos", "fav", "hist", "video"
    property string query: ""
    property var allItems: []
    property var macosItems: []
    property var filteredItems: []
    property string currentName: ""
    property var historyList: []

    property var ctxTarget: null
    property real ctxX: 0
    property real ctxY: 0

    implicitWidth: 900
    implicitHeight: 540

    function refreshList() {
        listProc.running = true;
    }

    function applyFilter() {
        const q = query.trim().toLowerCase();
        let out = [];
        if (activeTab === "macos") {
            for (let i = 0; i < macosItems.length; i++) {
                const it = macosItems[i];
                if (q === "" || it.name.toLowerCase().indexOf(q) >= 0) {
                    out.push(it);
                }
            }
        } else if (activeTab === "hist") {
            for (let h = 0; h < historyList.length; h++) {
                const hn = historyList[h];
                const found = allItems.find(it => it.name === hn);
                if (found && (q === "" || found.name.toLowerCase().indexOf(q) >= 0)) {
                    out.push(found);
                }
            }
        } else {
            for (let i = 0; i < allItems.length; i++) {
                const it = allItems[i];
                if (q !== "" && it.name.toLowerCase().indexOf(q) < 0) continue;
                if (activeTab === "fav" && !it.isFav) continue;
                if (activeTab === "video" && !it.isVideo) continue;
                out.push(it);
            }
        }
        filteredItems = out;
    }

    function applyWallpaper(item) {
        if (!item) return;
        currentName = item.name;
        Wallpaper.setWallpaper("all", item.path, "fade");
        historyList = [item.name].concat(historyList.filter(x => x !== item.name)).slice(0, 80);
        Quickshell.execDetached(["sh", "-c", "mkdir -p ~/.cache/serpantinum/wallpaper && grep -vxF \"$1\" ~/.cache/serpantinum/wallpaper/history.txt 2>/dev/null | { echo \"$1\"; cat; } | head -n 80 > ~/.cache/serpantinum/wallpaper/history.tmp && mv ~/.cache/serpantinum/wallpaper/history.tmp ~/.cache/serpantinum/wallpaper/history.txt", "sh", item.name]);
    }

    function toggleFav(item) {
        if (!item) return;
        const nextFav = !item.isFav;
        for (let i = 0; i < allItems.length; i++) {
            if (allItems[i].name === item.name) {
                allItems[i] = Object.assign({}, allItems[i], { isFav: nextFav });
                break;
            }
        }
        applyFilter();
        if (nextFav) {
            Quickshell.execDetached(["sh", "-c", "mkdir -p ~/.cache/serpantinum/wallpaper && grep -vxF \"$1\" ~/.cache/serpantinum/wallpaper/favorites.txt 2>/dev/null | { echo \"$1\"; cat; } > ~/.cache/serpantinum/wallpaper/fav.tmp && mv ~/.cache/serpantinum/wallpaper/fav.tmp ~/.cache/serpantinum/wallpaper/favorites.txt", "sh", item.name]);
        } else {
            Quickshell.execDetached(["sh", "-c", "grep -vxF \"$1\" ~/.cache/serpantinum/wallpaper/favorites.txt 2>/dev/null > ~/.cache/serpantinum/wallpaper/fav.tmp && mv ~/.cache/serpantinum/wallpaper/fav.tmp ~/.cache/serpantinum/wallpaper/favorites.txt", "sh", item.name]);
        }
    }

    function deleteWallpaper(item) {
        if (!item) return;
        Quickshell.execDetached(["rm", "-f", item.path]);
        allItems = allItems.filter(it => it.path !== item.path);
        applyFilter();
    }

    onVisibleChanged: {
        if (visible) {
            ctxMenu.visible = false;
            refreshList();
            macosProc.running = true;
            curProc.running = true;
            histProc.running = true;
            Qt.callLater(() => root.forceActiveFocus());
        }
    }

    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        enabled: root.visible
        onActivated: {
            if (ctxMenu.visible) ctxMenu.visible = false;
            else {
                root.dismissRequested();
                ShellRouter.close();
            }
        }
    }

    Keys.onEscapePressed: {
        if (ctxMenu.visible) ctxMenu.visible = false;
        else {
            root.dismissRequested();
            ShellRouter.close();
        }
    }

    Process {
        id: listProc
        command: ["/home/exieeez/Project/pizza-shell/bin/pizza-wallpapers", "--json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const arr = JSON.parse(text.trim());
                    root.allItems = Array.isArray(arr) ? arr : [];
                } catch (e) {
                    root.allItems = [];
                }
                root.applyFilter();
            }
        }
    }

    Process {
        id: macosProc
        command: ["/home/exieeez/Project/pizza-shell/bin/pizza-wallpapers", "--json", "/home/exieeez/Project/pizza-shell/src/assets/wallpapers/macos"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const arr = JSON.parse(text.trim());
                    root.macosItems = Array.isArray(arr) ? arr : [];
                } catch (e) {
                    root.macosItems = [];
                }
                if (root.activeTab === "macos") root.applyFilter();
            }
        }
    }

    Process {
        id: curProc
        command: ["sh", "-c", "cat ~/.cache/serpantinum/wallpaper/current_*_name 2>/dev/null | head -n1"]
        stdout: StdioCollector {
            onStreamFinished: root.currentName = text.trim()
        }
    }

    Process {
        id: histProc
        command: ["sh", "-c", "cat ~/.cache/serpantinum/wallpaper/history.txt 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.historyList = text.trim() ? text.trim().split("\n") : [];
                if (root.activeTab === "hist") root.applyFilter();
            }
        }
    }

    // Main Liquid Glass Window Surface
    Rectangle {
        id: bgCard
        anchors.fill: parent
        radius: 24
        color: root.isDark ? Qt.rgba(0.06, 0.07, 0.09, 0.36) : Qt.rgba(0.96, 0.97, 0.99, 0.42)

        WallpaperBlur {
            z: -2
            anchors.fill: parent
            alwaysOn: true
            surfaceEnabled: root.visible
            radius: parent.radius
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 12

            // Clean macOS Header
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                // Segmented tabs
                Rectangle {
                    Layout.preferredHeight: 34
                    Layout.preferredWidth: tabsRow.implicitWidth + 6
                    radius: 17
                    color: root.isDark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.06)

                    Row {
                        id: tabsRow
                        anchors.centerIn: parent
                        spacing: 2

                        Repeater {
                            model: [
                                { id: "all", label: root.isRu ? "Все" : "All" },
                                { id: "macos", label: "macOS" },
                                { id: "fav", label: root.isRu ? "Избранное" : "Favorites" },
                                { id: "hist", label: root.isRu ? "История" : "History" },
                                { id: "video", label: root.isRu ? "Видео" : "Video" }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool isAct: root.activeTab === modelData.id
                                width: tabLbl.implicitWidth + 24
                                height: 28
                                radius: 14
                                color: isAct ? ThemeBackend.mauve : (tabMa.containsMouse ? Qt.rgba(1, 1, 1, 0.10) : "transparent")
                                Behavior on color { ColorAnimation { duration: 120 } }

                                Text {
                                    id: tabLbl
                                    anchors.centerIn: parent
                                    text: modelData.label
                                    font.family: ThemeBackend.fontFamily
                                    font.weight: Font.DemiBold
                                    font.pixelSize: 12
                                    color: isAct ? ThemeBackend.crust : ThemeBackend.text
                                }

                                MouseArea {
                                    id: tabMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.activeTab = modelData.id;
                                        root.applyFilter();
                                    }
                                }
                            }
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                // Search pill
                Rectangle {
                    Layout.preferredWidth: 200
                    Layout.preferredHeight: 34
                    radius: 17
                    color: root.isDark ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(0, 0, 0, 0.06)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 6

                        Text {
                            text: "󰍉"
                            font.family: ThemeBackend.iconFont
                            font.pixelSize: 14
                            color: ThemeBackend.subtext0
                        }

                        TextInput {
                            id: searchInput
                            Layout.fillWidth: true
                            font.family: ThemeBackend.fontFamily
                            font.pixelSize: 12
                            color: ThemeBackend.text
                            clip: true
                            onTextChanged: {
                                root.query = text;
                                root.applyFilter();
                            }
                            Keys.onEscapePressed: {
                                if (ctxMenu.visible) ctxMenu.visible = false;
                                else {
                                    root.dismissRequested();
                                    ShellRouter.close();
                                }
                            }

                            Text {
                                anchors.fill: parent
                                verticalAlignment: Text.AlignVCenter
                                visible: parent.text === ""
                                text: root.isRu ? "Поиск..." : "Search..."
                                font: parent.font
                                color: ThemeBackend.subtext0
                                opacity: 0.7
                            }
                        }
                    }
                }

                // Random button
                Rectangle {
                    Layout.preferredWidth: rndLbl.implicitWidth + 24
                    Layout.preferredHeight: 34
                    radius: 17
                    color: rndMa.containsMouse ? Qt.alpha(ThemeBackend.mauve, 0.25) : (root.isDark ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(0, 0, 0, 0.06))

                    Text {
                        id: rndLbl
                        anchors.centerIn: parent
                        text: root.isRu ? "Случайные" : "Random"
                        font.family: ThemeBackend.fontFamily
                        font.weight: Font.DemiBold
                        font.pixelSize: 12
                        color: ThemeBackend.text
                    }

                    MouseArea {
                        id: rndMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (root.filteredItems.length > 0) {
                                const idx = Math.floor(Math.random() * root.filteredItems.length);
                                root.applyWallpaper(root.filteredItems[idx]);
                            }
                        }
                    }
                }
            }

            // Wallpaper Grid
            GridView {
                id: wallGrid
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                cellWidth: Math.floor(width / 4)
                cellHeight: 132
                cacheBuffer: 400
                model: root.filteredItems

                delegate: Item {
                    required property var modelData
                    width: wallGrid.cellWidth
                    height: wallGrid.cellHeight

                    readonly property bool isCurrent: root.currentName !== "" && modelData.name === root.currentName

                    Rectangle {
                        id: cardItem
                        anchors.fill: parent
                        anchors.margins: 6
                        radius: 14
                        color: root.isDark ? Qt.rgba(1, 1, 1, 0.06) : Qt.rgba(0, 0, 0, 0.05)

                        Rectangle {
                            id: cardMask
                            anchors.fill: parent
                            radius: 14
                            visible: false
                            layer.enabled: true
                        }

                        Item {
                            id: cardContent
                            anchors.fill: parent
                            visible: false
                            layer.enabled: true

                            Image {
                                anchors.fill: parent
                                source: modelData.thumb
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                cache: true
                            }

                            // Hover label
                            Rectangle {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                height: 30
                                opacity: cardMa.containsMouse ? 1.0 : 0.0
                                Behavior on opacity { NumberAnimation { duration: 120 } }
                                gradient: Gradient {
                                    GradientStop { position: 0.0; color: "transparent" }
                                    GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.72) }
                                }

                                Text {
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.bottom: parent.bottom
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10
                                    anchors.bottomMargin: 6
                                    text: (modelData.isVideo ? "▶ " : "") + modelData.stem
                                    font.family: ThemeBackend.fontFamily
                                    font.weight: Font.DemiBold
                                    font.pixelSize: 11
                                    color: "#ffffff"
                                    elide: Text.ElideRight
                                }
                            }
                        }

                        MultiEffect {
                            anchors.fill: parent
                            source: cardContent
                            maskEnabled: true
                            maskSource: cardMask
                            autoPaddingEnabled: false
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: 14
                            color: "transparent"
                            border.width: isCurrent ? 2 : (cardMa.containsMouse ? 1.5 : 0)
                            border.color: isCurrent ? ThemeBackend.mauve : Qt.alpha(ThemeBackend.mauve, 0.7)
                            z: 5
                        }

                        // Active checkmark
                        Rectangle {
                            visible: isCurrent
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.margins: 8
                            width: 22
                            height: 22
                            radius: 11
                            color: ThemeBackend.mauve

                            Text {
                                anchors.centerIn: parent
                                text: "󰄬"
                                font.family: ThemeBackend.iconFont
                                font.pixelSize: 13
                                color: ThemeBackend.crust
                            }
                        }

                        MouseArea {
                            id: cardMa
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: mouse => {
                                if (mouse.button === Qt.RightButton) {
                                    const pt = cardItem.mapToItem(root, mouse.x, mouse.y);
                                    root.ctxTarget = modelData;
                                    root.ctxX = Math.min(root.width - ctxMenu.width - 12, pt.x);
                                    root.ctxY = Math.min(root.height - ctxMenu.height - 12, pt.y);
                                    ctxMenu.visible = true;
                                } else {
                                    ctxMenu.visible = false;
                                    root.applyWallpaper(modelData);
                                }
                            }
                        }
                    }
                }
            }
        }

        // Right-click Liquid Glass Context Menu
        Rectangle {
            id: ctxMenu
            visible: false
            x: root.ctxX
            y: root.ctxY
            width: 196
            height: ctxCol.implicitHeight + 12
            radius: 14
            z: 50
            color: root.isDark ? Qt.rgba(0.10, 0.11, 0.14, 0.72) : Qt.rgba(0.97, 0.98, 0.99, 0.78)
            border.width: 1
            border.color: root.isDark ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(0, 0, 0, 0.12)

            WallpaperBlur {
                z: -1
                anchors.fill: parent
                alwaysOn: true
                surfaceEnabled: ctxMenu.visible
                radius: parent.radius
            }

            ColumnLayout {
                id: ctxCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 6
                spacing: 2

                Repeater {
                    model: root.ctxTarget ? [
                        { id: "apply", label: root.isRu ? "Применить" : "Apply", icon: "󰄬" },
                        { id: "fav", label: root.ctxTarget.isFav ? (root.isRu ? "Убрать из избранного" : "Unfavorite") : (root.isRu ? "В избранное" : "Favorite"), icon: root.ctxTarget.isFav ? "󰓎" : "󰓒" },
                        { id: "del", label: root.isRu ? "Удалить файл" : "Delete file", icon: "󰆴" }
                    ] : []
                    delegate: Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        height: 32
                        radius: 8
                        color: cmMa.containsMouse ? ThemeBackend.mauve : "transparent"

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 8
                            Text {
                                text: modelData.icon
                                font.family: ThemeBackend.iconFont
                                font.pixelSize: 14
                                color: cmMa.containsMouse ? ThemeBackend.crust : ThemeBackend.text
                            }
                            Text {
                                Layout.fillWidth: true
                                text: modelData.label
                                font.family: ThemeBackend.fontFamily
                                font.pixelSize: 12
                                font.weight: Font.Medium
                                color: cmMa.containsMouse ? ThemeBackend.crust : ThemeBackend.text
                            }
                        }

                        MouseArea {
                            id: cmMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const t = root.ctxTarget;
                                ctxMenu.visible = false;
                                if (modelData.id === "apply") root.applyWallpaper(t);
                                else if (modelData.id === "fav") root.toggleFav(t);
                                else if (modelData.id === "del") root.deleteWallpaper(t);
                            }
                        }
                    }
                }
            }
        }
    }
}
