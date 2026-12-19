import QtQuick
import QtQuick.Layouts
import "../../../"
import "../../../reusables"
import "../../../reusables/guide"

SettingsBlob {
    id: section
    required property var tab
    readonly property var rootObj: tab.rootObj
    property alias barMonitorSelector: barMonitorSelector

    SettingsRow {
        rootObj: section.tab.rootObj
        settingId: "bar_monitors"
        searchKeywords: "bar monitors displays screens outputs multi-monitor visibility show hide"
        icon: "󰍹"
        title: I18n.t("guide.bar.monitors.title", "Monitors")
        description: I18n.t("guide.bar.monitors.desc", "Select which monitors display the bar")

        MonitorSelector {
            id: barMonitorSelector
            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
            allowEmpty: true
            manageSelection: false
            selectedMonitors: section.tab.barMonitors
            buttonHeight: rootObj.s(32)
            buttonCornerRadius: rootObj.s(8)
            buttonHorizontalPadding: rootObj.s(12)
            textFontSize: Math.round(rootObj.s(11))
            spacing: rootObj.s(8)
            activeColor: ThemeBackend.mauve
            activeTextColor: ThemeBackend.crust
            inactiveColor: ThemeBackend.surface1
            inactiveTextColor: ThemeBackend.text
            bgOpacity: 1.0
            onSelectionChanged: function(selected) {
                section.tab.setBarMonitors(selected);
            }
        }
    }

    SettingsRow {
        rootObj: section.rootObj
        settingId: "bar_background"
        searchKeywords: "menu bar background transparent верхняя панель строка меню без фона прозрачная"
        icon: "󰘖"
        title: I18n.currentLang === "ru" ? "Фон строки меню" : "Menu bar background"
        description: I18n.currentLang === "ru"
            ? "Выключите, чтобы убрать подложку и размытие под верхней панелью."
            : "Turn off to remove the backdrop and blur behind the top bar."

        Toggle {
            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
            checked: Config.peekSetting("bar.background", true) !== false
            onToggled: value => Config.setSetting("bar.background", value)
        }
    }

    SettingsRow {
        id: widthInnerBox
        visible: section.tab.barPosition !== "top"
        rootObj: section.tab.rootObj
        settingId: section.tab.barPosition === "top" ? "" : "bar_width"
        searchKeywords: "bar width height length size percentage span"
        icon: "󰘖"
        title: {
            if (section.tab.barPosition === "left" || section.tab.barPosition === "right") {
                let h = I18n.t("guide.bar.height.title");
                if (h && h !== "guide.bar.height.title") return h;
                let w = I18n.t("guide.bar.width.title");
                if (w && w.indexOf("Width") !== -1) return w.replace("Width", "Height");
                if (w && w.indexOf("width") !== -1) return w.replace("width", "height");
                return w;
            }
            return I18n.t("guide.bar.width.title");
        }
        description: {
            if (section.tab.barPosition === "left" || section.tab.barPosition === "right") {
                let h = I18n.t("guide.bar.height.desc");
                if (h && h !== "guide.bar.height.desc") return h;
                let w = I18n.t("guide.bar.width.desc");
                if (w && w.indexOf("Width") !== -1) return w.replace("Width", "Height");
                if (w && w.indexOf("width") !== -1) return w.replace("width", "height");
                return w;
            }
            return I18n.t("guide.bar.width.desc");
        }

        Draggable {
            id: barWidthSlider
            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
            Layout.rightMargin: rootObj.s(8)
            implicitWidth: rootObj.s(178)
            implicitHeight: rootObj.s(18)
            from: 5
            to: 100
            stepSize: 1
            defaultValue: 100
            showValueBubble: true
            valueFormatter: function(v) { return Math.round(v) + "%" }
            value: section.tab.currentBarWidth
            backgroundColor: Qt.alpha(ThemeBackend.text, 0.14)
            accentColor: "#007aff"
            handleColor: "white"
            handleBorderColor: ThemeBackend.mantle
            onMoved: function(val) {
                let rounded = Math.round(val);
                if (section.tab.currentBarWidth !== rounded) {
                    section.tab.setBarSettingDebounced("width", rounded);
                }
            }
            onDragFinished: {
                section.tab.flushBarSettings();
            }
        }
    }

    SettingsRow {
        rootObj: section.tab.rootObj
        settingId: "bar_thickness"
        searchKeywords: "bar thickness height size scale slim compact tall"
        icon: "󰘖"
        title: I18n.t("guide.bar.thickness.title", "Bar thickness")
        description: I18n.t("guide.bar.thickness.desc", "Change how thick the bar is, modules scale to fit")

        Draggable {
            id: barThicknessSlider
            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
            Layout.rightMargin: rootObj.s(8)
            implicitWidth: rootObj.s(178)
            implicitHeight: rootObj.s(18)
            from: 28
            to: 48
            stepSize: 1
            defaultValue: 40
            showValueBubble: true
            valueFormatter: function(v) { return Math.round(v / 40 * 100) + "%" }
            value: section.tab.currentBarThickness
            backgroundColor: Qt.alpha(ThemeBackend.text, 0.14)
            accentColor: "#007aff"
            handleColor: "white"
            handleBorderColor: ThemeBackend.mantle
            onMoved: function(val) {
                let rounded = Math.round(val);
                if (section.tab.currentBarThickness !== rounded) {
                    section.tab.setBarSettingDebounced("height", rounded);
                }
            }
            onDragFinished: {
                section.tab.flushBarSettings();
            }
        }
    }
}
