import QtQuick
import QtQuick.Layouts
import "../../"
import "../../reusables"
import "../../reusables/guide"

ColumnLayout {
    id: controls
    required property var tab
    required property var output
    readonly property bool ru: tab.ru
    readonly property var modes: output.modes || []
    readonly property var resolutions: Array.from(new Set(modes.map(sizeOf))).sort((a,b) => {
        const x = a.split("x"), y = b.split("x");
        return y[0]*y[1] - x[0]*x[1];
    })
    readonly property var rates: Array.from(new Set(modes.filter(m => sizeOf(m) === output.dimensions)
        .map(m => m.refresh_rate))).sort((a,b) => b-a)
    readonly property var rotations: ["normal", "90", "180", "270", "flipped", "flipped-90", "flipped-180", "flipped-270"]
    readonly property var scales: {
        const dims = output.dimensions.split("x");
        const values = tab.validScalesForResolution(Number(dims[0]), Number(dims[1]));
        if (!values.includes(output.scale)) values.push(output.scale);
        return values.sort((a,b) => a-b);
    }
    Layout.fillWidth: true
    spacing: tab.rootObj.s(5)

    function sizeOf(m) { return m.width + "x" + m.height; }
    function setMode(size, rate) {
        const available = modes.filter(m => sizeOf(m) === size);
        const mode = available.find(m => m.refresh_rate === rate) || available.find(m => m.is_preferred)
            || available.sort((a,b) => Math.abs(a.refresh_rate-rate) - Math.abs(b.refresh_rate-rate))[0];
        if (mode && (size !== output.dimensions || mode.refresh_rate !== output.rate))
            tab.change(output.name, "mode", size + "@" + (mode.refresh_rate / 1000).toFixed(3));
    }

    component Choice: SettingsRow {
        id: row
        required property var labels
        required property int selectedIndex
        signal picked(int index)
        rootObj: controls.tab.rootObj
        section: controls.output.name
        baseColor: Qt.alpha(ThemeBackend.surface1, 0.35)
        Dropdown {
            id: picker
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: controls.tab.rootObj.s(176)
            implicitHeight: controls.tab.rootObj.s(30)
            options: row.labels
            enabled: options.length > 1 && !controls.tab.applying
            fuzzySearch: false
            currentIndex: row.selectedIndex
            onSelected: index => {
                if (index !== row.selectedIndex) row.picked(index);
                currentIndex = Qt.binding(() => row.selectedIndex);
            }
        }
    }

    Choice {
        visible: controls.tab.activeOutputs.length > 1
        settingId: "display_primary_" + controls.output.name
        title: controls.ru ? "Основной экран" : "Main display"
        description: controls.ru ? "Получает фокус при входе в Niri" : "Focused when Niri starts"
        labels: controls.tab.activeOutputs.map(m => m.name)
        selectedIndex: controls.tab.activeOutputs.findIndex(m => m.primary)
        onPicked: i => controls.tab.change(labels[i], "primary", true)
    }
    Choice {
        settingId: "display_resolution_" + controls.output.name
        title: controls.ru ? "Разрешение" : "Resolution"
        description: controls.modes.some(m => m.is_preferred)
            ? (controls.ru ? "★ Рекомендовано монитором" : "★ Recommended by the display") : ""
        labels: controls.resolutions.map(r => r.replace("x", " × ") + (controls.modes.some(m => controls.sizeOf(m) === r && m.is_preferred) ? "  ★" : ""))
        selectedIndex: controls.resolutions.indexOf(controls.output.dimensions)
        onPicked: i => controls.setMode(controls.resolutions[i], controls.output.rate)
    }
    Choice {
        settingId: "display_refresh_" + controls.output.name
        title: controls.ru ? "Частота обновления" : "Refresh rate"
        searchKeywords: "частота герцы гц hz refresh rate"
        labels: controls.rates.map(v => String(v/1000).replace(".", controls.ru ? "," : ".") + (controls.ru ? " Гц" : " Hz"))
        selectedIndex: controls.rates.indexOf(controls.output.rate)
        onPicked: i => controls.setMode(controls.output.dimensions, controls.rates[i])
    }
    Choice {
        settingId: "display_scale_" + controls.output.name
        title: controls.ru ? "Масштаб" : "Scale"
        labels: controls.scales.map(v => Math.round(v * 1000)/10 + " %")
        selectedIndex: controls.scales.indexOf(controls.output.scale)
        onPicked: i => controls.tab.change(controls.output.name, "scale", controls.scales[i])
    }
    Choice {
        settingId: "display_rotation_" + controls.output.name
        title: controls.ru ? "Поворот" : "Rotation"
        labels: ["0°", "90°", "180°", "270°"].concat(["0°", "90°", "180°", "270°"].map(v => (controls.ru ? "Отразить · " : "Flip · ") + v))
        selectedIndex: controls.rotations.indexOf(controls.output.rotation)
        onPicked: i => controls.tab.change(controls.output.name, "transform", controls.rotations[i])
    }
    Choice {
        visible: !!controls.output.vrrSupported
        settingId: "display_vrr_" + controls.output.name
        title: controls.ru ? "Переменная частота" : "Variable refresh rate"
        labels: controls.ru ? ["Выкл.", "Вкл."] : ["Off", "On"]
        selectedIndex: controls.output.vrr ? 1 : 0
        onPicked: i => controls.tab.change(controls.output.name, "vrr", i === 1)
    }
}
