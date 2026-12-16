import QtQuick
import QtQuick.Layouts
import "../../../"

Rectangle {
    id: preview
    required property var tab
    readonly property var panel: tab.panel
    readonly property var item: panel?.snapshotItem ?? null
    readonly property bool ready: !!(visible && tab.isCurrent && panel?.visible && item && item.width > 0 && item.height > 0)
    property var frame: null
    property bool capturing: false
    Layout.fillWidth: true
    Layout.preferredHeight: tab.rootObj.s(58)
    color: ThemeBackend.isLight ? "#d5dae4" : "#383940"
    radius: tab.rootObj.s(10)
    clip: true

    // The panel has a separate scene graph. Keep its grab alive while the image uses the URL.
    function refresh() {
        if (!ready || capturing) return;
        const source = item;
        capturing = source.grabToImage(result => {
            capturing = false;
            if (ready && item === source) frame = result;
        });
    }

    onItemChanged: frame = null
    onReadyChanged: if (!ready) frame = null
    Timer {
        running: preview.ready
        interval: 1000
        triggeredOnStart: true
        repeat: true
        onTriggered: preview.refresh()
    }
    Connections {
        target: Config
        function onRawSettingsChanged() { if (preview.ready) settle.restart(); }
    }
    Timer { id: settle; interval: 200; onTriggered: preview.refresh() }

    Image {
        anchors.fill: parent
        anchors.margins: tab.rootObj.s(8)
        source: preview.frame ? preview.frame.url : ""
        fillMode: Image.PreserveAspectFit
        cache: false
        mipmap: true
    }
    Text {
        anchors.centerIn: parent
        visible: !preview.ready
        color: ThemeBackend.text
        font.family: ThemeBackend.sfProFont
        font.pixelSize: tab.rootObj.s(13)
        text: I18n.currentLang === "ru" ? "Панель скрыта" : "Menu bar hidden"
    }
}
