import QtQuick
import QtQuick.Layouts
import "../../"

Rectangle {
    id: map
    required property var tab
    readonly property var screens: tab.activeOutputs
    readonly property real leftEdge: screens.length ? Math.min(...screens.map(m => m.logical.x)) : 0
    readonly property real topEdge: screens.length ? Math.min(...screens.map(m => m.logical.y)) : 0
    readonly property real spanX: screens.length ? Math.max(...screens.map(m => m.logical.x + m.logical.width)) - leftEdge : 1
    readonly property real spanY: screens.length ? Math.max(...screens.map(m => m.logical.y + m.logical.height)) - topEdge : 1
    readonly property real ratio: Math.max(0.001, Math.min((scene.width-28)/spanX, (scene.height-22)/spanY))
    readonly property real originX: (scene.width - spanX * ratio)/2 - leftEdge * ratio
    readonly property real originY: (scene.height - spanY * ratio)/2 - topEdge * ratio
    Layout.fillWidth: true
    implicitHeight: tab.rootObj.s(219)
    radius: tab.rootObj.s(15)
    color: ThemeBackend.isLight ? "#68ffffff" : "#42000000"
    border.color: Qt.alpha(ThemeBackend.text, 0.10)

    function drop(output, dx, dy) {
        const r = output.logical;
        const x = r.x + dx/ratio, y = r.y + dy/ratio;
        let best = null, score = Infinity;
        function snap(a,b) {
            if (screens.some(o => o !== output && o.name !== output.name
                && a < o.logical.x + o.logical.width && a+r.width > o.logical.x
                && b < o.logical.y + o.logical.height && b+r.height > o.logical.y)) return;
            const distance = Math.hypot(a-x,b-y);
            if (distance < score) { score = distance; best = [Math.round(a),Math.round(b)]; }
        }
        for (const other of screens) {
            if (other.name === output.name) continue;
            const t = other.logical;
            const alignedX = Math.abs(t.x-x)*ratio < 10 ? t.x : Math.max(t.x-r.width+1,Math.min(x,t.x+t.width-1));
            const alignedY = Math.abs(t.y-y)*ratio < 10 ? t.y : Math.max(t.y-r.height+1,Math.min(y,t.y+t.height-1));
            snap(t.x-r.width,alignedY);
            snap(t.x+t.width,alignedY);
            snap(alignedX,t.y-r.height);
            snap(alignedX,t.y+t.height);
        }
        if (best && (best[0] !== r.x || best[1] !== r.y)) tab.change(output.name,"position",best);
    }
    Text {
        id: hint
        anchors.top: parent.top
        anchors.topMargin: map.tab.rootObj.s(12)
        anchors.horizontalCenter: parent.horizontalCenter
        text: map.screens.length > 1
            ? (map.tab.ru ? "Перетащите экраны, чтобы изменить расположение" : "Drag displays to rearrange them")
            : (map.tab.ru ? "Выберите экран" : "Select a display")
        color: ThemeBackend.text
        font.family: ThemeBackend.sfProFont
        font.pixelSize: map.tab.rootObj.s(13)
    }
    Item {
        id: scene
        anchors { top: hint.bottom; left: parent.left; right: parent.right; bottom: chips.top }
        clip: true
        Repeater {
            model: map.screens
            delegate: Rectangle {
                id: screenTile
                required property var modelData
                readonly property var rect: modelData.logical
                readonly property bool chosen: map.tab.selectedOutput?.name === modelData.name
                x: map.originX + rect.x*map.ratio + 2 + drag.dx
                y: map.originY + rect.y*map.ratio + 2 + drag.dy
                width: Math.max(4,rect.width*map.ratio-4)
                height: Math.max(4,rect.height*map.ratio-4)
                z: drag.pressed ? 2 : 1
                radius: 8
                color: "#14161e"
                border.width: chosen ? 3 : 1
                border.color: chosen ? "#48aaff" : "#708899aa"
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 5
                    radius: 4
                    gradient: Gradient {
                        GradientStop { position: 0; color: "#348aff" }
                        GradientStop { position: 0.65; color: "#3447ad" }
                        GradientStop { position: 1; color: "#562d86" }
                    }
                    Rectangle {
                        visible: screenTile.modelData.primary
                        anchors { top: parent.top; left: parent.left; right: parent.right }
                        height: 5
                        radius: 2
                        color: "white"
                    }
                    Text {
                        anchors.centerIn: parent
                        width: parent.width-6
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        text: screenTile.modelData.name
                        color: "white"
                        font.family: ThemeBackend.sfProFont
                        font.weight: Font.DemiBold
                        font.pixelSize: map.tab.rootObj.s(12)
                    }
                }
                MouseArea {
                    id: drag
                    anchors.fill: parent
                    property point start
                    property real dx: 0
                    property real dy: 0
                    preventStealing: true
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    onPressed: mouse => {
                        map.tab.selectedName = screenTile.modelData.name;
                        start = mapToItem(scene,mouse.x,mouse.y);
                    }
                    onPositionChanged: mouse => {
                        if (!pressed || map.screens.length < 2) return;
                        const p = mapToItem(scene,mouse.x,mouse.y);
                        dx = p.x-start.x;
                        dy = p.y-start.y;
                    }
                    onReleased: {
                        if (Math.hypot(dx,dy)>5) map.drop(screenTile.modelData,dx,dy);
                        dx = dy = 0;
                    }
                    onCanceled: dx = dy = 0
                }
            }
        }
    }
    Row {
        id: chips
        anchors.bottom: parent.bottom
        anchors.bottomMargin: map.tab.rootObj.s(12)
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 6
        Repeater {
            model: map.tab.monitorsList
            delegate: Rectangle {
                required property var modelData
                readonly property bool selected: map.tab.selectedOutput?.name === modelData.name
                width: Math.min(label.implicitWidth+24, (map.width-18)/map.tab.monitorsList.length-6)
                height: map.tab.rootObj.s(28)
                radius: 8
                color: selected ? "#0064d8" : Qt.alpha(ThemeBackend.text,0.09)
                Text {
                    id: label
                    anchors.centerIn: parent
                    width: parent.width-12
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    text: modelData.name + (!modelData.active ? (map.tab.ru ? " · Выкл." : " · Off") : modelData.primary ? (map.tab.ru ? " · Основной" : " · Main") : "")
                    color: parent.selected ? "white" : ThemeBackend.text
                    font.family: ThemeBackend.sfProFont
                    font.pixelSize: map.tab.rootObj.s(12)
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: map.tab.selectedName = modelData.name }
            }
        }
    }
}
