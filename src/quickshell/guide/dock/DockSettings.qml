import "../../dock/DockIcons.js" as DockIcons
import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import "../../"
import "../../reusables"

ColumnLayout {
    id: editor
    required property var ui
    readonly property var dock: {
        const windows = SurfaceRegistry.windowsOf("docks");
        return windows.find(w => w.screen?.name === editor.Window.window?.screen?.name) || windows[0] || null;
    }
    readonly property bool ru: I18n.currentLang === "ru"
    Layout.fillWidth: true
    spacing: ui.s(8)

    component Heading: Text {
        Layout.fillWidth: true
        Layout.topMargin: ui.s(6)
        font.family: ThemeBackend.sfProFont
        font.weight: Font.DemiBold
        font.pixelSize: ui.s(13)
        color: ThemeBackend.text
    }

    DockIconPicker { ui: editor.ui }

    Heading { text: ru ? "Положение и поведение" : "Position and behavior" }

    SettingsBlob {
        SettingsRow {
            rootObj: editor.ui
            settingId: "dock_position"
            title: editor.ru ? "Положение на экране" : "Position on screen"
            Dropdown {
                readonly property var sides: ["left", "bottom", "right", "top"]
                options: editor.ru ? ["Слева", "Снизу", "Справа", "Сверху"] : ["Left", "Bottom", "Right", "Top"]
                currentIndex: sides.indexOf(Config.peekSetting("dock.position", "bottom"))
                fuzzySearch: false
                onSelected: i => Config.setSetting("dock.position", sides[i])
            }
        }
        SettingsRow {
            rootObj: editor.ui
            settingId: "dock_icon_size"
            title: editor.ru ? "Размер значков" : "Icon size"
            Dropdown {
                readonly property var sizes: [32, 40, 44, 48, 56, 64, 72, 80]
                options: sizes.map(n => n + " px")
                currentIndex: sizes.indexOf(Number(Config.peekSetting("dock.elementSize", 44)))
                fuzzySearch: false
                onSelected: i => Config.setSetting("dock.elementSize", sizes[i])
            }
        }
        SettingsRow {
            rootObj: editor.ui
            settingId: "dock_magnification"
            title: editor.ru ? "Увеличение значков" : "Icon magnification"
            Dropdown {
                readonly property var levels: [100, 115, 120, 130, 145, 160, 175]
                options: levels.map(n => n === 100 ? (editor.ru ? "Выкл." : "Off") : n + " %")
                currentIndex: levels.indexOf(Number(Config.peekSetting("dock.hoverScale",120)))
                placeholderText: Config.peekSetting("dock.hoverScale",120) + " %"
                fuzzySearch: false
                onSelected: i => Config.setSetting("dock.hoverScale", levels[i])
            }
        }
        SettingsRow {
            rootObj: editor.ui
            settingId: "dock_autohide"
            title: editor.ru ? "Скрывать док" : "Hide Dock"
            Dropdown {
                options: editor.ru ? ["Никогда", "Когда есть окна", "Всегда"] : ["Never", "When occupied", "Always"]
                currentIndex: Config.peekSetting("dock.autohide",false) ? 2 : (Config.peekSetting("dock.smartAutohide",true) ? 1 : 0)
                fuzzySearch: false
                onSelected: i => Config.updateJsonBulk({"dock.autohide": i === 2, "dock.smartAutohide": i === 1})
            }
        }
        Repeater {
            model: [
                ["enabled", editor.ru ? "Показывать док" : "Show Dock", true],
                ["background", editor.ru ? "Фон дока" : "Dock background", true],
                ["floating", editor.ru ? "Плавающий док" : "Floating Dock", false],
                ["showRunningApps", editor.ru ? "Запущенные приложения" : "Running apps", false],
                ["cascadeScale", editor.ru ? "Увеличивать соседние значки" : "Magnify adjacent icons", false],
                ["showLabels", editor.ru ? "Названия при наведении" : "Show names on hover", true],
                ["showRunningIndicators", editor.ru ? "Индикаторы запущенных приложений" : "Running indicators", true]
            ]
            delegate: SettingsRow {
                id: dockSetting
                required property var modelData
                rootObj: editor.ui
                settingId: "dock_" + modelData[0]
                title: modelData[1]
                Toggle {
                    checked: Config.peekSetting("dock." + dockSetting.modelData[0],dockSetting.modelData[2])
                    onToggled: v => Config.setSetting("dock." + dockSetting.modelData[0],v)
                }
            }
        }
    }

    Heading {
        visible: !!editor.dock
        text: I18n.t("guide.dock.apps.title")
    }

    component DockList: SettingsBlob {
        id: apps
        required property bool pinned
        readonly property var entries: editor.dock
            ? (pinned ? editor.dock.dockAppsModel : editor.dock.runningAppsModel) : null
        visible: !!entries && entries.count > 0 && (pinned || editor.dock.showRunningApps)
        Repeater {
            model: apps.entries
            delegate: SettingsRow {
                id: app
                required property int index
                required property var model
                rootObj: editor.ui
                searchable: false
                verticalPadding: editor.ui.s(6)
                customLeftContent: Component {
                    RowLayout {
                        spacing: editor.ui.s(10)
                        Image {
                            Layout.preferredWidth: editor.ui.s(26)
                            Layout.preferredHeight: editor.ui.s(26)
                            readonly property string art: DockIcons.lookup(app.model, Config.peekSetting("dock.iconStyle", "dark"), Config.peekSetting("dock.iconOverrides", {}), Caching, Config.peekSetting("dock.packIcons", {}))
                            source: art ? "file://" + art : AppMatcher.iconSource(app.model.icon)
                            fillMode: Image.PreserveAspectFit
                            Text {
                                anchors.centerIn: parent
                                visible: parent.status !== Image.Ready
                                text: "󰀻"
                                font.family: ThemeBackend.iconFont
                                color: ThemeBackend.subtext0
                            }
                        }
                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: app.model.name || app.model.desktop_id
                            font.family: ThemeBackend.sfProFont
                            font.pixelSize: editor.ui.s(13)
                            color: ThemeBackend.text
                        }
                    }
                }
                Repeater {
                    model: apps.pinned ? [-1, 1] : []
                    delegate: IconButton {
                        required property int modelData
                        size: editor.ui.s(24)
                        buttonIcon: modelData < 0 ? "󰅃" : "󰅀"
                        enabled: !!apps.entries && app.index + modelData >= 0 && app.index + modelData < apps.entries.count && !editor.dock.editMode
                        opacity: enabled ? 1 : 0.3
                        onClicked: {
                            apps.entries.move(app.index, app.index + modelData, 1);
                            editor.dock.saveApps();
                        }
                    }
                }
                ClickButton {
                    implicitHeight: editor.ui.s(25)
                    enabled: !!editor.dock && !editor.dock.editMode && (!apps.pinned || apps.entries.count > 1)
                    buttonText: apps.pinned ? (editor.ru ? "Открепить" : "Unpin") : (editor.ru ? "Закрепить" : "Pin")
                    onClicked: {
                        if (apps.pinned) editor.dock.removeAppByDesktopId(app.model.desktop_id);
                        else editor.dock.addApp({ desktop_id: app.model.desktop_id, name: app.model.name, icon: app.model.icon });
                    }
                }
            }
        }
    }
    DockList { pinned: true }
    Heading {
        visible: running.visible
        text: ru ? "Запущенные приложения" : "Running applications"
    }
    DockList { id: running; pinned: false }
}
