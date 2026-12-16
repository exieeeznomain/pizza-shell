import QtQuick
import QtQuick.Layouts
import "../../reusables"
import "general"

BarGeneralState {
    id: barTabRoot

    onVisibleChanged: {
        if (visible) placementSection.barMonitorSelector.reloadMonitors();
    }

    GuideScrollView {
        rootObj: barTabRoot.rootObj
        spacing: rootObj.s(12)

        BarSnapshot { tab: barTabRoot }

        BarPlacementSection { id: placementSection; tab: barTabRoot }

        BarLayoutEditor { tab: barTabRoot }
    }
}
