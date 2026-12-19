import QtQuick
import QtQuick.Layouts
import "../../reusables"

ThemeTabState {
    id: themeTabRoot

    property alias fontDropdown: appearanceSection.fontDropdown
    property alias scrollView: scrollView

    onVisibleChanged: {
        if (!visible && fontDropdown.isOpen) fontDropdown.closePopup();
    }

    GuideScrollView {
        id: scrollView
        rootObj: themeTabRoot.rootObj
        ThemeAppearanceSection { id: appearanceSection; tab: themeTabRoot }
    }
}
