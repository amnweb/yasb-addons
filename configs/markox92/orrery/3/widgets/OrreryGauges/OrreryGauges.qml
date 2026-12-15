pragma ComponentBehavior: Bound

// Orrery gauges: a stack of rings, one for each reading, with its icon in the middle. A column on a bar at the
// left or right edge, a row at the top or bottom. Hover a ring for its value. CPU, memory and GPU open Task
// Manager; the volume ring mutes on a click and changes with the wheel; the battery ring opens power settings.
import QtQml.Models
import QtQuick
import QtQuick.Controls
import Yasb
import Yasb.Bar
import Yasb.Themes

Item {
    id: root

    component Icons: QtObject {
        property string cpu
        property string memory
        property string gpu
        property string volume
        property string muted
        property string battery
        property string charging
    }

    component Settings: QtObject {
        required property Theme theme

        // The rings, in order: cpu, memory, gpu, battery and volume. gpu and battery show only when the PC has one
        property list<string> rings: ["cpu", "memory", "battery", "volume"]
        // Milliseconds between two readings of the CPU, memory, GPU and battery
        property int updateInterval: 2000
        // Width and height of one ring, and of its stroke
        property int ringSize: 30
        property real ringThickness: 3
        property int spacing: 10
        // The CPU, memory or GPU usage from which a ring turns to warnColor
        property real warnAt: 85
        // The charge, in percent, below which the battery ring turns to warnColor
        property int batteryLowAt: 20
        // Volume points one wheel step moves
        property int volumeStep: 2
        property bool tooltip: true
        // Colours of the rings. The memory and volume rings are the accent turned round the colour wheel, so they
        // follow the theme's accent
        property color cpuColor: theme.colors.accent
        property color memoryColor: Qt.hsla((Math.max(0, theme.colors.accent.hslHue) + 0.62) % 1, 0.62,
            theme.colors.background.hslLightness < 0.5 ? 0.78 : 0.48, 1)
        property color gpuColor: theme.colors.success
        property color volumeColor: Qt.hsla((Math.max(0, theme.colors.accent.hslHue) + 0.45) % 1, 0.58,
            theme.colors.background.hslLightness < 0.5 ? 0.72 : 0.42, 1)
        property color batteryColor: theme.colors.success
        property color warnColor: theme.colors.critical
        property color iconColor: theme.colors.textSecondary
        property color hoverColor: theme.colors.hover
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        property int iconSize: 11
        property real popupGap: theme.popup.gap
        readonly property Icons icons: Icons {
            cpu: "\ueea1"
            memory: "\ueea0"
            gpu: "\ue7f4"
            volume: "\ue767"
            muted: "\ue74f"
            battery: "\ue83f"
            charging: "\uea93"
        }
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: root.theme
    }
    readonly property bool vertical: bar.vertical
    // Made only while the rings list gpu: all GPU monitors share one reader, which keeps running once started
    property GpuMonitor gpu: null
    readonly property var gpuData: gpu ? gpu.data : ({ utilization: 0, temp: 0 })

    function has(kind: string): bool {
        return settings.rings.indexOf(kind) >= 0
    }

    function available(kind: string): bool {
        if (kind === "battery")
            return battery.available
        if (kind === "gpu")
            return root.gpu?.available ?? false
        if (kind === "volume")
            return audio.available
        return kind === "cpu" || kind === "memory"
    }

    function valueOf(kind: string): real {
        switch (kind) {
        case "cpu": return cpu.data.percent.total / 100
        case "memory": return memory.data.virtual.percent / 100
        case "gpu": return root.gpuData.utilization / 100
        case "battery": return battery.data.percent / 100
        case "volume": return audio.muted ? 0 : audio.volume / 100
        }
        return 0
    }

    function colorOf(kind: string): color {
        const s = settings
        switch (kind) {
        case "cpu": return cpu.data.percent.total >= s.warnAt ? s.warnColor : s.cpuColor
        case "memory": return memory.data.virtual.percent >= s.warnAt ? s.warnColor : s.memoryColor
        case "gpu": return root.gpuData.utilization >= s.warnAt ? s.warnColor : s.gpuColor
        case "battery":
            return !battery.data.charging && battery.data.percent < s.batteryLowAt ? s.warnColor : s.batteryColor
        case "volume": return s.volumeColor
        }
        return s.cpuColor
    }

    function iconOf(kind: string): string {
        const i = settings.icons
        switch (kind) {
        case "cpu": return i.cpu
        case "memory": return i.memory
        case "gpu": return i.gpu
        case "battery": return battery.data.charging ? i.charging : i.battery
        case "volume": return audio.muted ? i.muted : i.volume
        }
        return ""
    }

    function gigabytes(bytes: real): string {
        return (bytes / 1073741824).toFixed(1)
    }

    function describe(kind: string): string {
        switch (kind) {
        case "cpu":
            return qsTr("CPU %1%").arg(cpu.data.percent.total.toFixed(0))
        case "memory":
            return qsTr("Memory %1% · %2 of %3 GB").arg(memory.data.virtual.percent.toFixed(0))
                .arg(gigabytes(memory.data.virtual.used)).arg(gigabytes(memory.data.virtual.total))
        case "gpu":
            return root.gpuData.temp > 0 ? qsTr("GPU %1% · %2 °C").arg(root.gpuData.utilization.toFixed(0)).arg(root.gpuData.temp)
                : qsTr("GPU %1%").arg(root.gpuData.utilization.toFixed(0))
        case "battery": {
            const b = battery.data
            const state = b.charging ? qsTr("charging") : b.pluggedIn ? qsTr("plugged in") : b.timeNatural
            return state ? qsTr("Battery %1% · %2").arg(b.percent).arg(state) : qsTr("Battery %1%").arg(b.percent)
        }
        case "volume":
            return audio.muted ? qsTr("Muted · %1").arg(audio.deviceName) : qsTr("Volume %1% · %2").arg(audio.volume).arg(audio.deviceName)
        }
        return ""
    }

    function activate(kind: string) {
        if (kind === "volume")
            audio.toggleMute()
        else if (kind === "battery")
            powerSettings.start()
        else
            taskManager.start()
    }

    function scroll(kind: string, delta: int) {
        if (kind !== "volume" || delta === 0)
            return
        const step = delta > 0 ? settings.volumeStep : -settings.volumeStep
        audio.setVolume(Math.max(0, Math.min(100, audio.volume + step)))
    }

    implicitWidth: grid.implicitWidth
    implicitHeight: grid.implicitHeight

    CpuMonitor {
        id: cpu

        updateInterval: root.settings.updateInterval
    }

    MemoryMonitor {
        id: memory

        updateInterval: root.settings.updateInterval
    }

    BatteryMonitor {
        id: battery

        updateInterval: Math.max(5000, root.settings.updateInterval)
    }

    Instantiator {
        active: root.has("gpu")

        delegate: GpuMonitor {
            updateInterval: Math.max(2000, root.settings.updateInterval)
        }

        onObjectAdded: (index, object) => root.gpu = object as GpuMonitor
        onObjectRemoved: root.gpu = null
    }

    AudioOutput {
        id: audio
    }

    Process {
        id: taskManager

        command: ["taskmgr.exe"]
    }

    Process {
        id: powerSettings

        command: ["explorer.exe", "ms-settings:powersleep"]
    }

    Grid {
        id: grid

        anchors.centerIn: parent
        columns: root.vertical ? 1 : Math.max(1, root.settings.rings.length)
        spacing: root.settings.spacing

        Repeater {
            model: root.settings.rings

            delegate: Item {
                id: gauge

                required property string modelData

                visible: root.available(modelData)
                width: root.settings.ringSize
                height: root.settings.ringSize
                Accessible.role: Accessible.Indicator
                Accessible.name: root.describe(modelData)

                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width + 6
                    height: width
                    radius: width / 2
                    color: area.containsMouse ? root.settings.hoverColor : "transparent"

                    Behavior on color {
                        ColorAnimation { duration: 120 }
                    }
                }

                OrreryRing {
                    anchors.fill: parent
                    value: root.valueOf(gauge.modelData)
                    color: root.colorOf(gauge.modelData)
                    thickness: root.settings.ringThickness
                }

                Text {
                    anchors.centerIn: parent
                    text: root.iconOf(gauge.modelData)
                    textFormat: Text.PlainText
                    color: root.settings.iconColor
                    font.family: root.settings.iconFont.family
                    font.weight: root.settings.iconFont.weight
                    font.variableAxes: root.settings.iconFont.variableAxes
                    font.pixelSize: root.settings.iconSize
                }

                MouseArea {
                    id: area

                    anchors.fill: parent
                    anchors.margins: -3
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.activate(gauge.modelData)
                    onWheel: wheel => root.scroll(gauge.modelData, wheel.angleDelta.y)
                }

                ToolTip {
                    popupType: Popup.Window
                    visible: root.settings.tooltip && area.containsMouse
                    delay: 300
                    text: root.describe(gauge.modelData)
                    // Beside the ring, away from the bar's edge
                    x: root.bar.edge === "left" ? gauge.width + root.settings.popupGap + 6
                        : root.bar.edge === "right" ? -implicitWidth - root.settings.popupGap - 6
                        : (gauge.width - implicitWidth) / 2
                    y: root.vertical ? (gauge.height - implicitHeight) / 2
                        : root.bar.edge === "bottom" ? -implicitHeight - root.settings.popupGap - 6
                        : gauge.height + root.settings.popupGap + 6
                }
            }
        }
    }
}
