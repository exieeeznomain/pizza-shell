import QtQuick
import QtQuick.Layouts
import "../../"
import "../../reusables"
import "../../reusables/guide"

SettingsRow {
    id: section
    required property var tab
    required property string typeId
    property string faceFile: "Default.qml"
    property var sampleModel: ({})

    readonly property bool ru: I18n.currentLang === "ru"
    readonly property var styles: [
        { id: "banner", name: ru ? "Баннер" : "Banner" },
        { id: "compact", name: ru ? "Компактный" : "Compact" },
        { id: "detailed", name: ru ? "Подробный" : "Detailed" }
    ]

    rootObj: tab.rootObj
    settingId: "notifications_" + typeId + "_style"

    bottomContent: ColumnLayout {
        Layout.fillWidth: true
        spacing: section.rootObj.s(8)
        Repeater {
            model: section.styles
            delegate: NotificationStyleCard {
                required property var modelData
                tab: section.tab
                variant: modelData
                faceFile: section.faceFile
                sampleModel: section.sampleModel
                selected: section.tab.styleOf(section.typeId) === modelData.id
                onPicked: id => section.tab.setStyle(section.typeId, id)
            }
        }
    }
}
