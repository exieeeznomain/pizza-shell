import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../../"
import "../../reusables"
import "../../reusables/buttons"
import "../../reusables/inputs"
import "../../reusables/guide"

GuideTab {
    id: macWidgetsRoot

    ConfigSection { id: barCfg; section: "bar"; defaults: ({ "position": "left", "style": "fill", "height": 48, "modules": ({}) }) }
    ConfigSection { id: dockCfg; section: "dock"; defaults: ({ "enabled": true, "position": "right", "floating": false, "cascadeScale": false, "hoverScale": 150, "elementSize": 50, "iconsOnly": true, "showRunningIndicators": true }) }
    ConfigSection { id: themeCfg; section: "theme"; defaults: ({ "blurBackground": true, "blurStyle": "liquid" }) }

    readonly property bool macLayoutActive: barCfg.values.position === "top"
        && dockCfg.values.position === "bottom"
        && dockCfg.values.floating === true
        && themeCfg.values.blurStyle === "liquid"

    property var savedLayout: null

    function setMacLayout(enabled) {
        if (enabled) {
            savedLayout = {
                barPos: barCfg.values.position,
                barStyle: barCfg.values.style,
                barHeight: barCfg.values.height,
                barModules: barCfg.values.modules,
                dockPos: dockCfg.values.position,
                dockFloating: dockCfg.values.floating,
                dockEnabled: dockCfg.values.enabled,
                dockCascade: dockCfg.values.cascadeScale,
                dockSize: dockCfg.values.elementSize
            };
            barCfg.set("position", "top");
            barCfg.set("style", "fill");
            barCfg.set("height", 30);
            barCfg.set("modules", {
                "left": ["info", "workspaces"],
                "center": [],
                "right": ["tray", ["wifi", "bt", "vol", "bat"], "timedate"]
            });
            dockCfg.set("enabled", true);
            dockCfg.set("position", "bottom");
            dockCfg.set("floating", true);
            dockCfg.set("cascadeScale", true);
            dockCfg.set("hoverScale", 145);
            dockCfg.set("elementSize", 48);
            dockCfg.set("iconsOnly", true);
            dockCfg.set("showRunningIndicators", true);
            themeCfg.set("blurBackground", true);
            themeCfg.set("blurStyle", "liquid");
        } else {
            const prev = savedLayout || { barPos: "left", barStyle: "fill", barHeight: 48, dockPos: "right", dockFloating: false, dockEnabled: true, dockCascade: false, dockSize: 50 };
            barCfg.set("position", prev.barPos || "left");
            barCfg.set("style", prev.barStyle || "fill");
            barCfg.set("height", prev.barHeight || 48);
            if (prev.barModules) barCfg.set("modules", prev.barModules);
            dockCfg.set("position", prev.dockPos || "right");
            dockCfg.set("floating", Boolean(prev.dockFloating));
            dockCfg.set("enabled", prev.dockEnabled !== false);
            dockCfg.set("cascadeScale", Boolean(prev.dockCascade));
            dockCfg.set("elementSize", prev.dockSize || 50);
        }
    }

    readonly property string targetMonitor: {
        let screens = Quickshell.screens;
        return (screens && screens.length > 0 && screens[0].name) ? screens[0].name : "eDP-1";
    }

    readonly property var widgetCatalog: [
        {
            id: "mac_date",
            title: I18n.currentLang === "ru" ? "Дата (macOS)" : "Date (macOS)",
            sizeLabel: "1×1",
            wType: "mac_date",
            wVariant: "default",
            w: 190,
            h: 190,
            icon: "󰃭",
            accent: ThemeBackend.red,
            previewTitle: Qt.formatDate(new Date(), "d"),
            previewSub: Qt.formatDate(new Date(), "ddd MMM")
        },
        {
            id: "mac_note",
            title: I18n.currentLang === "ru" ? "Заметка (macOS)" : "Note (macOS)",
            sizeLabel: "1×1",
            wType: "mac_note",
            wVariant: "default",
            w: 210,
            h: 210,
            icon: "󰎞",
            accent: ThemeBackend.yellow,
            previewTitle: I18n.currentLang === "ru" ? "Заметка" : "Note",
            previewSub: I18n.currentLang === "ru" ? "Быстрая карточка" : "Quick note"
        },
        {
            id: "mac_reminders",
            title: I18n.currentLang === "ru" ? "Список задач (macOS)" : "Reminders (macOS)",
            sizeLabel: "2×1",
            wType: "mac_reminders",
            wVariant: "default",
            w: 360,
            h: 190,
            icon: "󰉹",
            accent: ThemeBackend.blue,
            previewTitle: "3",
            previewSub: I18n.currentLang === "ru" ? "Список" : "List"
        },
        {
            id: "mac_weather_large",
            title: I18n.currentLang === "ru" ? "Погода прогноз (macOS)" : "Weather Forecast (macOS)",
            sizeLabel: "2×2",
            wType: "mac_weather",
            wVariant: "large",
            w: 340,
            h: 320,
            icon: "󰖕",
            accent: ThemeBackend.sapphire,
            previewTitle: (typeof Weather !== "undefined" && Weather.currentTemp !== "") ? (Math.round(parseFloat(Weather.currentTemp)) + "°") : "21°",
            previewSub: I18n.currentLang === "ru" ? "5 дней" : "5-day forecast"
        },
        {
            id: "mac_cpu",
            title: I18n.currentLang === "ru" ? "CPU (macOS)" : "CPU (macOS)",
            sizeLabel: "1×1",
            wType: "mac_cpu",
            wVariant: "default",
            w: 180,
            h: 180,
            icon: "󰍛",
            accent: ThemeBackend.blue,
            previewTitle: Math.round(SysData.cpu || 0) + "%",
            previewSub: "CPU"
        },
        {
            id: "mac_battery",
            title: I18n.currentLang === "ru" ? "Батарея (macOS)" : "Battery (macOS)",
            sizeLabel: "1×1",
            wType: "mac_battery",
            wVariant: "default",
            w: 180,
            h: 180,
            icon: "󰁹",
            accent: ThemeBackend.green,
            previewTitle: (SysData.batteryCapacity || 0) + "%",
            previewSub: I18n.currentLang === "ru" ? "Заряд" : "Battery"
        },
        {
            id: "mac_temp_mini",
            title: I18n.currentLang === "ru" ? "Температура мини (macOS)" : "Temp Mini (macOS)",
            sizeLabel: "½×½",
            wType: "mac_temp_mini",
            wVariant: "default",
            w: 100,
            h: 100,
            icon: "󰔏",
            accent: ThemeBackend.sapphire,
            previewTitle: (typeof Weather !== "undefined" && Weather.currentTemp !== "") ? (Math.round(parseFloat(Weather.currentTemp)) + "°") : "21°",
            previewSub: I18n.currentLang === "ru" ? "Мини" : "Mini"
        },
        {
            id: "mac_sunrise",
            title: I18n.currentLang === "ru" ? "Восход (macOS)" : "Sunrise (macOS)",
            sizeLabel: "½×½",
            wType: "mac_sunrise",
            wVariant: "default",
            w: 100,
            h: 100,
            icon: "󰖜",
            accent: ThemeBackend.yellow,
            previewTitle: "06:20",
            previewSub: I18n.currentLang === "ru" ? "Восход" : "Sunrise"
        },
        {
            id: "weather_small",
            title: I18n.currentLang === "ru" ? "Погода (Компакт)" : "Weather (Small)",
            sizeLabel: "1×1",
            wType: "weather",
            wVariant: "compact",
            w: 220,
            h: 190,
            icon: "󰖕",
            accent: ThemeBackend.blue,
            previewTitle: (typeof Weather !== "undefined" && Weather.tempString) ? Weather.tempString : "21°",
            previewSub: (typeof Weather !== "undefined" && Weather.city) ? Weather.city : "Kyiv"
        },
        {
            id: "weather_large",
            title: I18n.currentLang === "ru" ? "Погода (Подробная)" : "Weather (Large)",
            sizeLabel: "2×2",
            wType: "weather",
            wVariant: "full",
            w: 380,
            h: 320,
            icon: "󰖐",
            accent: ThemeBackend.sapphire,
            previewTitle: (typeof Weather !== "undefined" && Weather.tempString) ? Weather.tempString : "21°",
            previewSub: I18n.currentLang === "ru" ? "Прогноз на неделю" : "Weekly forecast"
        },
        {
            id: "calendar_month",
            title: I18n.currentLang === "ru" ? "Календарь (Месяц)" : "Calendar (Month)",
            sizeLabel: "2×2",
            wType: "calendar",
            wVariant: "month",
            w: 300,
            h: 310,
            icon: "󰃭",
            accent: ThemeBackend.red,
            previewTitle: Qt.formatDate(new Date(), "d"),
            previewSub: Qt.formatDate(new Date(), "MMMM yyyy")
        },
        {
            id: "clock_analog",
            title: I18n.currentLang === "ru" ? "Часы (Аналоговые)" : "Clock (Analog)",
            sizeLabel: "1×1",
            wType: "clock",
            wVariant: "analog",
            w: 200,
            h: 200,
            icon: "󰥔",
            accent: ThemeBackend.text,
            previewTitle: Qt.formatDateTime(new Date(), "HH:mm"),
            previewSub: I18n.currentLang === "ru" ? "Циферблат macOS" : "macOS Dial"
        },
        {
            id: "clock_lock",
            title: I18n.currentLang === "ru" ? "Часы (Крупные)" : "Clock (Display)",
            sizeLabel: "2×1",
            wType: "clock",
            wVariant: "lockscreen",
            w: 320,
            h: 160,
            icon: "󰔟",
            accent: ThemeBackend.mauve,
            previewTitle: Qt.formatDateTime(new Date(), "HH:mm"),
            previewSub: Qt.formatDate(new Date(), "ddd, d MMM")
        },
        {
            id: "music_player",
            title: I18n.currentLang === "ru" ? "Музыка (Плеер)" : "Music (Player)",
            sizeLabel: "2×1",
            wType: "music",
            wVariant: "full",
            w: 360,
            h: 185,
            icon: "󰎈",
            accent: ThemeBackend.pink,
            previewTitle: I18n.currentLang === "ru" ? "Сейчас играет" : "Now Playing",
            previewSub: "MPRIS"
        },
        {
            id: "battery_widget",
            title: I18n.currentLang === "ru" ? "Батарея" : "Battery",
            sizeLabel: "1×1",
            wType: "battery",
            wVariant: "default",
            w: 210,
            h: 190,
            icon: "󰁹",
            accent: ThemeBackend.green,
            previewTitle: "100%",
            previewSub: I18n.currentLang === "ru" ? "Состояние АКБ" : "Battery status"
        },
        {
            id: "notes_widget",
            title: I18n.currentLang === "ru" ? "Заметки" : "Notes",
            sizeLabel: "2×2",
            wType: "notes",
            wVariant: "default",
            w: 280,
            h: 240,
            icon: "󰎞",
            accent: ThemeBackend.yellow,
            previewTitle: I18n.currentLang === "ru" ? "Заметки" : "Notes",
            previewSub: I18n.currentLang === "ru" ? "Быстрый список" : "Quick notes"
        }
    ]

    function addMacWidget(item) {
        if (typeof WidgetSync === "undefined") return;
        let mon = macWidgetsRoot.targetMonitor;
        let id = "mac_" + item.wType + "_" + Date.now();
        let x = 60 + Math.floor(Math.random() * 120);
        let y = 60 + Math.floor(Math.random() * 120);
        WidgetSync.addWidget(mon, id, item.wType, x, y, item.w, item.h, 1.0, "", 0, item.wVariant);
    }

    GuideScrollView {
        rootObj: macWidgetsRoot.rootObj

        SettingsRow {
            rootObj: macWidgetsRoot.rootObj
            settingId: "mac_os_layout_toggle"
            icon: "󰀵"
            title: I18n.currentLang === "ru" ? "Режим macOS (1 в 1)" : "macOS Layout (1:1)"
            description: I18n.currentLang === "ru"
                ? "Переносит верхнюю панель вверх, плавающий док вниз и включает Liquid Glass"
                : "Moves menu bar to top, floating dock to bottom, and enables Liquid Glass"
            searchKeywords: "macos layout top bar bottom dock floating liquid glass toggle"

            Toggle {
                Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                checked: macWidgetsRoot.macLayoutActive
                accentColor: ThemeBackend.mauve
                onToggled: macWidgetsRoot.setMacLayout(!macWidgetsRoot.macLayoutActive)
            }
        }

        SettingsRow {
            rootObj: macWidgetsRoot.rootObj
            settingId: "mac_widgets_header"
            icon: "󰕰"
            title: I18n.currentLang === "ru" ? "Виджеты macOS (0-ss/MacShell)" : "macOS Widgets (0-ss/MacShell)"
            description: I18n.currentLang === "ru"
                ? "Добавляйте виджеты в стиле macOS Tahoe прямо на рабочий стол или откройте редактор"
                : "Add macOS Tahoe style widgets directly to your desktop or open the redactor"
            searchKeywords: "macos widgets gallery macshell weather calendar clock music"

            ClickButton {
                Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                height: rootObj.s(34)
                cornerRadius: ThemeBackend.borderRadius
                buttonIcon: "󰏫"
                buttonText: I18n.currentLang === "ru" ? "Открыть редактор" : "Open redactor"
                accentColor: ThemeBackend.mauve
                textColor: ThemeBackend.crust
                onClicked: {
                    if (typeof WidgetSync !== "undefined") {
                        WidgetSync.openRedactor(macWidgetsRoot.targetMonitor, "");
                    }
                }
            }
        }

        GridLayout {
            Layout.fillWidth: true
            Layout.topMargin: rootObj.s(8)
            columns: 2
            columnSpacing: rootObj.s(12)
            rowSpacing: rootObj.s(12)

            Repeater {
                model: macWidgetsRoot.widgetCatalog

                delegate: Rectangle {
                    id: card
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: rootObj.s(154)
                    radius: Math.min(ThemeBackend.borderRadius + rootObj.s(4), rootObj.s(18))
                    color: Qt.alpha(ThemeBackend.surface0, 0.72)
                    border.width: 1
                    border.color: cardMa.containsMouse ? Qt.alpha(card.modelData.accent, 0.55) : Qt.rgba(1, 1, 1, 0.08)
                    Behavior on border.color { ColorAnimation { duration: 150 } }

                    MouseArea {
                        id: cardMa
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.NoButton
                    }

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: rootObj.s(14)
                        spacing: rootObj.s(10)

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: rootObj.s(10)

                            Rectangle {
                                width: rootObj.s(44)
                                height: rootObj.s(44)
                                radius: rootObj.s(12)
                                color: Qt.alpha(card.modelData.accent, 0.16)
                                border.width: 1
                                border.color: Qt.alpha(card.modelData.accent, 0.35)

                                Text {
                                    anchors.centerIn: parent
                                    text: card.modelData.icon
                                    font.family: ThemeBackend.iconFont
                                    font.pixelSize: rootObj.s(22)
                                    color: card.modelData.accent
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: rootObj.s(2)

                                Text {
                                    text: card.modelData.title
                                    font.family: ThemeBackend.fontFamily
                                    font.weight: Font.Bold
                                    font.pixelSize: rootObj.s(13)
                                    color: ThemeBackend.text
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }

                                Text {
                                    text: card.modelData.previewTitle + "  ·  " + card.modelData.previewSub
                                    font.family: ThemeBackend.fontFamily
                                    font.pixelSize: rootObj.s(11)
                                    color: ThemeBackend.subtext0
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                            }

                            Rectangle {
                                implicitWidth: sizeTxt.implicitWidth + rootObj.s(12)
                                implicitHeight: rootObj.s(22)
                                radius: height / 2
                                color: Qt.rgba(1, 1, 1, 0.07)

                                Text {
                                    id: sizeTxt
                                    anchors.centerIn: parent
                                    text: card.modelData.sizeLabel
                                    font.family: ThemeBackend.fontFamily
                                    font.weight: Font.Bold
                                    font.pixelSize: rootObj.s(10)
                                    color: ThemeBackend.subtext1
                                }
                            }
                        }

                        Item { Layout.fillHeight: true }

                        RowLayout {
                            Layout.fillWidth: true

                            Text {
                                text: card.modelData.w + "×" + card.modelData.h + " px"
                                font.family: ThemeBackend.fontFamily
                                font.pixelSize: rootObj.s(11)
                                color: ThemeBackend.overlay1
                            }

                            Item { Layout.fillWidth: true }

                            ClickButton {
                                height: rootObj.s(30)
                                cornerRadius: Math.max(6, ThemeBackend.borderRadius - 2)
                                buttonIcon: "󰐕"
                                buttonText: I18n.currentLang === "ru" ? "Добавить" : "Add"
                                accentColor: card.modelData.accent
                                textColor: ThemeBackend.crust
                                onClicked: macWidgetsRoot.addMacWidget(card.modelData)
                            }
                        }
                    }
                }
            }
        }
    }
}
