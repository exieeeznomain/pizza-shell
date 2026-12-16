import QtQuick
import QtQuick.Layouts
import "../"
import "../../"
import "../../reusables"
import "../../reusables/guide"

GuideTab {
    id: generalTabRoot

    onVisibleChanged: {
        if (!visible) {
            generalCfg.flush();
            if (langDropdown.isOpen) langDropdown.closePopup();
            if (locationPopupLoader.item) locationPopupLoader.item.close();
            isLocEditOpen = false;
        }
    }

    ConfigSection {
        id: generalCfg
        section: "general"
    }

    readonly property var generalSettings: generalCfg.values
    readonly property string currentLanguage: generalSettings.language !== undefined ? String(generalSettings.language) : I18n.currentLang
    readonly property bool muteSfx: Boolean(generalSettings.muteSfx !== undefined ? generalSettings.muteSfx : false)
    readonly property real sfxVolume: Number(generalSettings.sfxVolume !== undefined ? generalSettings.sfxVolume : 100)
    readonly property bool quickactions: Boolean(generalSettings.quickactions !== undefined ? generalSettings.quickactions : true)
    readonly property bool dailyPing: Boolean(generalSettings.dailyPing !== undefined ? generalSettings.dailyPing : true)
    readonly property bool autoUpdate: Boolean(generalSettings.autoUpdate !== undefined ? generalSettings.autoUpdate : true)
    property bool isLocEditOpen: false

    property alias langDropdown: profileSection.langDropdown
    property alias latInput: locationSection.latInput
    property alias lonInput: locationSection.lonInput

    readonly property string currentAvatarSourcePath: {
        let saved = (generalSettings && generalSettings.avatarPath !== undefined) ? String(generalSettings.avatarPath) : "";
        let path = saved !== "" ? saved : (SystemInfo.avatarPath || "");
        if (path.startsWith("file://")) {
            path = path.substring(7);
        }
        return path;
    }

    readonly property var languageCodes: I18n.languageCodes
    readonly property var languageNames: I18n.languageNames

    Connections {
        target: Location
        function onLocationUpdated() {
            if (Location.locationData && Location.locationData.latitude !== undefined) {
                latInput.text = Location.locationData.latitude.toString();
            }
            if (Location.locationData && Location.locationData.longitude !== undefined) {
                lonInput.text = Location.locationData.longitude.toString();
            }
        }
    }

    function setGeneralSetting(key, value) {
        if (typeof Config !== "undefined" && !Config.dataReady) return;
        generalCfg.set(key, value);
    }

    function setGeneralSettingDebounced(key, value) {
        if (typeof Config !== "undefined" && !Config.dataReady) return;
        generalCfg.setDebounced(key, value, 100);
    }

    function flushGeneralSettings() {
        generalCfg.flush();
    }

    function openImagePicker(initialPath) {
        imagePickerLoader.active = true;
        imagePickerLoader.item.openPicker(initialPath);
    }

    function openLocationPopup() {
        locationPopupLoader.active = true;
        locationPopupLoader.item.open();
    }

    Loader {
        id: imagePickerLoader
        active: false
        sourceComponent: ImagePicker {
            rootObj: generalTabRoot.rootObj
            onImageSelected: function(filePath, fileName) {
                generalTabRoot.setGeneralSetting("avatarPath", filePath);
            }
            onClosed: Qt.callLater(function() {
                if (!opened) imagePickerLoader.active = false;
            })
        }
    }

    Loader {
        id: locationPopupLoader
        active: false
        sourceComponent: LocationInfo {
            rootObj: generalTabRoot.rootObj
            onClosed: Qt.callLater(function() {
                if (!opened) locationPopupLoader.active = false;
            })
        }
    }

    GuideScrollView {
        rootObj: generalTabRoot.rootObj

        Text {
            text: I18n.currentLang === "ru" ? "Профиль" : "Profile"
            font.family: ThemeBackend.sfProFont
            font.weight: Font.DemiBold
            font.pixelSize: generalTabRoot.rootObj.s(13)
            color: ThemeBackend.text
            Layout.leftMargin: generalTabRoot.rootObj.s(4)
            Layout.topMargin: generalTabRoot.rootObj.s(2)
            Layout.bottomMargin: generalTabRoot.rootObj.s(-4)
        }

        GeneralProfileSection { id: profileSection; tab: generalTabRoot }

        Text {
            text: I18n.currentLang === "ru" ? "Система" : "System"
            font.family: ThemeBackend.sfProFont
            font.weight: Font.DemiBold
            font.pixelSize: generalTabRoot.rootObj.s(13)
            color: ThemeBackend.text
            Layout.leftMargin: generalTabRoot.rootObj.s(4)
            Layout.topMargin: generalTabRoot.rootObj.s(6)
            Layout.bottomMargin: generalTabRoot.rootObj.s(-4)
        }

        SettingsBlob {
            GeneralBehaviorSection { tab: generalTabRoot }

            GeneralTimeSection { tab: generalTabRoot }

            GeneralLocationSection { id: locationSection; tab: generalTabRoot }

            GeneralTelemetrySection { tab: generalTabRoot }
        }

        Text {
            text: I18n.currentLang === "ru" ? "Звуки интерфейса" : "Interface sounds"
            font.family: ThemeBackend.sfProFont
            font.weight: Font.DemiBold
            font.pixelSize: generalTabRoot.rootObj.s(13)
            color: ThemeBackend.text
            Layout.leftMargin: generalTabRoot.rootObj.s(4)
            Layout.bottomMargin: generalTabRoot.rootObj.s(-4)
        }
        GeneralAudioSection { tab: generalTabRoot }
    }
}
