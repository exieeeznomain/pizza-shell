import QtQuick
import QtQuick.Layouts
import "../../../"
import "../../../reusables"

ColumnLayout {
    id: editor
    required property var tab
    readonly property var ui: tab.rootObj
    readonly property var dock: tab.dock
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

    Heading { text: ru ? "Элементы строки меню" : "Menu bar items" }

    SettingsBlob {
        Repeater {
            model: [
                ["system", "󰀵", ru ? "Системное меню" : "System menu"],
                ["application", "󰖲", ru ? "Название приложения" : "Application name"],
                ["menus", "󰍜", ru ? "Меню приложения" : "Application menus"],
                ["tray", "󰀻", ru ? "Значки приложений" : "Status icons"],
                ["battery", "󰁹", ru ? "Аккумулятор" : "Battery"],
                ["volume", "󰕾", ru ? "Громкость" : "Volume"],
                ["wifi", "󰖩", "Wi-Fi"],
                ["bluetooth", "󰂯", "Bluetooth"],
                ["search", "󰍉", ru ? "Поиск" : "Search"],
                ["controlCenter", "󰒓", ru ? "Пункт управления" : "Control Center"],
                ["clock", "󰥔", ru ? "Дата и время" : "Date and time"]
            ]
            delegate: SettingsRow {
                id: entry
                required property var modelData
                readonly property string key: modelData[0]
                visible: key !== "battery" || !SystemInfo.isDesktop
                rootObj: editor.ui
                settingId: "bar_menu_" + key
                title: modelData[2]
                icon: modelData[1]
                showIcon: true
                verticalPadding: editor.ui.s(4)
                Toggle {
                    checked: Config.peekSetting("bar.menuItems." + entry.key, true) !== false
                    onToggled: value => Config.setSetting("bar.menuItems." + entry.key, value)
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
                            source: AppMatcher.iconSource(app.model.icon)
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
