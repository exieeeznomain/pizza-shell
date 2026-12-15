import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../"
import "../../reusables"
import "../../reusables/inputs"
import "../../reusables/guide"

SettingsBlob {
    id: section
    required property var tab
    readonly property var rootObj: tab.rootObj
    property alias fontDropdown: fontDropdown

    ConfigSection { id: barCfg; section: "bar"; defaults: ({ "position": "left", "style": "fill", "height": 48, "modules": ({}) }) }
    ConfigSection { id: dockCfg; section: "dock"; defaults: ({ "enabled": true, "position": "right", "floating": false, "cascadeScale": false, "hoverScale": 150, "elementSize": 50, "iconsOnly": true, "showRunningIndicators": true }) }
    ConfigSection { id: themeCfgMac; section: "theme"; defaults: ({ "blurBackground": true, "blurStyle": "liquid" }) }

    readonly property bool macLayoutActive: barCfg.values.position === "top"
        && dockCfg.values.position === "bottom"
        && dockCfg.values.floating === true
        && themeCfgMac.values.blurStyle === "liquid"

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
            themeCfgMac.set("blurBackground", true);
            themeCfgMac.set("blurStyle", "liquid");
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

    SettingsRow {
        rootObj: section.tab.rootObj
        settingId: "theme_macos_layout"
        icon: "󰀵"
        title: I18n.currentLang === "ru" ? "Режим macOS (1 в 1)" : "macOS Layout (1:1)"
        description: I18n.currentLang === "ru"
            ? "Переносит панель вверх, плавающий док вниз и включает Liquid Glass"
            : "Moves menu bar to top, floating dock to bottom, and enables Liquid Glass"
        searchKeywords: "macos layout top bar bottom dock floating liquid glass toggle"

        Toggle {
            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
            checked: section.macLayoutActive
            accentColor: ThemeBackend.mauve
            onToggled: section.setMacLayout(!section.macLayoutActive)
        }
    }

    SettingsRow {
        rootObj: section.tab.rootObj
        settingId: "color_mode"
        icon: "󰔎"
        title: I18n.t("guide.theme.mode.title", "Color mode")
        description: section.tab.useMatugen
            ? I18n.t("guide.theme.mode.desc", "Switch the shell, GTK, Qt and other themed apps between light and dark")
            : I18n.t("guide.theme.mode.fixed", "Fixed by the selected color theme. Choose Matugen to switch modes")
        searchKeywords: "color mode dark light theme night day white black gtk qt appearance"

        Switch {
            id: modeSwitch
            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
            implicitWidth: rootObj.s(200)
            implicitHeight: rootObj.s(32)
            cornerRadius: ThemeBackend.borderRadius
            fontPixelSize: rootObj.s(11)
            enabled: section.tab.useMatugen
            options: [
                I18n.t("guide.theme.mode.light", "Light"),
                I18n.t("guide.theme.mode.dark", "Dark")
            ]
            currentIndex: section.tab.effectiveMode === "light" ? 0 : 1
            Binding {
                target: modeSwitch
                property: "currentIndex"
                value: section.tab.effectiveMode === "light" ? 0 : 1
            }
            accentColor: ThemeBackend.mauve
            baseColor: ThemeBackend.surface1
            textColor: ThemeBackend.text
            activeTextColor: ThemeBackend.crust
            onValueChanged: function(index, value) {
                let mode = index === 0 ? "light" : "dark";
                if (mode !== section.tab.currentMode) {
                    section.tab.updateModeSetting(mode);
                }
            }
        }
    }

    SettingsRow {
        rootObj: section.tab.rootObj
        settingId: "font"
        icon: "󰛖"
        title: I18n.t("guide.theme.font.title")
        description: I18n.t("guide.theme.font.desc")
        searchKeywords: "font typeface family typography text"

        IconButton {
            Layout.preferredWidth: rootObj.s(32)
            Layout.preferredHeight: rootObj.s(32)
            Layout.alignment: Qt.AlignVCenter
            cornerRadius: rootObj.s(6)
            buttonIcon: "󰉋"
            iconFontSize: rootObj.s(14)
            accentColor: ThemeBackend.surface0
            textColor: isHoveredOrHighlighted ? ThemeBackend.text : ThemeBackend.overlay2
            onClicked: {
                let userFontsPath = Caching.stateDir + "/fonts";
                let escapeBash = function(str) { return String(str).replace(/(["\\$`])/g, '\\$1'); };
                AppMatcher.execDetached(["bash", "-c", "mkdir -p \"" + escapeBash(userFontsPath) + "\" && xdg-open \"" + escapeBash(userFontsPath) + "\""]);
            }
        }

        IconButton {
            Layout.preferredWidth: rootObj.s(32)
            Layout.preferredHeight: rootObj.s(32)
            Layout.alignment: Qt.AlignVCenter
            cornerRadius: rootObj.s(6)
            buttonIcon: "󰐕"
            iconFontSize: rootObj.s(14)
            accentColor: ThemeBackend.surface0
            textColor: isHoveredOrHighlighted ? ThemeBackend.text : ThemeBackend.overlay2
            onClicked: section.tab.openFontPicker()
        }

        Dropdown {
            id: fontDropdown
            Layout.preferredWidth: rootObj.s(220)
            Layout.preferredHeight: rootObj.s(32)
            Layout.alignment: Qt.AlignVCenter
            options: section.tab.availableFonts
            currentIndex: options.indexOf(section.tab.currentFontFamily) >= 0 ? options.indexOf(section.tab.currentFontFamily) : 0
            placeholderText: I18n.t("guide.theme.font.select")
            fontFamily: ThemeBackend.fontFamily
            useOptionAsFontFamily: true
            accentColor: ThemeBackend.mauve
            baseColor: ThemeBackend.surface0
            hoverColor: ThemeBackend.surface1
            dropdownColor: ThemeBackend.surface0
            borderColor: Qt.alpha(ThemeBackend.surface2, 0.6)
            textColor: ThemeBackend.text
            activeTextColor: ThemeBackend.crust
            cornerRadius: ThemeBackend.borderRadius
            fontPixelSize: rootObj.s(11)
            onValueChanged: function(index, value) {
                section.tab.setFontFamily(value);
            }
            onClicked: {
                section.tab.loadAvailableFonts();
            }
        }
    }

    SettingsRow {
        rootObj: section.tab.rootObj
        settingId: "border_radius"
        icon: "󰞁"
        title: I18n.t("guide.theme.radius.title")
        description: I18n.t("guide.theme.radius.desc")
        searchKeywords: "border radius corner round curvature rounding px"

        NumberSelector {
            id: radiusSelector
            implicitWidth: rootObj.s(150)
            implicitHeight: rootObj.s(32)
            from: 0
            to: 64
            stepSize: 1
            decimals: 0
            suffix: "px"
            value: section.tab.currentBorderRadius
            baseColor: ThemeBackend.surface0
            accentColor: ThemeBackend.mauve
            buttonColor: ThemeBackend.surface1
            buttonTextColor: ThemeBackend.text
            textColor: ThemeBackend.text
            subTextColor: ThemeBackend.subtext0
            borderColor: Qt.alpha(ThemeBackend.surface2, 0.6)
            cornerRadius: ThemeBackend.borderRadius
            fontFamily: ThemeBackend.fontFamily
            fontPixelSize: rootObj.s(11)
            onValueChanged: function(val) {
                let num = (typeof val === "number" && !isNaN(val)) ? val : value;
                let rounded = Math.round(num);
                let snapped = section.tab.getSnappedRadius(rounded);
                if (!isNaN(snapped) && snapped >= 0 && snapped <= 64 && section.tab.currentBorderRadius !== snapped) {
                    section.tab.setBorderRadiusDebounced(snapped);
                }
            }
            onTriggered: {
                let rounded = Math.round(radiusSelector.value);
                let snapped = section.tab.getSnappedRadius(rounded);
                section.tab.setBorderRadius(snapped);
            }
        }
    }

    SettingsRow {
        rootObj: section.tab.rootObj
        settingId: "element_opacity"
        visible: !(section.tab.currentBlurBackground && section.tab.currentBlurStyle === "liquid")
        icon: "󰃟"
        title: I18n.t("guide.theme.element_opacity.title", "Element opacity")
        description: I18n.t("guide.theme.element_opacity.desc", "Opacity of the bar, dock, widgets and every other shell element")
        searchKeywords: "element opacity transparency transparent translucent alpha bar dock widgets"

        Draggable {
            id: elementOpacitySlider
            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
            Layout.rightMargin: rootObj.s(8)
            implicitWidth: rootObj.s(220)
            implicitHeight: rootObj.s(18)
            from: 0
            to: 100
            stepSize: 1
            defaultValue: 100
            alwaysShowHandle: true
            showValueBubble: true
            valueFormatter: function(v) { return Math.round(v) + "%" }
            value: section.tab.currentElementOpacity
            backgroundColor: ThemeBackend.surface0
            accentColor: ThemeBackend.mauve
            handleColor: ThemeBackend.text
            handleBorderColor: ThemeBackend.mantle
            onMoved: function(val) {
                let rounded = Math.round(val);
                if (section.tab.currentElementOpacity !== rounded) {
                    section.tab.setElementOpacityDebounced(rounded);
                }
            }
            onDragFinished: {
                section.tab.flushThemeSettings();
            }
        }
    }

    SettingsRow {
        rootObj: section.tab.rootObj
        settingId: "blur_background"
        icon: "󰂵"
        title: I18n.t("guide.theme.blur_background.title", "Add a blurred wallpaper background")
        description: I18n.t("guide.theme.blur_background.desc", "Blur the wallpaper behind every element that uses transparency")
        searchKeywords: "blur blurred wallpaper background frosted glass liquid glass apple transparency opacity"

        Switch {
            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
            implicitWidth: rootObj.s(200)
            implicitHeight: rootObj.s(32)
            cornerRadius: ThemeBackend.borderRadius
            fontPixelSize: rootObj.s(11)
            enabled: section.tab.currentBlurBackground
            options: [
                I18n.t("guide.theme.blur_background.style.blur", "Blur"),
                I18n.t("guide.theme.blur_background.style.liquid", "Liquid glass")
            ]
            currentIndex: section.tab.currentBlurStyle === "liquid" ? 1 : 0
            accentColor: ThemeBackend.mauve
            baseColor: ThemeBackend.surface1
            textColor: ThemeBackend.text
            activeTextColor: ThemeBackend.crust
            onValueChanged: function(index, value) {
                section.tab.updateBlurStyleSetting(index === 1 ? "liquid" : "blur");
            }
        }

        Toggle {
            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
            checked: section.tab.currentBlurBackground
            accentColor: ThemeBackend.mauve
            baseColor: ThemeBackend.surface1
            handleColor: ThemeBackend.crust
            handleOffColor: ThemeBackend.text
            onToggled: function(val) {
                section.tab.updateBlurBackgroundSetting(val);
            }
        }
    }

    SettingsRow {
        rootObj: section.tab.rootObj
        settingId: "liquid_blur"
        visible: section.tab.currentBlurBackground && section.tab.currentBlurStyle === "liquid"
        icon: "󰂵"
        title: I18n.currentLang === "ru" ? "Размытие стекла" : "Liquid glass blur"
        description: I18n.currentLang === "ru" ? "Интенсивность матового размытия фона под стеклом" : "Strength of the frosted blur behind liquid glass"
        searchKeywords: "liquid glass blur frost размытие"

        Draggable {
            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
            Layout.rightMargin: rootObj.s(8)
            implicitWidth: rootObj.s(220)
            implicitHeight: rootObj.s(18)
            from: 0
            to: 200
            stepSize: 5
            defaultValue: 100
            alwaysShowHandle: true
            showValueBubble: true
            valueFormatter: function(v) { return Math.round(v) + "%" }
            value: section.tab.currentLiquidBlur
            backgroundColor: ThemeBackend.surface0
            accentColor: ThemeBackend.mauve
            handleColor: ThemeBackend.text
            handleBorderColor: ThemeBackend.mantle
            onMoved: function(val) {
                let rounded = Math.round(val);
                if (section.tab.currentLiquidBlur !== rounded) section.tab.setLiquidBlurDebounced(rounded);
            }
            onDragFinished: section.tab.flushThemeSettings()
        }
    }

    SettingsRow {
        rootObj: section.tab.rootObj
        settingId: "liquid_darkness"
        visible: section.tab.currentBlurBackground && section.tab.currentBlurStyle === "liquid"
        icon: "󰃟"
        title: I18n.currentLang === "ru" ? "Затемнение стекла" : "Liquid glass darkening"
        description: I18n.currentLang === "ru" ? "Плотность тёмного тона на боковой панели, меню и виджетах" : "Dark tint density on panels, menus and widgets"
        searchKeywords: "liquid glass darkness tint затемнение"

        Draggable {
            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
            Layout.rightMargin: rootObj.s(8)
            implicitWidth: rootObj.s(220)
            implicitHeight: rootObj.s(18)
            from: 0
            to: 100
            stepSize: 1
            defaultValue: 35
            alwaysShowHandle: true
            showValueBubble: true
            valueFormatter: function(v) { return Math.round(v) + "%" }
            value: section.tab.currentLiquidDarkness
            backgroundColor: ThemeBackend.surface0
            accentColor: ThemeBackend.mauve
            handleColor: ThemeBackend.text
            handleBorderColor: ThemeBackend.mantle
            onMoved: function(val) {
                let rounded = Math.round(val);
                if (section.tab.currentLiquidDarkness !== rounded) section.tab.setLiquidDarknessDebounced(rounded);
            }
            onDragFinished: section.tab.flushThemeSettings()
        }
    }

    SettingsRow {
        rootObj: section.tab.rootObj
        settingId: "liquid_refraction"
        visible: section.tab.currentBlurBackground && section.tab.currentBlurStyle === "liquid"
        icon: "󰍉"
        title: I18n.currentLang === "ru" ? "Преломление краёв" : "Edge refraction"
        description: I18n.currentLang === "ru" ? "Сила оптического преломления фона на кромке стекла" : "Optical refraction strength along glass edges"
        searchKeywords: "liquid glass refraction lens преломление"

        Draggable {
            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
            Layout.rightMargin: rootObj.s(8)
            implicitWidth: rootObj.s(220)
            implicitHeight: rootObj.s(18)
            from: 0
            to: 200
            stepSize: 5
            defaultValue: 100
            alwaysShowHandle: true
            showValueBubble: true
            valueFormatter: function(v) { return Math.round(v) + "%" }
            value: section.tab.currentLiquidRefraction
            backgroundColor: ThemeBackend.surface0
            accentColor: ThemeBackend.mauve
            handleColor: ThemeBackend.text
            handleBorderColor: ThemeBackend.mantle
            onMoved: function(val) {
                let rounded = Math.round(val);
                if (section.tab.currentLiquidRefraction !== rounded) section.tab.setLiquidRefractionDebounced(rounded);
            }
            onDragFinished: section.tab.flushThemeSettings()
        }
    }

    SettingsRow {
        rootObj: section.tab.rootObj
        settingId: "liquid_rim"
        visible: section.tab.currentBlurBackground && section.tab.currentBlurStyle === "liquid"
        icon: "󰌵"
        title: I18n.currentLang === "ru" ? "Блик кромки" : "Edge specular rim"
        description: I18n.currentLang === "ru" ? "Яркость глянцевого блика по контуру стекла" : "Brightness of the specular highlight along the glass rim"
        searchKeywords: "liquid glass rim highlight gloss блик кромка"

        Draggable {
            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
            Layout.rightMargin: rootObj.s(8)
            implicitWidth: rootObj.s(220)
            implicitHeight: rootObj.s(18)
            from: 0
            to: 200
            stepSize: 5
            defaultValue: 100
            alwaysShowHandle: true
            showValueBubble: true
            valueFormatter: function(v) { return Math.round(v) + "%" }
            value: section.tab.currentLiquidRim
            backgroundColor: ThemeBackend.surface0
            accentColor: ThemeBackend.mauve
            handleColor: ThemeBackend.text
            handleBorderColor: ThemeBackend.mantle
            onMoved: function(val) {
                let rounded = Math.round(val);
                if (section.tab.currentLiquidRim !== rounded) section.tab.setLiquidRimDebounced(rounded);
            }
            onDragFinished: section.tab.flushThemeSettings()
        }
    }

    SettingsRow {
        rootObj: section.tab.rootObj
        settingId: "liquid_saturation"
        visible: section.tab.currentBlurBackground && section.tab.currentBlurStyle === "liquid"
        icon: "󰏘"
        title: I18n.currentLang === "ru" ? "Насыщенность фона" : "Glass saturation"
        description: I18n.currentLang === "ru" ? "Насыщенность цветов обоев сквозь стекло" : "Color vibrancy of the wallpaper seen through glass"
        searchKeywords: "liquid glass saturation color насыщенность"

        Draggable {
            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
            Layout.rightMargin: rootObj.s(8)
            implicitWidth: rootObj.s(220)
            implicitHeight: rootObj.s(18)
            from: 50
            to: 200
            stepSize: 5
            defaultValue: 120
            alwaysShowHandle: true
            showValueBubble: true
            valueFormatter: function(v) { return Math.round(v) + "%" }
            value: section.tab.currentLiquidSaturation
            backgroundColor: ThemeBackend.surface0
            accentColor: ThemeBackend.mauve
            handleColor: ThemeBackend.text
            handleBorderColor: ThemeBackend.mantle
            onMoved: function(val) {
                let rounded = Math.round(val);
                if (section.tab.currentLiquidSaturation !== rounded) section.tab.setLiquidSaturationDebounced(rounded);
            }
            onDragFinished: section.tab.flushThemeSettings()
        }
    }

}
