import QtQuick
import QtQuick.Layouts
import "../../../"
import "../../../reusables"

ColumnLayout {
    id: editor
    required property var tab
    readonly property var ui: tab.rootObj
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
}
