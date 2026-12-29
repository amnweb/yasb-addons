pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Themes
import "../../layouts"
import "../bus"

// Performance — left-edge (bottom half) system monitor drawer.
// Uses native YASB 3 services (CpuMonitor, GpuMonitor, MemoryMonitor, NetworkTrafficMonitor)
// loaded ONLY while the drawer is open, so steady-state idle overhead is zero.
IslandDrawer {
    id: drawer

    readonly property Theme theme: bar.theme

    readonly property color popupColor: theme.popup.background
    readonly property color borderColor: theme.colors.border
    readonly property color cardColor: theme.colors.card
    readonly property color cardBorderColor: theme.colors.cardBorder
    readonly property color controlColor: theme.colors.control
    readonly property color controlHoverColor: theme.colors.controlHover
    readonly property color controlBorderColor: theme.colors.controlBorder
    readonly property color textColor: theme.colors.text
    readonly property color secondaryColor: theme.colors.textSecondary
    readonly property color tertiaryColor: theme.colors.textTertiary
    readonly property color dividerColor: theme.colors.divider
    readonly property color accentColor: theme.colors.accent
    readonly property color onAccentColor: theme.colors.textOnAccent
    readonly property color successColor: theme.colors.success
    readonly property color warningColor: theme.colors.warning
    readonly property color criticalColor: theme.colors.critical

    property string activeTab: "overview" // "overview" | "details"

    readonly property int maxSamples: ControlBus.prefs.perfSamples
    readonly property int sampleMs: Math.max(1000, Math.min(60000, ControlBus.performanceIntervalMs))
    readonly property int gpuSampleMs: Math.max(2000, Math.min(60000, ControlBus.performanceIntervalMs))
    readonly property int panelWidth: Math.max(320, Math.min(440, ControlBus.performanceWidth))

    // CPU state
    property real cpuPct: 0
    property var cpuCorePcts: []
    property real cpuFreqGhz: 0
    property real cpuMaxFreqGhz: 0
    property int cpuCoresPhysical: 0
    property int cpuCoresLogical: 0

    // GPU state
    property bool gpuAvailable: false
    property string gpuName: ""
    property real gpuPct: 0
    property real gpuMemUsedGb: 0
    property real gpuMemTotalGb: 0
    property real gpuMemFreeGb: 0
    property real gpuSharedUsedGb: 0
    property real gpuSharedTotalGb: 0
    property int gpuTemp: 0
    property int gpuFan: 0
    property real gpuPowerW: 0

    // Memory state
    property real ramPct: 0
    property real ramUsedGb: 0
    property real ramTotalGb: 0
    property real ramAvailGb: 0
    property real ramCachedGb: 0
    property real swapPct: 0
    property real swapUsedGb: 0
    property real swapTotalGb: 0

    // Network state
    property bool netConnected: false
    property string netName: ""
    property string netAdapter: ""
    property string netIp: ""
    property real netDownBps: 0
    property real netUpBps: 0
    property real netSessionDownBytes: 0
    property real netSessionUpBytes: 0

    // History sparklines
    property var cpuHistory: []
    property var gpuHistory: []
    property var ramHistory: []
    property var netDownHistory: []

    property var netMonitorRef: null
    property int uptimeSeconds: -1

    onShownChanged: if (shown && ControlBus.prefs.perfDefaultTab !== "last") activeTab = ControlBus.prefs.perfDefaultTab

    edge: "left"
    align: "end"
    endMargin: 18
    padding: 8
    fillet: 12
    cornerRadius: ControlBus.popupRadius
    panelColor: popupColor
    panelBorderColor: borderColor
    stayVisibleOnFocusLoss: false

    function formatRate(bps: real): string {
        const kbps = bps / 1024
        if (kbps >= 1024)
            return (kbps / 1024).toFixed(1) + " MB/s"
        return Math.round(kbps) + " KB/s"
    }

    function formatBytes(bytes: real): string {
        if (bytes >= 1073741824)
            return (bytes / 1073741824).toFixed(2) + " GB"
        if (bytes >= 1048576)
            return (bytes / 1048576).toFixed(1) + " MB"
        return Math.round(bytes / 1024) + " KB"
    }

    function pushSample(arr: var, value: real): var {
        const next = (arr || []).slice()
        next.push(Math.max(0, value))
        while (next.length > maxSamples)
            next.shift()
        return next
    }

    function bytesToGb(b: real): real {
        return b > 0 ? b / 1073741824 : 0
    }

    function formatUptime(sec: int): string {
        if (sec < 0)
            return "—"
        const d = Math.floor(sec / 86400)
        const h = Math.floor((sec % 86400) / 3600)
        const m = Math.floor((sec % 3600) / 60)
        if (d > 0)
            return `${d}d ${h}h ${m}m`
        if (h > 0)
            return `${h}h ${m}m`
        return `${Math.max(1, m)}m`
    }

    function loadColor(pct: real, fallback: color): color {
        if (!ControlBus.prefs.perfLoadColors) return fallback
        if (pct >= 85) return criticalColor
        if (pct >= 65) return warningColor
        return fallback
    }

    component IconBtn: SbIconButton {
        theme: drawer.theme
        boxSize: 28
        iconSize: 15
        cornerRadius: 10
        iconColor: drawer.secondaryColor
    }

    component StatRow: RowLayout {
        id: srow
        property string label: ""
        property string value: ""
        property color valueColor: drawer.textColor

        Layout.fillWidth: true
        spacing: 8

        Text {
            text: srow.label
            textFormat: Text.PlainText
            color: drawer.secondaryColor
            font.family: drawer.theme.popup.font.family
            font.pixelSize: ControlBus.fs(11)
        }

        Item { Layout.fillWidth: true }

        Text {
            text: srow.value
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: srow.valueColor
            font.family: drawer.theme.popup.font.family
            font.pixelSize: ControlBus.fs(11)
            font.weight: Font.DemiBold
        }
    }

    component SectionCard: Rectangle {
        id: scard
        property string title: ""
        property string badge: ""
        property color badgeColor: drawer.accentColor
        property string glyph: ""
        default property alias body: scardBody.data

        Layout.fillWidth: true
        implicitHeight: scardLayout.implicitHeight + 24
        radius: 14
        color: drawer.cardColor
        border.width: 1
        border.color: drawer.cardBorderColor

        ColumnLayout {
            id: scardLayout
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 12
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    visible: scard.glyph.length > 0
                    Layout.preferredWidth: 22
                    Layout.preferredHeight: 22
                    radius: 8
                    color: Qt.alpha(scard.badgeColor, drawer.theme.dark ? 0.20 : 0.12)

                    SbGlyph {
                        theme: drawer.theme
                        anchors.centerIn: parent
                        text: scard.glyph
                        color: scard.badgeColor
                        font.pixelSize: 14
                    }
                }

                Text {
                    text: scard.title
                    textFormat: Text.PlainText
                    color: drawer.textColor
                    font.family: drawer.theme.popup.font.family
                    font.pixelSize: ControlBus.fs(12)
                    font.weight: Font.DemiBold
                }

                Item { Layout.fillWidth: true }

                Rectangle {
                    visible: scard.badge.length > 0
                    implicitWidth: badgeText.implicitWidth + 14
                    implicitHeight: 20
                    radius: 10
                    color: Qt.alpha(scard.badgeColor, drawer.theme.dark ? 0.20 : 0.12)
                    border.width: 1
                    border.color: Qt.alpha(scard.badgeColor, 0.35)

                    SbRollingText {
                        id: badgeText
                        anchors.centerIn: parent
                        text: scard.badge
                        color: scard.badgeColor
                        font.family: drawer.theme.popup.font.family
                        font.pixelSize: ControlBus.fs(11)
                        font.weight: Font.Bold
                    }
                }
            }

            ColumnLayout {
                id: scardBody
                Layout.fillWidth: true
                spacing: 6
            }
        }
    }

    component SparklineCard: Rectangle {
        id: card
        property string label: ""
        property string glyph: ""
        property string valueText: ""
        property string subText: ""
        property color lineColor: drawer.accentColor
        property var samples: []
        property real maxValue: 100
        property bool autoScale: false

        Layout.fillWidth: true
        implicitHeight: ControlBus.prefs.perfGraphs ? ControlBus.prefs.perfGraphHeight : 48
        radius: 14
        color: drawer.cardColor
        border.width: 1
        border.color: drawer.cardBorderColor

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 6

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    visible: card.glyph.length > 0
                    Layout.preferredWidth: 22
                    Layout.preferredHeight: 22
                    radius: 8
                    color: Qt.alpha(card.lineColor, drawer.theme.dark ? 0.20 : 0.12)

                    SbGlyph {
                        theme: drawer.theme
                        anchors.centerIn: parent
                        text: card.glyph
                        color: card.lineColor
                        font.pixelSize: 14
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    Text {
                        text: card.label
                        textFormat: Text.PlainText
                        color: drawer.textColor
                        font.family: drawer.theme.popup.font.family
                        font.pixelSize: ControlBus.fs(12)
                        font.weight: Font.DemiBold
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: ControlBus.prefs.perfSubtext && card.subText.length > 0
                        text: card.subText
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: drawer.tertiaryColor
                        font.family: drawer.theme.popup.font.family
                        font.pixelSize: ControlBus.fs(10)
                    }
                }

                Rectangle {
                    visible: card.autoScale || ControlBus.prefs.perfPercent
                    implicitWidth: valText.implicitWidth + 14
                    implicitHeight: 22
                    radius: 11
                    color: Qt.alpha(card.lineColor, drawer.theme.dark ? 0.20 : 0.12)
                    border.width: 1
                    border.color: Qt.alpha(card.lineColor, 0.35)

                    Text {
                        id: valText
                        anchors.centerIn: parent
                        text: card.valueText
                        textFormat: Text.PlainText
                        color: card.lineColor
                        font.family: drawer.theme.popup.font.family
                        font.pixelSize: ControlBus.fs(11)
                        font.weight: Font.Bold
                    }
                }
            }

            Canvas {
                id: graph
                visible: ControlBus.prefs.perfGraphs
                Layout.fillWidth: true
                Layout.fillHeight: true

                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()

                Connections {
                    target: card
                    function onSamplesChanged() { graph.requestPaint() }
                    function onLineColorChanged() { graph.requestPaint() }
                }
                Connections {
                    target: ControlBus
                    function onPrefsChanged() { graph.requestPaint() }
                }

                onPaint: {
                    const ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)

                    // Subtle baseline
                    const dc = drawer.dividerColor
                    ctx.strokeStyle = `rgba(${Math.round(dc.r * 255)},${Math.round(dc.g * 255)},${Math.round(dc.b * 255)},0.5)`
                    ctx.lineWidth = 1
                    ctx.beginPath()
                    ctx.moveTo(0, height - 1)
                    ctx.lineTo(width, height - 1)
                    ctx.stroke()

                    const data = card.samples || []
                    if (data.length < 2)
                        return

                    let ceiling = card.maxValue
                    if (card.autoScale) {
                        ceiling = 10
                        for (let i = 0; i < data.length; i++)
                            if (data[i] > ceiling) ceiling = data[i]
                        ceiling *= 1.15
                    }

                    const c = card.lineColor
                    const rgb = `${Math.round(c.r * 255)},${Math.round(c.g * 255)},${Math.round(c.b * 255)}`

                    const style = ControlBus.prefs.perfGraphStyle
                    if (style === "bars") {
                        const step = width / data.length
                        ctx.fillStyle = `rgba(${rgb}, 0.8)`
                        for (let i = 0; i < data.length; i++) {
                            const h = Math.min(1, data[i] / ceiling) * (height - 6) + 1
                            ctx.fillRect(i * step, height - h, Math.max(1, step - 2), h)
                        }
                        return
                    }

                    ctx.beginPath()
                    ctx.moveTo(0, height - 1)
                    for (let i = 0; i < data.length; i++) {
                        const x = (i / (data.length - 1)) * width
                        const y = height - Math.min(1, data[i] / ceiling) * (height - 6) - 2
                        ctx.lineTo(x, y)
                    }
                    ctx.lineTo(width, height - 1)
                    ctx.closePath()
                    const grad = ctx.createLinearGradient(0, 0, 0, height)
                    grad.addColorStop(0, `rgba(${rgb}, 0.28)`)
                    grad.addColorStop(1, `rgba(${rgb}, 0.02)`)
                    ctx.fillStyle = grad
                    if (style === "area")
                        ctx.fill()

                    ctx.beginPath()
                    for (let i = 0; i < data.length; i++) {
                        const x = (i / (data.length - 1)) * width
                        const y = height - Math.min(1, data[i] / ceiling) * (height - 6) - 2
                        if (i === 0) ctx.moveTo(x, y)
                        else ctx.lineTo(x, y)
                    }
                    ctx.strokeStyle = `rgba(${rgb}, 0.95)`
                    ctx.lineWidth = 1.8
                    ctx.stroke()
                }
            }
        }
    }

    Item {
        id: surface
        implicitWidth: drawer.panelWidth
        readonly property real maxHeight: drawer.bar && drawer.bar.height > 0 ? drawer.bar.height - 80 : 620
        implicitHeight: Math.min(maxHeight, ControlBus.performanceHeight > 0 ? ControlBus.performanceHeight
            : Math.max(200, headerCol.implicitHeight + 24 + (drawer.activeTab === "overview" ? overviewCol.implicitHeight : detailsCol.implicitHeight)))

        Keys.onEscapePressed: event => {
            drawer.close()
            event.accepted = true
        }

        // Native YASB 3 monitors — instantiated ONLY while the drawer is open.
        Loader {
            active: drawer.shown && ControlBus.performanceEnabled

            sourceComponent: Item {
                PowerSession {
                    id: powerSession
                    Component.onCompleted: {
                        refresh()
                        if (uptime >= 0)
                            drawer.uptimeSeconds = uptime
                    }
                }

                Timer {
                    interval: 1500
                    repeat: false
                    running: drawer.shown && drawer.uptimeSeconds < 0
                    onTriggered: {
                        if (powerSession.uptime >= 0)
                            drawer.uptimeSeconds = powerSession.uptime
                    }
                }

                Timer {
                    interval: 60000
                    repeat: true
                    running: drawer.shown && drawer.uptimeSeconds >= 0
                    onTriggered: drawer.uptimeSeconds += 60
                }

                CpuMonitor {
                    updateInterval: drawer.sampleMs
                    onDataChanged: {
                        const d = data
                        if (!d)
                            return
                        const pct = d.percent ? (Number(d.percent.total) || 0) : 0
                        drawer.cpuPct = pct
                        drawer.cpuCorePcts = (d.percent && d.percent.core) ? d.percent.core : []
                        drawer.cpuFreqGhz = d.freq ? ((Number(d.freq.current) || 0) / 1000) : 0
                        drawer.cpuMaxFreqGhz = d.freq ? ((Number(d.freq.max) || 0) / 1000) : 0
                        drawer.cpuCoresPhysical = d.cores ? (Number(d.cores.physical) || 0) : 0
                        drawer.cpuCoresLogical = d.cores ? (Number(d.cores.total) || 0) : 0
                        drawer.cpuHistory = drawer.pushSample(drawer.cpuHistory, pct)
                    }
                }

                GpuMonitor {
                    gpuIndex: 0
                    updateInterval: drawer.gpuSampleMs
                    onAvailableChanged: drawer.gpuAvailable = available
                    onDataChanged: {
                        const d = data
                        if (!d)
                            return
                        drawer.gpuAvailable = available
                        drawer.gpuName = String(d.name || "")
                        const pct = Number(d.utilization) || 0
                        drawer.gpuPct = pct
                        drawer.gpuMemUsedGb = drawer.bytesToGb(Number(d.mem_used) || 0)
                        drawer.gpuMemTotalGb = drawer.bytesToGb(Number(d.mem_total) || 0)
                        drawer.gpuMemFreeGb = drawer.bytesToGb(Number(d.mem_free) || 0)
                        drawer.gpuSharedUsedGb = drawer.bytesToGb(Number(d.mem_shared_used) || 0)
                        drawer.gpuSharedTotalGb = drawer.bytesToGb(Number(d.mem_shared_total) || 0)
                        drawer.gpuTemp = Number(d.temp) || 0
                        drawer.gpuFan = Number(d.fan_speed) || 0
                        drawer.gpuPowerW = Number(d.power_draw) || 0
                        if (available)
                            drawer.gpuHistory = drawer.pushSample(drawer.gpuHistory, pct)
                    }
                }

                MemoryMonitor {
                    updateInterval: drawer.sampleMs
                    onDataChanged: {
                        const d = data
                        if (!d || !d.virtual)
                            return
                        const pct = Number(d.virtual.percent) || 0
                        drawer.ramPct = pct
                        drawer.ramUsedGb = drawer.bytesToGb(Number(d.virtual.used) || 0)
                        drawer.ramTotalGb = drawer.bytesToGb(Number(d.virtual.total) || 0)
                        drawer.ramAvailGb = drawer.bytesToGb(Number(d.virtual.available) || 0)
                        drawer.ramCachedGb = drawer.bytesToGb(Number(d.cached_bytes) || 0)
                        if (d.swap) {
                            drawer.swapPct = Number(d.swap.percent) || 0
                            drawer.swapUsedGb = drawer.bytesToGb(Number(d.swap.used) || 0)
                            drawer.swapTotalGb = drawer.bytesToGb(Number(d.swap.total) || 0)
                        }
                        drawer.ramHistory = drawer.pushSample(drawer.ramHistory, pct)
                    }
                }

                NetworkTrafficMonitor {
                    id: netMon
                    interfaceName: "auto"
                    updateInterval: drawer.sampleMs
                    Component.onCompleted: drawer.netMonitorRef = netMon
                    Component.onDestruction: if (drawer.netMonitorRef === netMon) drawer.netMonitorRef = null
                    onDataChanged: {
                        const d = data
                        if (!d)
                            return
                        drawer.netConnected = !!d.connected
                        drawer.netName = String(d.profileName || d.adapterName || "")
                        drawer.netAdapter = String(d.adapterName || "")
                        drawer.netIp = String(d.ipAddress || "")
                        const down = Number(d.downloadRate) || 0
                        const up = Number(d.uploadRate) || 0
                        drawer.netDownBps = down
                        drawer.netUpBps = up
                        drawer.netSessionDownBytes = Number(d.sessionDownloaded) || 0
                        drawer.netSessionUpBytes = Number(d.sessionUploaded) || 0
                        drawer.netDownHistory = drawer.pushSample(drawer.netDownHistory, down / 1024)
                    }
                }
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 2
            spacing: 10

            // Segmented pill tab bar 
            RowLayout {
                id: headerCol
                Layout.fillWidth: true
                spacing: 6

                Rectangle {
                    id: tabBar
                    Layout.fillWidth: true
                    Layout.preferredHeight: 36
                    radius: 14
                    color: drawer.cardColor
                    border.width: 1
                    border.color: drawer.cardBorderColor

                    Rectangle {
                        id: tabIndicator
                        y: 3
                        height: parent.height - 6
                        width: (parent.width - 6) / 2
                        x: drawer.activeTab === "overview" ? 3 : 3 + width
                        radius: 12
                        color: drawer.accentColor

                        Behavior on x {
                            NumberAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.OutCubic }
                        }
                    }

                    Row {
                        anchors.fill: parent
                        anchors.margins: 3

                        Item {
                            width: parent.width / 2
                            height: parent.height

                            Row {
                                anchors.centerIn: parent
                                spacing: 6
                                SbGlyph {
                                    theme: drawer.theme
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "show_chart"
                                    font.pixelSize: 14
                                    color: drawer.activeTab === "overview" ? drawer.onAccentColor : drawer.secondaryColor
                                    Behavior on color { ColorAnimation { duration: ControlBus.ms(150) } }
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: qsTr("Overview")
                                    textFormat: Text.PlainText
                                    font.family: drawer.theme.popup.font.family
                                    font.pixelSize: ControlBus.fs(12)
                                    font.weight: Font.DemiBold
                                    color: drawer.activeTab === "overview" ? drawer.onAccentColor : drawer.secondaryColor
                                    Behavior on color { ColorAnimation { duration: ControlBus.ms(150) } }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: drawer.activeTab = "overview"
                            }
                        }

                        Item {
                            width: parent.width / 2
                            height: parent.height

                            Row {
                                anchors.centerIn: parent
                                spacing: 6
                                SbGlyph {
                                    theme: drawer.theme
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "memory"
                                    font.pixelSize: 14
                                    color: drawer.activeTab === "details" ? drawer.onAccentColor : drawer.secondaryColor
                                    Behavior on color { ColorAnimation { duration: ControlBus.ms(150) } }
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: qsTr("Details")
                                    textFormat: Text.PlainText
                                    font.family: drawer.theme.popup.font.family
                                    font.pixelSize: ControlBus.fs(12)
                                    font.weight: Font.DemiBold
                                    color: drawer.activeTab === "details" ? drawer.onAccentColor : drawer.secondaryColor
                                    Behavior on color { ColorAnimation { duration: ControlBus.ms(150) } }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: drawer.activeTab = "details"
                            }
                        }
                    }
                }
            }

            // Tab content host
            Flickable {
                id: contentScroll
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                contentWidth: width
                contentHeight: (drawer.activeTab === "overview" ? overviewCol.implicitHeight : detailsCol.implicitHeight) + 6
                boundsBehavior: Flickable.StopAtBounds

                ScrollBar.vertical: ScrollBar {
                    policy: ScrollBar.AsNeeded
                }

                // OVERVIEW TAB
                ColumnLayout {
                    id: overviewCol
                    width: contentScroll.width
                    visible: drawer.activeTab === "overview"
                    spacing: 9

                    SparklineCard {
                        visible: ControlBus.prefs.perfShowCpu
                        label: qsTr("CPU")
                        glyph: "memory"
                        subText: drawer.cpuFreqGhz > 0
                            ? `${drawer.cpuFreqGhz.toFixed(2)} GHz · ${drawer.cpuCoresPhysical}/${drawer.cpuCoresLogical} cores`
                            : qsTr("Processor utilization")
                        valueText: `${Math.round(drawer.cpuPct)}%`
                        lineColor: drawer.loadColor(drawer.cpuPct, drawer.accentColor)
                        samples: drawer.cpuHistory
                        maxValue: 100
                    }

                    SparklineCard {
                        visible: drawer.gpuAvailable && ControlBus.prefs.perfShowGpu
                        label: qsTr("GPU")
                        glyph: "developer_board"
                        subText: {
                            const parts = []
                            if (drawer.gpuMemTotalGb > 0)
                                parts.push(`${drawer.gpuMemUsedGb.toFixed(1)}/${drawer.gpuMemTotalGb.toFixed(1)} GB`)
                            if (drawer.gpuTemp > 0)
                                parts.push(`${drawer.gpuTemp}°C`)
                            if (drawer.gpuPowerW > 0)
                                parts.push(`${Math.round(drawer.gpuPowerW)} W`)
                            return parts.join(" · ")
                        }
                        valueText: `${Math.round(drawer.gpuPct)}%`
                        lineColor: drawer.loadColor(drawer.gpuPct, drawer.accentColor)
                        samples: drawer.gpuHistory
                        maxValue: 100
                    }

                    SparklineCard {
                        visible: ControlBus.prefs.perfShowRam
                        label: qsTr("Memory")
                        glyph: "storage"
                        subText: drawer.ramTotalGb > 0
                            ? `${drawer.ramUsedGb.toFixed(1)} / ${drawer.ramTotalGb.toFixed(1)} GB`
                            : qsTr("Installed RAM")
                        valueText: `${Math.round(drawer.ramPct)}%`
                        lineColor: drawer.loadColor(drawer.ramPct, drawer.successColor)
                        samples: drawer.ramHistory
                        maxValue: 100
                    }

                    SparklineCard {
                        visible: ControlBus.prefs.perfShowNet
                        label: qsTr("Network")
                        glyph: "swap_vert"
                        subText: drawer.netConnected
                            ? qsTr("↑ %1 · %2").arg(drawer.formatRate(drawer.netUpBps)).arg(drawer.netName || qsTr("Connected"))
                            : qsTr("Disconnected")
                        valueText: qsTr("↓ %1").arg(drawer.formatRate(drawer.netDownBps))
                        lineColor: drawer.warningColor
                        samples: drawer.netDownHistory
                        autoScale: true
                    }

                    // Compact session summary strip
                    Rectangle {
                        visible: ControlBus.prefs.perfShowSession
                        Layout.fillWidth: true
                        implicitHeight: 34
                        radius: 12
                        color: drawer.cardColor
                        border.width: 1
                        border.color: drawer.cardBorderColor

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 8

                            SbGlyph {
                                theme: drawer.theme
                                text: "schedule"
                                color: drawer.secondaryColor
                                font.pixelSize: 14
                            }

                            Text {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: qsTr("Up %1").arg(drawer.formatUptime(drawer.uptimeSeconds))
                                textFormat: Text.PlainText
                                color: drawer.secondaryColor
                                font.family: drawer.theme.popup.font.family
                                font.pixelSize: ControlBus.fs(11)
                            }

                            Text {
                                text: qsTr("↓ %1 · ↑ %2").arg(drawer.formatBytes(drawer.netSessionDownBytes)).arg(drawer.formatBytes(drawer.netSessionUpBytes))
                                textFormat: Text.PlainText
                                color: drawer.textColor
                                font.family: drawer.theme.popup.font.family
                                font.pixelSize: ControlBus.fs(11)
                                font.weight: Font.DemiBold
                            }
                        }
                    }
                }

                // DETAILS TAB
                ColumnLayout {
                    id: detailsCol
                    width: contentScroll.width
                    visible: drawer.activeTab === "details"
                    spacing: 9

                    SectionCard {
                        visible: ControlBus.prefs.perfShowCpu
                        title: qsTr("Processor")
                        glyph: "memory"
                        badge: `${Math.round(drawer.cpuPct)}%`
                        badgeColor: drawer.loadColor(drawer.cpuPct, drawer.accentColor)

                        StatRow {
                            label: qsTr("Speed")
                            value: drawer.cpuMaxFreqGhz > 0
                                ? `${drawer.cpuFreqGhz.toFixed(2)} / ${drawer.cpuMaxFreqGhz.toFixed(2)} GHz`
                                : `${drawer.cpuFreqGhz.toFixed(2)} GHz`
                        }
                        StatRow {
                            label: qsTr("Cores")
                            value: qsTr("%1 physical · %2 logical").arg(drawer.cpuCoresPhysical).arg(drawer.cpuCoresLogical)
                        }
                        StatRow {
                            label: qsTr("Uptime")
                            value: drawer.formatUptime(drawer.uptimeSeconds)
                        }

                        // Per-core mini bar grid
                        GridLayout {
                            Layout.fillWidth: true
                            Layout.topMargin: 4
                            visible: ControlBus.prefs.perfCores && (drawer.cpuCorePcts || []).length > 0
                            columns: Math.min(8, Math.max(4, Math.ceil((drawer.cpuCorePcts || []).length / 2)))
                            columnSpacing: 4
                            rowSpacing: 4

                            Repeater {
                                model: (drawer.cpuCorePcts || []).length
                                delegate: Rectangle {
                                    required property int index
                                    readonly property real pct: Number(drawer.cpuCorePcts[index]) || 0
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 22
                                    radius: 4
                                    color: Qt.alpha(drawer.textColor, 0.06)

                                    Rectangle {
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.bottom: parent.bottom
                                        height: Math.max(2, Math.round(parent.height * Math.min(1, parent.pct / 100)))
                                        radius: 4
                                        color: drawer.loadColor(parent.pct, drawer.accentColor)
                                        opacity: 0.85

                                        Behavior on height {
                                            NumberAnimation { duration: ControlBus.ms(240); easing.type: Easing.OutCubic }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    SectionCard {
                        visible: drawer.gpuAvailable && ControlBus.prefs.perfShowGpu
                        title: drawer.gpuName.length > 0 ? drawer.gpuName : qsTr("Graphics")
                        glyph: "developer_board"
                        badge: `${Math.round(drawer.gpuPct)}%`
                        badgeColor: drawer.loadColor(drawer.gpuPct, drawer.accentColor)

                        StatRow {
                            label: qsTr("Dedicated VRAM")
                            value: `${drawer.gpuMemUsedGb.toFixed(2)} / ${drawer.gpuMemTotalGb.toFixed(2)} GB`
                        }
                        StatRow {
                            visible: drawer.gpuSharedTotalGb > 0
                            label: qsTr("Shared memory")
                            value: `${drawer.gpuSharedUsedGb.toFixed(2)} / ${drawer.gpuSharedTotalGb.toFixed(2)} GB`
                        }
                        StatRow {
                            visible: drawer.gpuTemp > 0
                            label: qsTr("Temperature")
                            value: `${drawer.gpuTemp}°C`
                            valueColor: drawer.gpuTemp >= 85 ? drawer.criticalColor : drawer.textColor
                        }
                        StatRow {
                            visible: drawer.gpuFan > 0
                            label: qsTr("Fan speed")
                            value: `${drawer.gpuFan}%`
                        }
                        StatRow {
                            visible: drawer.gpuPowerW > 0
                            label: qsTr("Power draw")
                            value: `${drawer.gpuPowerW.toFixed(1)} W`
                        }
                    }

                    SectionCard {
                        visible: ControlBus.prefs.perfShowRam
                        title: qsTr("Memory")
                        glyph: "storage"
                        badge: `${Math.round(drawer.ramPct)}%`
                        badgeColor: drawer.loadColor(drawer.ramPct, drawer.successColor)

                        StatRow {
                            label: qsTr("In use")
                            value: `${drawer.ramUsedGb.toFixed(2)} / ${drawer.ramTotalGb.toFixed(2)} GB`
                        }
                        StatRow {
                            label: qsTr("Available")
                            value: `${drawer.ramAvailGb.toFixed(2)} GB`
                        }
                        StatRow {
                            label: qsTr("Cached")
                            value: `${drawer.ramCachedGb.toFixed(2)} GB`
                        }
                        StatRow {
                            visible: drawer.swapTotalGb > 0
                            label: qsTr("Page file")
                            value: `${drawer.swapUsedGb.toFixed(2)} / ${drawer.swapTotalGb.toFixed(2)} GB (${Math.round(drawer.swapPct)}%)`
                        }
                    }

                    SectionCard {
                        visible: ControlBus.prefs.perfShowNet
                        title: qsTr("Network")
                        glyph: "swap_vert"
                        badge: drawer.netConnected ? qsTr("Online") : qsTr("Offline")
                        badgeColor: drawer.netConnected ? drawer.successColor : drawer.tertiaryColor

                        StatRow {
                            visible: drawer.netName.length > 0
                            label: qsTr("Network")
                            value: drawer.netName
                        }
                        StatRow {
                            visible: drawer.netAdapter.length > 0 && drawer.netAdapter !== drawer.netName
                            label: qsTr("Adapter")
                            value: drawer.netAdapter
                        }
                        StatRow {
                            visible: drawer.netIp.length > 0
                            label: qsTr("IPv4")
                            value: drawer.netIp
                        }
                        StatRow {
                            label: qsTr("Download")
                            value: drawer.formatRate(drawer.netDownBps)
                        }
                        StatRow {
                            label: qsTr("Upload")
                            value: drawer.formatRate(drawer.netUpBps)
                        }
                        StatRow {
                            label: qsTr("Session")
                            value: qsTr("↓ %1 · ↑ %2").arg(drawer.formatBytes(drawer.netSessionDownBytes)).arg(drawer.formatBytes(drawer.netSessionUpBytes))
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.topMargin: 2
                            implicitHeight: 28
                            radius: 10
                            color: resetArea.containsMouse ? drawer.controlHoverColor : drawer.controlColor
                            border.width: 1
                            border.color: drawer.controlBorderColor
                            opacity: drawer.netConnected ? 1 : 0.5

                            Text {
                                anchors.centerIn: parent
                                text: qsTr("Reset session counters")
                                textFormat: Text.PlainText
                                color: drawer.textColor
                                font.family: drawer.theme.popup.font.family
                                font.pixelSize: ControlBus.fs(11)
                                font.weight: Font.Medium
                            }

                            MouseArea {
                                id: resetArea
                                anchors.fill: parent
                                hoverEnabled: true
                                enabled: drawer.netConnected
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (drawer.netMonitorRef)
                                        drawer.netMonitorRef.reset()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
