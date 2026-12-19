import QtQuick
import "../"
import "../../reusables"

GuideTab {
    id: dockTab
    GuideScrollView {
        rootObj: dockTab.rootObj
        DockSettings { ui: dockTab.rootObj }
    }
}
