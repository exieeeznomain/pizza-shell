import QtQuick
import Quickshell
import Quickshell.Io
import "../"
import "../../"
import "../../reusables"
import QtQuick.Window
import "../../bar"
import "ThemeFontCache.js" as FontCache

GuideTab {
    id: themeTabRoot

    ConfigSection {
        id: themeCfg
        section: "theme"
    }

    ConfigSection {
        id: barCfg
        section: "bar"
    }

    property var christmasBarRestore: ({})

    JsonStateFile {
        id: christmasBarState
        path: Caching.stateDir + "/christmas_bar_restore.json"
        onLoaded: (json) => themeTabRoot.christmasBarRestore = JSON.parse(json) || {}
    }

    readonly property var themeSettings: themeCfg.values
    readonly property string currentFontFamily: themeSettings.fontFamily !== undefined ? String(themeSettings.fontFamily) : ThemeBackend.fontFamily
    readonly property int currentBorderRadius: themeSettings.borderRadius !== undefined ? Number(themeSettings.borderRadius) : ThemeBackend.borderRadius
    readonly property int currentElementOpacity: themeSettings.elementOpacity !== undefined ? Number(themeSettings.elementOpacity) : 100
    readonly property string currentBlurStyle: themeSettings.blurStyle === "liquid" ? "liquid" : "blur"
    readonly property bool currentBlurBackground: themeSettings.blurBackground !== undefined ? Boolean(themeSettings.blurBackground) : false
    readonly property int currentLiquidBlur: themeSettings.liquidBlur !== undefined ? Number(themeSettings.liquidBlur) : 100
    readonly property int currentLiquidDarkness: themeSettings.liquidDarkness !== undefined ? Number(themeSettings.liquidDarkness) : 35
    readonly property int currentLiquidRefraction: themeSettings.liquidRefraction !== undefined ? Number(themeSettings.liquidRefraction) : 100
    readonly property int currentLiquidRim: themeSettings.liquidRim !== undefined ? Number(themeSettings.liquidRim) : 100
    readonly property int currentLiquidSaturation: themeSettings.liquidSaturation !== undefined ? Number(themeSettings.liquidSaturation) : 120
    readonly property bool currentChristmasDecorations: themeSettings.christmasDecorations === true
    readonly property bool useMatugen: themeSettings.matugen !== undefined ? Boolean(themeSettings.matugen) : true
    readonly property string currentMode: themeSettings.mode === "light" ? "light" : "dark"
    readonly property string effectiveMode: useMatugen ? currentMode : Matugen.modeOfColors(themeSettings.colors)

    property var curatedFonts: ThemeBackend.bundledNames
    property var blockedFontPatterns: [".notdef", "cursor", "emoji", "symbol", "pcf"]
    property var availableFonts: []

    function loadAvailableFonts() {
        if (availableFonts.length > 0) return;
        if (FontCache.fonts && FontCache.fonts.length > 0) {
            let cached = FontCache.fonts;
            if (themeTabRoot.currentFontFamily && cached.indexOf(themeTabRoot.currentFontFamily) === -1) {
                cached = cached.concat([themeTabRoot.currentFontFamily]);
            }
            themeTabRoot.availableFonts = cached;
            return;
        }
        let curated = themeTabRoot.curatedFonts;
        let dedupedCurated = [];
        let seen = new Set();

        for (let i = 0; i < curated.length; i++) {
            let key = curated[i].toLowerCase().trim();
            if (!seen.has(key)) {
                seen.add(key);
                dedupedCurated.push(curated[i]);
            }
        }

        let rest = [];
        let raw = Qt.fontFamilies();
        for (let i = 0; i < raw.length; i++) {
            let name = raw[i];
            let key = name.toLowerCase().trim();

            if (seen.has(key)) continue;

            let blocked = false;
            for (let j = 0; j < themeTabRoot.blockedFontPatterns.length; j++) {
                if (key.indexOf(themeTabRoot.blockedFontPatterns[j]) !== -1) {
                    blocked = true;
                    break;
                }
            }
            if (blocked) continue;

            seen.add(key);
            rest.push(name);
        }
        rest.sort(function(a, b) { return a.localeCompare(b); });
        let combined = dedupedCurated.concat(rest);
        FontCache.fonts = combined;
        if (themeTabRoot.currentFontFamily && combined.indexOf(themeTabRoot.currentFontFamily) === -1) {
            combined = combined.concat([themeTabRoot.currentFontFamily]);
        }
        themeTabRoot.availableFonts = combined;
    }

    readonly property string currentWallpaperPath: Wallpaper.getWallpaperPath(Window.window?.screen?.name || "") || Wallpaper.getWallpaperPath("")

    Component.onCompleted: loadAvailableFonts()
    onVisibleChanged: {
        if (visible) loadAvailableFonts();
        else themeCfg.flush();
    }

    function setFontFamily(family) {
        themeCfg.set("fontFamily", family);
    }

    function setBorderRadius(val) {
        themeCfg.set("borderRadius", val);
        if (typeof ThemeBackend !== "undefined") {
            ThemeBackend.reloadColors();
        }
    }

    function setBorderRadiusDebounced(val) {
        themeCfg.setDebounced("borderRadius", val, 250);
    }

    function setElementOpacityDebounced(val) {
        themeCfg.setDebounced("elementOpacity", val, 100);
    }

    function flushThemeSettings() {
        themeCfg.flush();
    }

    function updateBlurBackgroundSetting(val) {
        themeCfg.set("blurBackground", val);
    }

    function updateBlurStyleSetting(val) {
        themeCfg.set("blurStyle", val);
    }

    function setLiquidBlurDebounced(val) { themeCfg.setDebounced("liquidBlur", val, 60); }
    function setLiquidDarknessDebounced(val) { themeCfg.setDebounced("liquidDarkness", val, 60); }
    function setLiquidRefractionDebounced(val) { themeCfg.setDebounced("liquidRefraction", val, 60); }
    function setLiquidRimDebounced(val) { themeCfg.setDebounced("liquidRim", val, 60); }
    function setLiquidSaturationDebounced(val) { themeCfg.setDebounced("liquidSaturation", val, 60); }

    function updateChristmasDecorationsSetting(val) {
        themeCfg.set("christmasDecorations", val);
        if (val) applyChristmasBarFaces();
        else restoreChristmasBarFaces();
    }

    function applyChristmasBarFaces() {
        let restore = {};
        let patch = {};
        let ids = BarModuleRegistry.moduleIds();
        for (let i = 0; i < ids.length; i++) {
            let t = BarModuleRegistry.types[ids[i]];
            let target = ids[i] === "workspaces" ? "christmas-2" : "christmas";
            if (!t.styleKey || !t.variants || !t.variants[target]) continue;
            let current = BarModuleRegistry.getModuleVariant(ids[i]);
            if (String(current).indexOf("christmas") === 0) continue;
            restore[t.styleKey] = { before: current, applied: target };
            patch[t.styleKey] = target;
        }
        themeTabRoot.christmasBarRestore = restore;
        christmasBarState.save(restore);
        barCfg.setMany(patch);
    }

    function restoreChristmasBarFaces() {
        let restore = themeTabRoot.christmasBarRestore || {};
        let bar = (Config.rawSettings && Config.rawSettings.bar) || {};
        let patch = {};
        let keys = Object.keys(restore);
        for (let i = 0; i < keys.length; i++) {
            let entry = restore[keys[i]];
            if (entry && bar[keys[i]] === entry.applied) patch[keys[i]] = entry.before;
        }
        themeTabRoot.christmasBarRestore = {};
        christmasBarState.save({});
        barCfg.setMany(patch);
    }

    function updateModeSetting(mode) {
        themeCfg.setMany({mode: mode, matugen: true, activePreset: "Matugen"});
        AppTheming.requestColorSchemeSync();

        let wallpaper = themeTabRoot.currentWallpaperPath || Matugen.lastWallpaper;
        if (wallpaper && wallpaper !== "") {
            Matugen.generate(wallpaper, mode, themeSettings.schemeType);
        }
    }

    property var currentPreviewLoader: null

    Component {
        id: dynamicFontLoaderComp
        FontLoader {}
    }

    Timer {
        id: fontLoadDelay
        interval: 100
        property string targetPath: ""
        onTriggered: {
            if (themeTabRoot.currentPreviewLoader) {
                themeTabRoot.currentPreviewLoader.destroy();
                themeTabRoot.currentPreviewLoader = null;
            }

            if (targetPath !== "") {
                themeTabRoot.currentPreviewLoader = dynamicFontLoaderComp.createObject(themeTabRoot, { source: "file://" + targetPath });
            }

            if (fontPickerLoader.item) fontPickerLoader.item.close();
        }
    }

    Process {
        id: fontInstallProcess
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                let out = this.text.trim();
                if (out !== "") {
                    let idx = out.indexOf('|');
                    if (idx !== -1) {
                        let fName = out.substring(0, idx).trim();
                        let fPath = out.substring(idx + 1).trim();

                        ThemeBackend.scanFonts();

                        themeTabRoot.setFontFamily(fName);

                        if (themeTabRoot.availableFonts.indexOf(fName) === -1) {
                            let arr = themeTabRoot.availableFonts.slice();
                            arr.push(fName);
                            themeTabRoot.availableFonts = arr;
                        }

                        fontLoadDelay.targetPath = fPath;
                        fontLoadDelay.start();
                    }
                }
            }
        }
    }

    function installFont(filePath, fileName) {
        if (!filePath || filePath.trim() === "" || !fileName || fileName.trim() === "") {
            return;
        }

        let userFontsPath = Caching.stateDir + "/fonts";
        let escapeBash = function(str) { return String(str).replace(/(["\\$`])/g, '\\$1'); };

        let script = 
            "D=\"" + escapeBash(userFontsPath) + "\"; " +
            "B=\"" + escapeBash(fileName) + "\"; " +
            "S=\"" + escapeBash(filePath) + "\"; " +
            "mkdir -p \"$D\"; " +
            "if [ ! -f \"$D/$B\" ]; then cp \"$S\" \"$D/$B\"; fi; " +
            "F=\"$D/$B\"; " +
            "FAM=$(fc-query -f \"%{family}\" \"$F\" 2>/dev/null | cut -d, -f1); " +
            "if [ -z \"$FAM\" ]; then FAM=$(basename \"$F\" | sed 's/\\.[^.]*$//'); fi; " +
            "STL=$(fc-query -f \"%{style}\" \"$F\" 2>/dev/null | cut -d, -f1); " +
            "if [ -n \"$STL\" ] && [ \"$STL\" != \"Regular\" ]; then " +
                "echo \"$FAM $STL|$F\"; " +
            "else " +
                "echo \"$FAM|$F\"; " +
            "fi;";

        fontInstallProcess.command = ["bash", "-c", script];
        fontInstallProcess.running = true;
    }

    function openFontPicker() {
        fontPickerLoader.active = true;
        fontPickerLoader.item.openPicker();
    }

    Loader {
        id: fontPickerLoader
        active: false
        sourceComponent: FontPicker {
            rootObj: themeTabRoot.rootObj
            onFontSelected: function(filePath, fileName) {
                if (filePath && filePath.trim() !== "" && fileName && fileName.trim() !== "") {
                    themeTabRoot.installFont(filePath, fileName);
                }
            }
            onClosed: Qt.callLater(function() {
                if (!opened) fontPickerLoader.active = false;
            })
        }
    }
}
