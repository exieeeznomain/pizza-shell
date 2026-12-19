import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower
import "../reusables"
import "../"

Item {
    id: root
    property var barWindow: null
    readonly property color menuHighlight: "#005ecb"

    function shown(key) {
        return Config.peekSetting("bar.menuItems." + key, true) !== false;
    }

    SubscriptionGate {
        target: KeyboardLayout
        wanted: root.visible && root.shown("keyboard")
    }

    property date now: new Date()
    Timer {
        interval: 10000
        running: root.visible
        repeat: true
        onTriggered: root.now = new Date()
    }

    Timer {
        id: lockDelayTimer
        interval: 150
        repeat: false
        onTriggered: PizzaCore.lockScreen()
    }

    readonly property bool isRu: I18n.currentLang === "ru"

    readonly property string activeAppName: {
        const tl = ToplevelManager.activeToplevel;
        if (!tl) return "Finder";
        let name = tl.appId || tl.title || "Finder";
        if (name.indexOf(".") >= 0) {
            const parts = name.split(".");
            name = parts[parts.length - 1];
        }
        if (name === "") return "Finder";
        return name.charAt(0).toUpperCase() + name.slice(1);
    }

    property var firefoxBookmarks: []
    property var firefoxHistory: []

    Process {
        id: bookmarksLoader
        command: ["python3", "-c", "import glob,shutil,sqlite3,json,os\ndbs=glob.glob(os.path.expanduser('~/.config/mozilla/firefox/*/places.sqlite'))+glob.glob(os.path.expanduser('~/.mozilla/firefox/*/places.sqlite'))\nbm=[];hist=[]\nif dbs:\n tmp='/tmp/pizza_places.sqlite'\n shutil.copy2(dbs[0],tmp)\n con=sqlite3.connect(tmp)\n for t,u in con.execute(\"SELECT COALESCE(NULLIF(b.title,''),p.url),p.url FROM moz_bookmarks b JOIN moz_places p ON b.fk=p.id WHERE b.type=1 AND p.url LIKE 'http%' ORDER BY b.dateAdded DESC LIMIT 14\"):\n  bm.append({'title':t,'url':u})\n for t,u in con.execute(\"SELECT COALESCE(NULLIF(title,''),url),url FROM moz_places WHERE last_visit_date IS NOT NULL AND url LIKE 'http%' ORDER BY last_visit_date DESC LIMIT 14\"):\n  hist.append({'title':t,'url':u})\nprint(json.dumps({'bm':bm,'hist':hist},ensure_ascii=False))"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const obj = JSON.parse(text.trim());
                    root.firefoxBookmarks = Array.isArray(obj.bm) ? obj.bm : [];
                    root.firefoxHistory = Array.isArray(obj.hist) ? obj.hist : [];
                } catch (e) {
                    root.firefoxBookmarks = [];
                    root.firefoxHistory = [];
                }
            }
        }
    }

    readonly property var menusModel: [
        {
            label: isRu ? "Файл" : "File",
            items: [
                { text: isRu ? "Новый терминал" : "New Terminal", icon: "󰆍", shortcut: "⌘N", action: () => Quickshell.execDetached(["kitty"]) },
                { text: isRu ? "Новое окно Firefox" : "New Firefox Window", icon: "󰈹", action: () => Quickshell.execDetached(["firefox", "--new-window"]) },
                { text: isRu ? "Новое приватное окно" : "New Private Window", icon: "󰗹", shortcut: "⇧⌘N", action: () => Quickshell.execDetached(["firefox", "--private-window"]) },
                { text: isRu ? "Новая вкладка" : "New Tab", icon: "󰝜", shortcut: "⌘T", action: () => Quickshell.execDetached(["firefox", "--new-tab", "about:newtab"]) },
                { sep: true },
                { text: isRu ? "Открыть файл..." : "Open File...", icon: "󰉋", shortcut: "⌘O", action: () => Quickshell.execDetached(["ski"]) },
                { text: isRu ? "Снимок экрана" : "Screenshot", icon: "󰄀", shortcut: "⇧⌘S", action: () => Quickshell.execDetached(["pizza-shell", "screenshot"]) },
                { sep: true },
                { text: isRu ? "Закрыть окно" : "Close Window", icon: "󰅖", shortcut: "⌘W", action: () => {
                    if (ToplevelManager.activeToplevel) ToplevelManager.activeToplevel.close();
                }},
                { text: isRu ? "Настройки..." : "Settings...", icon: "󰒓", shortcut: "⌘,", action: () => ShellRouter.toggle("settings") }
            ]
        },
        {
            label: isRu ? "Правка" : "Edit",
            items: [
                { text: isRu ? "Буфер обмена" : "Clipboard", icon: "󰅌", shortcut: "⌘V", action: () => ShellRouter.toggle("clipboard") },
                { sep: true },
                { text: isRu ? "Поиск Spotlight" : "Spotlight Search", icon: "󰍉", shortcut: "⌘F", action: () => ShellRouter.toggle("launcher") },
                { text: isRu ? "Снимок экрана" : "Screenshot", icon: "󰄀", shortcut: "⇧⌘S", action: () => Quickshell.execDetached(["pizza-shell", "screenshot"]) },
                { sep: true },
                { text: isRu ? "Эмодзи и символы" : "Emoji & Symbols", icon: "󰞅", shortcut: "fn E", action: () => ShellRouter.toggle("launcher") }
            ]
        },
        {
            label: isRu ? "Переход" : "Go",
            items: [
                { text: isRu ? "Домашняя папка" : "Home", icon: "󰋜", action: () => Quickshell.execDetached(["ski", Quickshell.env("HOME")]) },
                { text: isRu ? "Загрузки" : "Downloads", icon: "󰇚", action: () => Quickshell.execDetached(["ski", Quickshell.env("HOME") + "/Downloads"]) },
                { text: isRu ? "Документы" : "Documents", icon: "󰈙", action: () => Quickshell.execDetached(["ski", Quickshell.env("HOME") + "/Documents"]) }
            ]
        },
        {
            label: isRu ? "История" : "History",
            items: (() => {
                let list = [
                    { text: isRu ? "Открыть Firefox" : "Open Firefox", icon: "󰈹", shortcut: "⌘Y", action: () => Quickshell.execDetached(["firefox"]) },
                    { sep: true }
                ];
                for (let i = 0; i < root.firefoxHistory.length; i++) {
                    const h = root.firefoxHistory[i];
                    list.push({
                        text: String(h.title || h.url),
                        icon: "󰋚",
                        action: () => Quickshell.execDetached(["firefox", String(h.url)])
                    });
                }
                if (root.firefoxHistory.length === 0) {
                    list.push({ text: isRu ? "История пуста" : "No history", icon: "󰋚", action: () => {} });
                }
                return list;
            })()
        },
        {
            label: isRu ? "Закладки" : "Bookmarks",
            items: (() => {
                let list = [
                    { text: isRu ? "Открыть Firefox" : "Open Firefox", icon: "󰈹", action: () => Quickshell.execDetached(["firefox"]) },
                    { sep: true }
                ];
                for (let i = 0; i < root.firefoxBookmarks.length; i++) {
                    const bm = root.firefoxBookmarks[i];
                    list.push({
                        text: String(bm.title || bm.url),
                        icon: "󰖟",
                        action: () => Quickshell.execDetached(["firefox", String(bm.url)])
                    });
                }
                if (root.firefoxBookmarks.length === 0) {
                    list.push({ text: isRu ? "Закладки не найдены" : "No bookmarks", icon: "󰃀", action: () => {} });
                }
                return list;
            })()
        },
        {
            label: isRu ? "Окно" : "Window",
            items: [
                { text: isRu ? "Обзор рабочих столов" : "Mission Control", icon: "󰕰", action: () => Quickshell.execDetached(["niri", "msg", "action", "toggle-overview"]) },
                { sep: true },
                { text: isRu ? "Заполнить экран" : "Fill", icon: "󰊓", shortcut: "^fnF", action: () => Quickshell.execDetached(["niri", "msg", "action", "maximize-column"]) },
                { text: isRu ? "Во весь экран" : "Fullscreen", icon: "󰁌", shortcut: "⌃⌘F", action: () => Quickshell.execDetached(["niri", "msg", "action", "fullscreen-window"]) },
                { text: isRu ? "Поместить в центре" : "Center", icon: "󰘖", shortcut: "^fnC", action: () => Quickshell.execDetached(["niri", "msg", "action", "center-column"]) },
                { sep: true },
                { text: isRu ? "Сдвинуть влево" : "Move Left", icon: "󰁍", action: () => Quickshell.execDetached(["niri", "msg", "action", "move-column-left"]) },
                { text: isRu ? "Сдвинуть вправо" : "Move Right", icon: "󰁔", action: () => Quickshell.execDetached(["niri", "msg", "action", "move-column-right"]) },
                { text: isRu ? "Плавающее окно" : "Toggle Floating", icon: "󰖲", action: () => Quickshell.execDetached(["niri", "msg", "action", "toggle-window-floating"]) },
                { sep: true },
                { text: isRu ? "Рабочий стол вверх" : "Workspace Up", icon: "󰁝", action: () => Quickshell.execDetached(["niri", "msg", "action", "focus-workspace-up"]) },
                { text: isRu ? "Рабочий стол вниз" : "Workspace Down", icon: "󰁅", action: () => Quickshell.execDetached(["niri", "msg", "action", "focus-workspace-down"]) },
                { sep: true },
                { text: isRu ? "Закрыть окно" : "Close Window", icon: "󰅖", shortcut: "⌘W", action: () => {
                    if (ToplevelManager.activeToplevel) ToplevelManager.activeToplevel.close();
                }}
            ]
        }
    ]

    property bool appleMenuOpen: false
    property int openMenuIndex: -1
    property real openMenuX: 0
    property bool volumePopupOpen: false
    property int volumePopupX: 0
    property bool batteryPopupOpen: false
    property int batteryPopupX: 0
    property bool controlCenterOpen: false
    property int controlCenterX: 0

    property bool calendarOpen: false
    function toggleCalendar() {
        const show = !calendarOpen;
        closeAllPopups();
        if (show) {
            calendar.month = new Date(now.getFullYear(), now.getMonth(), 1);
            calendarOpen = true;
        }
    }
    readonly property bool anyPopupOpen: calendarOpen || appleMenuOpen || openMenuIndex >= 0 || volumePopupOpen || batteryPopupOpen || controlCenterOpen

    function closeAllPopups() {
        calendarOpen = false;
        appleMenuOpen = false;
        openMenuIndex = -1;
        volumePopupOpen = false;
        batteryPopupOpen = false;
        controlCenterOpen = false;
    }

    PanelWindow {
        id: dismissBackdrop
        screen: root.barWindow ? root.barWindow.screen : null
        visible: root.anyPopupOpen
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        color: "transparent"
        WlrLayershell.namespace: "pizza-menubar-dismiss"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore

        Keys.onEscapePressed: root.closeAllPopups()

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onPressed: root.closeAllPopups()
        }
    }

    function toggleMenu(idx, item) {
        if (openMenuIndex === idx) {
            openMenuIndex = -1;
        } else {
            const p = item.mapToItem(root, 0, 0);
            closeAllPopups();
            openMenuX = p.x;
            openMenuIndex = idx;
        }
    }

    readonly property var appleMenuItems: [
        { text: isRu ? "Об этом Mac" : "About This Mac", icon: "󰍹", action: () => ShellRouter.toggle("settings", "about") },
        { sep: true },
        { text: isRu ? "Системные настройки..." : "System Settings...", icon: "󰒓", action: () => ShellRouter.toggle("settings") },
        { text: isRu ? "Приложения..." : "Applications...", icon: "󰀻", action: () => ShellRouter.toggle("launcher") },
        { sep: true },
        { text: isRu ? "Недавние объекты" : "Recent Items", icon: "󰥔", action: () => ShellRouter.toggle("clipboard") },
        { sep: true },
        { text: isRu ? "Завершить принудительно..." : "Force Quit...", icon: "󰅙", shortcut: "⌥⌘⎋", action: () => {
            if (ToplevelManager.activeToplevel) ToplevelManager.activeToplevel.close();
        }},
        { sep: true },
        { text: isRu ? "Режим сна" : "Sleep", icon: "󰤄", action: () => Quickshell.execDetached(["bash", Caching.srcDir + "/scripts/system/suspend.sh"]) },
        { text: isRu ? "Перезагрузить..." : "Restart...", icon: "󰑓", action: () => Quickshell.execDetached(["bash", Caching.srcDir + "/scripts/system/reboot.sh"]) },
        { text: isRu ? "Выключить..." : "Shut Down...", icon: "", action: () => Quickshell.execDetached(["bash", Caching.srcDir + "/scripts/system/poweroff.sh"]) },
        { sep: true },
        { text: isRu ? "Заблокировать экран" : "Lock Screen", icon: "󰌾", shortcut: "^⌘Q", action: () => { root.appleMenuOpen = false; lockDelayTimer.restart(); } },
        { text: (isRu ? "Завершить сеанс " : "Log Out ") + (Quickshell.env("USER") || "user") + "...", icon: "󰍃", shortcut: "⇧⌘Q", action: () => Quickshell.execDetached(["bash", Caching.srcDir + "/scripts/system/exit.sh"]) }
    ]

    Loader {
        id: ccLoader
        active: true
        source: "MacControlCenter.qml"
        onLoaded: {
            if (item) {
                item.barWindow = Qt.binding(() => root.barWindow);
                item.open = Qt.binding(() => root.controlCenterOpen);
                item.anchorX = Qt.binding(() => root.controlCenterX);
                item.anchorY = Qt.binding(() => Math.round(root.height + 8));
            }
        }
    }

    Connections {
        target: ccLoader.item
        ignoreUnknownSignals: true
        function onCloseRequested() {
            root.controlCenterOpen = false;
        }
        function onOpenChanged() {
            if (ccLoader.item && !ccLoader.item.open && root.controlCenterOpen) {
                root.controlCenterOpen = false;
            }
        }
    }

    PopupWindow {
        id: calendar
        BackgroundEffect.blurRegion: Region { item: ThemeBackend.blurBackground ? calendarCard : null; radius: calendarCard.radius }
        property date month: new Date()
        readonly property var locale: Qt.locale(root.isRu ? "ru_RU" : "en_GB")
        visible: root.calendarOpen && root.shown("clock")
        anchor.window: root.barWindow
        anchor.rect.x: Math.max(0, (root.barWindow ? root.barWindow.width : 0) - implicitWidth - 10)
        anchor.rect.y: Math.round(root.height + 8)
        implicitWidth: 312
        implicitHeight: 314
        color: "transparent"
        onVisibleChanged: if (!visible) root.calendarOpen = false

        Rectangle {
            id: calendarCard
            anchors.fill: parent
            radius: 22
            readonly property Item glassCoordSpace: calendarCard
            readonly property point glassCoordOffset: Qt.point(calendar.anchor.rect.x, calendar.anchor.rect.y)
            color: !ThemeBackend.blurBackground ? ThemeBackend.base : ThemeBackend.isLight ? "#7abdc5d0" : "#80363b48"
            WallpaperBlur {
                z: -1
                anchors.fill: parent
                standalone: true
                alwaysOn: true
                directSampling: true
                screenOverride: root.barWindow ? root.barWindow.screen : null
                surfaceEnabled: calendar.visible && ThemeBackend.liquidGlass
                opacity: 0.38
                rim: 0.42
                radius: calendarCard.radius
            }
            Text {
                x: 16
                y: 17
                text: calendar.locale.standaloneMonthName(calendar.month.getMonth()) + " " + calendar.month.getFullYear()
                font { family: ThemeBackend.sfProFont; pixelSize: 17; weight: Font.DemiBold; capitalization: Font.Capitalize }
                color: ThemeBackend.text
            }
            Row {
                x: 178
                y: 11
                Repeater {
                    model: ["‹", root.isRu ? "Сегодня" : "Today", "›"]
                    delegate: Rectangle {
                        required property int index
                        required property string modelData
                        width: index === 1 ? 66 : 28
                        height: 32
                        radius: 9
                        color: nav.containsMouse ? Qt.alpha(ThemeBackend.text, 0.12) : "transparent"
                        Text {
                            anchors.centerIn: parent
                            text: parent.modelData
                            font.pixelSize: parent.index === 1 ? 12 : 22
                            color: ThemeBackend.text
                        }
                        MouseArea {
                            id: nav
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const d = parent.index === 1 ? root.now : calendar.month;
                                calendar.month = new Date(d.getFullYear(), d.getMonth() + parent.index - 1, 1);
                            }
                        }
                    }
                }
            }
            Grid {
                x: 16
                y: 50
                columns: 7
                Repeater {
                    model: 49
                    delegate: Item {
                        required property int index
                        width: 40
                        height: 35
                        readonly property date day: new Date(calendar.month.getFullYear(), calendar.month.getMonth(), index - 6 - (calendar.month.getDay() + 6) % 7)
                        readonly property bool today: index >= 7 && day.toDateString() === root.now.toDateString()
                        Rectangle {
                            anchors.centerIn: parent
                            width: 31
                            height: 31
                            radius: 16
                            visible: parent.today
                            color: "#df333f"
                        }
                        Text {
                            anchors.centerIn: parent
                            text: parent.index < 7 ? calendar.locale.dayName((parent.index + 1) % 7, Locale.ShortFormat) : parent.day.getDate()
                            color: parent.today ? "white" : ThemeBackend.text
                            opacity: parent.index < 7 ? 0.65 : parent.day.getMonth() === calendar.month.getMonth() ? 1 : 0.38
                            font { family: ThemeBackend.sfProFont; pixelSize: parent.index < 7 ? 12 : 14; bold: parent.today }
                        }
                    }
                }
            }
        }
    }

    PopupWindow {
        id: applePopup
        visible: root.appleMenuOpen
        anchor.window: root.barWindow
        anchor.rect.x: 8
        anchor.rect.y: Math.round(root.height + 6)
        implicitWidth: 270
        implicitHeight: appleCol.implicitHeight + 12
        color: "transparent"

        onVisibleChanged: if (!visible) root.appleMenuOpen = false

        Rectangle {
            id: appleBg
            readonly property Item glassCoordSpace: appleBg
            readonly property point glassCoordOffset: Qt.point(applePopup.anchor.rect.x, applePopup.anchor.rect.y)
            anchors.fill: parent
            radius: 16
            color: ThemeBackend.isLight ? Qt.rgba(0.96, 0.97, 0.99, 0.42) : Qt.rgba(0.08, 0.09, 0.11, 0.38)

            WallpaperBlur {
                id: appleBgBlur
                z: -1
                anchors.fill: parent
                opacity: 0.92
                standalone: true
                alwaysOn: true
                screenOverride: root.barWindow ? root.barWindow.screen : null
                surfaceEnabled: applePopup.visible
                radius: parent.radius
            }
            Connections {
                target: applePopup
                function onVisibleChanged() { if (applePopup.visible) appleBgBlur.refreshGeometry(); }
            }

            ColumnLayout {
                id: appleCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 6
                spacing: 2

                Repeater {
                    model: root.appleMenuItems
                    delegate: Item {
                        required property var modelData
                        Layout.fillWidth: true
                        height: modelData.sep ? 9 : 26

                        Rectangle {
                            visible: !!modelData.sep
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            height: 1
                            color: ThemeBackend.isLight ? Qt.rgba(0, 0, 0, 0.12) : Qt.rgba(1, 1, 1, 0.14)
                        }

                        Rectangle {
                            visible: !modelData.sep
                            anchors.fill: parent
                            radius: 7
                            color: aMa.containsMouse ? root.menuHighlight : "transparent"

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 8

                                Text {
                                    text: modelData.icon || ""
                                    font.family: ThemeBackend.iconFont
                                    font.pixelSize: 13
                                    color: aMa.containsMouse ? "#ffffff" : ThemeBackend.text
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.text || ""
                                    font.family: ThemeBackend.sfProFont
                                    font.weight: Font.Medium
                                    font.pixelSize: 13
                                    color: aMa.containsMouse ? "#ffffff" : ThemeBackend.text
                                    elide: Text.ElideRight
                                }

                                Text {
                                    visible: !!(modelData.shortcut)
                                    text: modelData.shortcut || ""
                                    font.family: ThemeBackend.sfProFont
                                    font.pixelSize: 11
                                    color: aMa.containsMouse ? Qt.rgba(1, 1, 1, 0.85) : ThemeBackend.subtext0
                                }
                            }

                            MouseArea {
                                id: aMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    const fn = modelData.action;
                                    root.appleMenuOpen = false;
                                    if (typeof fn === "function") fn();
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    PopupWindow {
        id: menuPopup
        visible: root.openMenuIndex >= 0
        anchor.window: root.barWindow
        anchor.rect.x: Math.round(root.openMenuX)
        anchor.rect.y: Math.round(root.height + 4)
        implicitWidth: 250
        implicitHeight: menuCol.implicitHeight + 12
        color: "transparent"

        onVisibleChanged: {
            if (!visible) root.openMenuIndex = -1;
        }

        Rectangle {
            id: menuBg
            readonly property Item glassCoordSpace: menuBg
            readonly property point glassCoordOffset: Qt.point(menuPopup.anchor.rect.x, menuPopup.anchor.rect.y)
            anchors.fill: parent
            radius: 16
            color: ThemeBackend.isLight ? Qt.rgba(0.96, 0.97, 0.99, 0.42) : Qt.rgba(0.08, 0.09, 0.11, 0.38)

            WallpaperBlur {
                id: menuBgBlur
                z: -1
                anchors.fill: parent
                opacity: 0.92
                standalone: true
                alwaysOn: true
                screenOverride: root.barWindow ? root.barWindow.screen : null
                surfaceEnabled: menuPopup.visible
                radius: parent.radius
            }
            Connections {
                target: menuPopup
                function onVisibleChanged() { if (menuPopup.visible) menuBgBlur.refreshGeometry(); }
            }
            Connections {
                target: root
                function onOpenMenuXChanged() { if (menuPopup.visible) menuBgBlur.refreshGeometry(); }
            }

            ColumnLayout {
                id: menuCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 6
                spacing: 2

                Repeater {
                    model: (root.openMenuIndex >= 0 && root.openMenuIndex < root.menusModel.length)
                        ? root.menusModel[root.openMenuIndex].items
                        : []

                    delegate: Item {
                        required property var modelData
                        Layout.fillWidth: true
                        height: modelData.sep ? 9 : 28

                        Rectangle {
                            visible: !!modelData.sep
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            height: 1
                            color: ThemeBackend.isLight ? Qt.rgba(0, 0, 0, 0.12) : Qt.rgba(1, 1, 1, 0.14)
                        }

                        Rectangle {
                            visible: !modelData.sep
                            anchors.fill: parent
                            radius: 7
                            color: itemMa.containsMouse ? root.menuHighlight : "transparent"

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 8

                                Text {
                                    text: modelData.icon || ""
                                    font.family: ThemeBackend.iconFont
                                    font.pixelSize: 13
                                    color: itemMa.containsMouse ? "#ffffff" : ThemeBackend.text
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.text || ""
                                    font.family: ThemeBackend.sfProFont
                                    font.weight: Font.Medium
                                    font.pixelSize: 13
                                    color: itemMa.containsMouse ? "#ffffff" : ThemeBackend.text
                                    elide: Text.ElideRight
                                }

                                Text {
                                    visible: !!(modelData.shortcut)
                                    text: modelData.shortcut || ""
                                    font.family: ThemeBackend.sfProFont
                                    font.pixelSize: 11
                                    color: itemMa.containsMouse ? Qt.rgba(1, 1, 1, 0.85) : ThemeBackend.subtext0
                                }
                            }

                            MouseArea {
                                id: itemMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    const fn = modelData.action;
                                    root.openMenuIndex = -1;
                                    if (typeof fn === "function") fn();
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    PopupWindow {
        id: batteryPopup
        visible: root.batteryPopupOpen
        anchor.window: root.barWindow
        anchor.rect.x: Math.max(8, Math.min((root.barWindow ? root.barWindow.width : 1920) - 292, root.batteryPopupX - 200))
        anchor.rect.y: Math.round(root.height + 8)
        implicitWidth: 280
        implicitHeight: batPopCol.implicitHeight + 24
        color: "transparent"

        onVisibleChanged: if (!visible) root.batteryPopupOpen = false

        Rectangle {
            id: batBg
            readonly property Item glassCoordSpace: batBg
            readonly property point glassCoordOffset: Qt.point(batteryPopup.anchor.rect.x, batteryPopup.anchor.rect.y)
            anchors.fill: parent
            radius: 20
            color: ThemeBackend.isLight ? Qt.rgba(0.96, 0.97, 0.99, 0.42) : Qt.rgba(0.08, 0.09, 0.11, 0.38)

            WallpaperBlur {
                id: batBgBlur
                z: -1
                anchors.fill: parent
                opacity: 0.90
                standalone: true
                alwaysOn: true
                screenOverride: root.barWindow ? root.barWindow.screen : null
                surfaceEnabled: batteryPopup.visible
                radius: parent.radius
            }
            Connections {
                target: batteryPopup
                function onVisibleChanged() { if (batteryPopup.visible) batBgBlur.refreshGeometry(); }
            }

            ColumnLayout {
                id: batPopCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 14
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: root.isRu ? "Аккумулятор" : "Battery"
                        font.family: ThemeBackend.sfProFont
                        font.weight: Font.Bold
                        font.pixelSize: 13
                        color: ThemeBackend.text
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: ((typeof SysData !== "undefined" && !isNaN(SysData.batteryCapacity)) ? SysData.batteryCapacity : 100) + "%"
                        font.family: ThemeBackend.sfProFont
                        font.weight: Font.DemiBold
                        font.pixelSize: 13
                        color: ThemeBackend.subtext0
                    }
                }

                Text {
                    Layout.fillWidth: true
                    readonly property bool chg: typeof SysData !== "undefined" && SysData.isCharging
                    text: root.isRu
                        ? ("Источник питания: " + (chg ? "Адаптер питания" : "Аккумулятор"))
                        : ("Power Source: " + (chg ? "Power Adapter" : "Battery"))
                    font.family: ThemeBackend.sfProFont
                    font.pixelSize: 12
                    color: ThemeBackend.subtext0
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: ThemeBackend.isLight ? Qt.rgba(0, 0, 0, 0.10) : Qt.rgba(1, 1, 1, 0.14)
                }

                Text {
                    text: root.isRu ? "Режим питания" : "Power Mode"
                    font.family: ThemeBackend.sfProFont
                    font.weight: Font.DemiBold
                    font.pixelSize: 12
                    color: ThemeBackend.subtext0
                }

                Repeater {
                    model: PowerProfiles.hasPerformanceProfile ? [
                        { label: root.isRu ? "Энергосбережение" : "Low Power", icon: "󰌪", prof: PowerProfile.PowerSaver },
                        { label: root.isRu ? "Сбалансированный" : "Automatic", icon: "󰗑", prof: PowerProfile.Balanced },
                        { label: root.isRu ? "Производительность" : "High Power", icon: "󰓅", prof: PowerProfile.Performance }
                    ] : [
                        { label: root.isRu ? "Энергосбережение" : "Low Power", icon: "󰌪", prof: PowerProfile.PowerSaver },
                        { label: root.isRu ? "Сбалансированный" : "Automatic", icon: "󰗑", prof: PowerProfile.Balanced }
                    ]

                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool isCur: PowerProfiles.profile === modelData.prof
                        Layout.fillWidth: true
                        height: 28
                        radius: 8
                        color: isCur ? root.menuHighlight : (pMa.containsMouse ? (ThemeBackend.isLight ? Qt.rgba(0, 0, 0, 0.08) : Qt.rgba(1, 1, 1, 0.12)) : "transparent")

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 8
                            Text {
                                text: modelData.icon
                                font.family: ThemeBackend.iconFont
                                font.pixelSize: 13
                                color: isCur ? "#ffffff" : ThemeBackend.text
                            }
                            Text {
                                Layout.fillWidth: true
                                text: modelData.label
                                font.family: ThemeBackend.sfProFont
                                font.weight: Font.Medium
                                font.pixelSize: 12
                                color: isCur ? "#ffffff" : ThemeBackend.text
                            }
                        }

                        MouseArea {
                            id: pMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: PowerProfiles.profile = modelData.prof
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: ThemeBackend.isLight ? Qt.rgba(0, 0, 0, 0.10) : Qt.rgba(1, 1, 1, 0.14)
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 26
                    radius: 8
                    color: batSetMa.containsMouse ? root.menuHighlight : "transparent"
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 8
                        text: root.isRu ? "Настройки аккумулятора..." : "Battery Settings..."
                        font.family: ThemeBackend.sfProFont
                        font.weight: Font.Medium
                        font.pixelSize: 12
                        color: batSetMa.containsMouse ? "#ffffff" : ThemeBackend.text
                    }
                    MouseArea {
                        id: batSetMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.batteryPopupOpen = false;
                            ShellRouter.toggle("settings", "idle");
                        }
                    }
                }
            }
        }
    }

    PopupWindow {
        id: volumePopup
        visible: root.volumePopupOpen
        anchor.window: root.barWindow
        anchor.rect.x: Math.max(8, Math.min((root.barWindow ? root.barWindow.width : 1920) - 312, root.volumePopupX - 240))
        anchor.rect.y: Math.round(root.height + 8)
        implicitWidth: 300
        implicitHeight: 82
        color: "transparent"

        onVisibleChanged: if (!visible) root.volumePopupOpen = false

        Rectangle {
            id: volBg
            readonly property Item glassCoordSpace: volBg
            readonly property point glassCoordOffset: Qt.point(volumePopup.anchor.rect.x, volumePopup.anchor.rect.y)
            anchors.fill: parent
            radius: 24
            color: ThemeBackend.isLight ? Qt.rgba(0.96, 0.97, 0.99, 0.42) : Qt.rgba(0.08, 0.09, 0.11, 0.38)

            WallpaperBlur {
                id: volBgBlur
                z: -1
                anchors.fill: parent
                opacity: 0.90
                standalone: true
                alwaysOn: true
                screenOverride: root.barWindow ? root.barWindow.screen : null
                surfaceEnabled: volumePopup.visible
                radius: parent.radius
            }
            Connections {
                target: volumePopup
                function onVisibleChanged() { if (volumePopup.visible) volBgBlur.refreshGeometry(); }
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: 18
                anchors.rightMargin: 18
                anchors.topMargin: 14
                anchors.bottomMargin: 12
                spacing: 8

                Text {
                    Layout.fillWidth: true
                    text: (typeof Audio !== "undefined" && Audio.effectiveSink)
                        ? (Audio.effectiveSink.description || Audio.effectiveSink.nickname || Audio.effectiveSink.name || "Speakers")
                        : "Speakers"
                    font.family: ThemeBackend.sfProFont
                    font.weight: Font.DemiBold
                    font.pixelSize: 14
                    color: ThemeBackend.text
                    elide: Text.ElideRight
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Text {
                        text: (typeof Audio !== "undefined" && Audio.sinkMuted) ? "󰖁" : "󰕿"
                        font.family: ThemeBackend.iconFont
                        font.pixelSize: 15
                        color: ThemeBackend.text
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -6
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (typeof Audio !== "undefined" && Audio.effectiveSink) Audio.toggleMute(Audio.effectiveSink)
                        }
                    }

                    Item {
                        id: macVolTrack
                        Layout.fillWidth: true
                        Layout.preferredHeight: 18

                        readonly property real volFrac: (typeof Audio !== "undefined") ? (Audio.sinkMuted ? 0 : Math.max(0, Math.min(1, Audio.sinkVolumePercent / 100))) : 0.5

                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            height: 6
                            radius: 3
                            clip: true
                            color: ThemeBackend.isLight ? Qt.rgba(0, 0, 0, 0.16) : Qt.rgba(1, 1, 1, 0.24)

                            Rectangle {
                                width: parent.width * macVolTrack.volFrac
                                height: parent.height
                                radius: 3
                                color: ThemeBackend.isLight ? ThemeBackend.mauve : "#ffffff"
                            }
                        }

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            x: Math.max(0, Math.min(macVolTrack.width - width, macVolTrack.width * macVolTrack.volFrac - width / 2))
                            width: 24
                            height: 14
                            radius: 7
                            color: "#ffffff"
                            border.width: ThemeBackend.isLight ? 1 : 0
                            border.color: Qt.rgba(0, 0, 0, 0.12)
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onPressed: mouse => {
                                if (typeof Audio !== "undefined" && Audio.effectiveSink) {
                                    Audio.setVolumeAndUnmute(Audio.effectiveSink, Math.round(Math.max(0, Math.min(1, mouse.x / width)) * 100), false);
                                }
                            }
                            onPositionChanged: mouse => {
                                if (pressed && typeof Audio !== "undefined" && Audio.effectiveSink) {
                                    Audio.setVolumeAndUnmute(Audio.effectiveSink, Math.round(Math.max(0, Math.min(1, mouse.x / width)) * 100), true);
                                }
                            }
                        }
                    }

                    Text {
                        text: "󰕾"
                        font.family: ThemeBackend.iconFont
                        font.pixelSize: 16
                        color: ThemeBackend.text
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -6
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (typeof Audio !== "undefined" && Audio.effectiveSink) Audio.setVolumeAndUnmute(Audio.effectiveSink, 100, false)
                        }
                    }
                }
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        z: -1
        visible: Config.peekSetting("bar.background", true) !== false
        color: ThemeBackend.isLight ? Qt.rgba(1, 1, 1, 0.48) : Qt.rgba(0.04, 0.05, 0.07, 0.36)
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        spacing: 0

        Row {
            Layout.alignment: Qt.AlignVCenter
            spacing: 12

            Item {
                visible: root.shown("system")
                width: 28
                height: root.height
                Rectangle {
                    anchors.centerIn: parent
                    width: 28
                    height: 22
                    radius: 11
                    color: root.appleMenuOpen
                        ? (ThemeBackend.isLight ? Qt.rgba(0, 0, 0, 0.14) : Qt.rgba(1, 1, 1, 0.22))
                        : "transparent"
                }
                Text {
                    anchors.centerIn: parent
                    text: "󰀵"
                    font.family: ThemeBackend.iconFont
                    font.pixelSize: 15
                    color: ThemeBackend.text
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.openMenuIndex = -1;
                        root.volumePopupOpen = false;
                        root.batteryPopupOpen = false;
                        root.appleMenuOpen = !root.appleMenuOpen;
                    }
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.shown("application")
                text: root.activeAppName
                font.family: ThemeBackend.sfProFont
                font.weight: Font.Bold
                font.pixelSize: 13
                color: ThemeBackend.text
            }

            Repeater {
                model: root.menusModel
                Item {
                    id: menuHeaderItem
                    visible: root.shown("menus")
                    required property var modelData
                    required property int index
                    width: lbl.implicitWidth + 16
                    height: root.height
                    Rectangle {
                        anchors.centerIn: parent
                        width: parent.width
                        height: 22
                        radius: 11
                        color: (root.openMenuIndex === index || ma.containsMouse)
                            ? (ThemeBackend.isLight ? Qt.rgba(0, 0, 0, 0.14) : Qt.rgba(1, 1, 1, 0.24))
                            : "transparent"
                    }
                    Text {
                        id: lbl
                        anchors.centerIn: parent
                        text: modelData.label
                        font.family: ThemeBackend.sfProFont
                        font.weight: Font.Medium
                        font.pixelSize: 13
                        color: ThemeBackend.text
                    }
                    MouseArea {
                        id: ma
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: {
                            if (root.openMenuIndex >= 0 && root.openMenuIndex !== index) {
                                const p = menuHeaderItem.mapToItem(root, 0, 0);
                                root.openMenuX = p.x;
                                root.openMenuIndex = index;
                            }
                        }
                        onClicked: root.toggleMenu(index, menuHeaderItem)
                    }
                }
            }
        }

        Item { Layout.fillWidth: true }

        Row {
            Layout.alignment: Qt.AlignVCenter
            spacing: 12

            Repeater {
                model: root.shown("tray") ? SystemTray.items : null
                Item {
                    id: macTrayIcon
                    required property var modelData
                    required property int index
                    width: 22
                    height: root.height
                    Rectangle {
                        anchors.centerIn: parent
                        width: 22
                        height: 20
                        radius: 6
                        color: trayMouse.containsMouse
                            ? (ThemeBackend.isLight ? Qt.rgba(0, 0, 0, 0.10) : Qt.rgba(1, 1, 1, 0.16))
                            : "transparent"
                    }
                    Image {
                        anchors.centerIn: parent
                        width: 16
                        height: 16
                        sourceSize.width: 32
                        sourceSize.height: 32
                        source: modelData.icon || ""
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                        mipmap: true
                    }
                    function openTrayMenu(action) {
                        if (typeof TrayMenuController === "undefined") return;
                        TrayMenuController.cancelHide();
                        const p = macTrayIcon.mapToItem(null, macTrayIcon.width / 2, root.height);
                        const scr = (root.barWindow && root.barWindow.screen) ? root.barWindow.screen : null;
                        const idStr = (modelData && modelData.id !== undefined && modelData.id !== null && String(modelData.id).length > 0) ? String(modelData.id) : String(index);
                        const spanStart = root.barWindow ? root.barWindow.currentBarMinX : 0;
                        const spanEnd = root.barWindow ? root.barWindow.currentBarMaxX : 0;
                        if (action === "toggle") {
                            TrayMenuController.toggle(idStr, scr, p.x, p.y, false, false, false, spanStart, spanEnd);
                        } else {
                            TrayMenuController.itemEntered(idStr, scr, p.x, p.y, false, false, false, spanStart, spanEnd);
                        }
                    }
                    MouseArea {
                        id: trayMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        cursorShape: Qt.PointingHandCursor
                        onEntered: macTrayIcon.openTrayMenu("show")
                        onExited: if (typeof TrayMenuController !== "undefined") TrayMenuController.itemExited()
                        onClicked: mouse => {
                            root.openMenuIndex = -1;
                            if (mouse.button === Qt.LeftButton) {
                                if (modelData.isMenuOnly || modelData.onlyMenu) {
                                    macTrayIcon.openTrayMenu("toggle");
                                } else if (typeof modelData.activate === "function") {
                                    modelData.activate();
                                }
                            } else if (mouse.button === Qt.MiddleButton) {
                                if (typeof modelData.secondaryActivate === "function") modelData.secondaryActivate();
                            } else if (mouse.button === Qt.RightButton) {
                                if (modelData.menu) {
                                    macTrayIcon.openTrayMenu("toggle");
                                } else if (typeof modelData.contextMenu === "function") {
                                    modelData.contextMenu(mouse.x, mouse.y);
                                } else if (typeof modelData.activate === "function") {
                                    modelData.activate();
                                }
                            }
                        }
                    }
                }
            }

            Item {
                id: kbLayoutBtn
                visible: root.shown("keyboard") && KeyboardLayout.layout !== ""
                width: kbLbl.implicitWidth + 6
                height: root.height
                Text {
                    id: kbLbl
                    anchors.centerIn: parent
                    text: KeyboardLayout.layout
                    font.family: ThemeBackend.sfProFont
                    font.weight: Font.Medium
                    font.pixelSize: 13
                    color: ThemeBackend.text
                }
                MouseArea {
                    id: kbMouse
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.closeAllPopups();
                        KeyboardLayout.switchNext();
                    }
                }
            }

            Item {
                id: batIconBtn
                visible: root.shown("battery") && typeof SysData !== "undefined" && !SystemInfo.isDesktop
                width: batRow.implicitWidth + 8
                height: root.height
                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width
                    height: 20
                    radius: 10
                    color: root.batteryPopupOpen
                        ? (ThemeBackend.isLight ? Qt.rgba(0, 0, 0, 0.14) : Qt.rgba(1, 1, 1, 0.22))
                        : "transparent"
                }
                Row {
                    id: batRow
                    anchors.centerIn: parent
                    spacing: 4

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: ((typeof SysData !== "undefined" && !isNaN(SysData.batteryCapacity)) ? SysData.batteryCapacity : 100) + "%"
                        font.family: ThemeBackend.sfProFont
                        font.weight: Font.Medium
                        font.pixelSize: 12
                        color: ThemeBackend.text
                    }

                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1.5
                        Rectangle {
                            width: 22
                            height: 11
                            radius: 3
                            color: "transparent"
                            border.width: 1
                            border.color: Qt.alpha(ThemeBackend.text, 0.75)

                            readonly property bool charging: typeof SysData !== "undefined" && SysData.isCharging
                            readonly property int cap: (typeof SysData !== "undefined" && !isNaN(SysData.batteryCapacity)) ? SysData.batteryCapacity : 80

                            Rectangle {
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                anchors.margins: 2
                                width: Math.max(2, (parent.width - 4) * (parent.cap / 100))
                                radius: 1.5
                                color: parent.charging ? ThemeBackend.green : (parent.cap <= 20 ? ThemeBackend.red : ThemeBackend.text)
                            }

                            Text {
                                visible: parent.charging
                                anchors.centerIn: parent
                                text: "󱐋"
                                font.family: ThemeBackend.iconFont
                                font.pixelSize: 9
                                color: ThemeBackend.isLight ? "#111318" : "#ffffff"
                            }
                        }
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 1.5
                            height: 4
                            radius: 0.75
                            color: Qt.alpha(ThemeBackend.text, 0.75)
                        }
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.openMenuIndex = -1;
                        root.volumePopupOpen = false;
                        root.batteryPopupX = Math.round(batIconBtn.mapToItem(root, 0, 0).x);
                        root.batteryPopupOpen = !root.batteryPopupOpen;
                    }
                }
            }

            Item {
                id: volIconBtn
                visible: root.shown("volume")
                width: 26
                height: root.height
                Rectangle {
                    anchors.centerIn: parent
                    width: 26
                    height: 20
                    radius: 10
                    color: root.volumePopupOpen
                        ? (ThemeBackend.isLight ? Qt.rgba(0, 0, 0, 0.14) : Qt.rgba(1, 1, 1, 0.22))
                        : "transparent"
                }
                Text {
                    anchors.centerIn: parent
                    text: (typeof Audio !== "undefined" && (Audio.sinkMuted || Audio.sinkVolumePercent === 0)) ? "󰖁" : ((typeof Audio !== "undefined" && Audio.sinkVolumePercent < 50) ? "󰖀" : "󰕾")
                    font.family: ThemeBackend.iconFont
                    font.pixelSize: 14
                    color: ThemeBackend.text
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.openMenuIndex = -1;
                        root.volumePopupX = Math.round(volIconBtn.mapToItem(root, 0, 0).x);
                        root.volumePopupOpen = !root.volumePopupOpen;
                    }
                }
            }

            Item {
                id: wifiIconBtn
                visible: root.shown("wifi")
                width: 24
                height: root.height
                Text {
                    anchors.centerIn: parent
                    text: "󰖩"
                    font.family: ThemeBackend.iconFont
                    font.pixelSize: 14
                    color: ThemeBackend.text
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.openMenuIndex = -1;
                        root.appleMenuOpen = false;
                        root.volumePopupOpen = false;
                        root.batteryPopupOpen = false;
                        const wasWifi = root.controlCenterOpen && ccLoader.item && ccLoader.item.ccPage === "wifi";
                        if (ccLoader.item) ccLoader.item.ccPage = "wifi";
                        root.controlCenterX = Math.round(wifiIconBtn.mapToItem(root, 0, 0).x);
                        root.controlCenterOpen = !wasWifi;
                    }
                }
            }

            Item {
                id: btIconBtn
                visible: root.shown("bluetooth")
                width: 24
                height: root.height
                Text {
                    anchors.centerIn: parent
                    text: "󰂯"
                    font.family: ThemeBackend.iconFont
                    font.pixelSize: 14
                    color: ThemeBackend.text
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.openMenuIndex = -1;
                        root.appleMenuOpen = false;
                        root.volumePopupOpen = false;
                        root.batteryPopupOpen = false;
                        const wasBt = root.controlCenterOpen && ccLoader.item && ccLoader.item.ccPage === "bluetooth";
                        if (ccLoader.item) ccLoader.item.ccPage = "bluetooth";
                        root.controlCenterX = Math.round(btIconBtn.mapToItem(root, 0, 0).x);
                        root.controlCenterOpen = !wasBt;
                    }
                }
            }

            Item {
                id: searchIconBtn
                visible: root.shown("search")
                width: 24
                height: root.height
                Text {
                    anchors.centerIn: parent
                    text: "󰍉"
                    font.family: ThemeBackend.iconFont
                    font.pixelSize: 14
                    color: ThemeBackend.text
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.openMenuIndex = -1;
                        ShellRouter.toggle("launcher");
                    }
                }
            }

            Item {
                id: ccIconBtn
                visible: root.shown("controlCenter")
                width: 24
                height: root.height
                Rectangle {
                    anchors.centerIn: parent
                    width: 24
                    height: 20
                    radius: 10
                    color: root.controlCenterOpen
                        ? (ThemeBackend.isLight ? Qt.rgba(0, 0, 0, 0.14) : Qt.rgba(1, 1, 1, 0.22))
                        : "transparent"
                }
                Column {
                    anchors.centerIn: parent
                    spacing: 2
                    Rectangle {
                        width: 13
                        height: 5
                        radius: 2.5
                        color: "transparent"
                        border.width: 1
                        border.color: ThemeBackend.text
                        Rectangle {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.rightMargin: 1
                            width: 3
                            height: 3
                            radius: 1.5
                            color: ThemeBackend.text
                        }
                    }
                    Rectangle {
                        width: 13
                        height: 5
                        radius: 2.5
                        color: ThemeBackend.text
                        Rectangle {
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: 1
                            width: 3
                            height: 3
                            radius: 1.5
                            color: ThemeBackend.isLight ? "#ffffff" : "#111318"
                        }
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.openMenuIndex = -1;
                        root.appleMenuOpen = false;
                        root.volumePopupOpen = false;
                        root.batteryPopupOpen = false;
                        if (ccLoader.item) ccLoader.item.ccPage = "";
                        root.controlCenterX = Math.round(ccIconBtn.mapToItem(root, 0, 0).x);
                        root.controlCenterOpen = !root.controlCenterOpen;
                    }
                }
            }

            Item {
                visible: root.shown("clock")
                width: dtLbl.implicitWidth + 4
                height: root.height
                Text {
                    id: dtLbl
                    anchors.centerIn: parent
                    text: Qt.formatDateTime(root.now, "ddd d MMM  HH:mm")
                    font.family: ThemeBackend.sfProFont
                    font.weight: Font.Medium
                    font.pixelSize: 13
                    color: ThemeBackend.text
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.toggleCalendar()
                }
            }
        }
    }
}
