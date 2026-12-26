pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Shapes

// Performance: CPU, GPU and memory as rings, a card for each disk under them, and the network below
ColumnLayout {
    id: page

    // FrameDashboard, which holds the settings and services this page reads
    required property var dashboard
    readonly property var monitors: dashboard.services.monitors

    component Card: Rectangle {
        color: page.dashboard.cardColor
        radius: page.dashboard.cardRadius
    }

    component Label: Text {
        color: page.dashboard.textColor
        font.family: page.dashboard.font.family
        font.pixelSize: page.dashboard.font.pixelSize
        textFormat: Text.PlainText
        elide: Text.ElideRight
    }

    // A card with an open ring that fills clockwise from its lower left, the value in the middle and details under it
    // A part of the PC: its kind and name, and how busy it is as a ring beside its readings
    component Device: Card {
        id: device

        required property string glyph
        required property string title
        property string subtitle
        // 0 to 100
        required property real value
        property color ringColor: page.dashboard.accentColor
        // A short note in the ring's open bottom, and a line under the ring
        property string ringNote
        property string caption
        // A click on the ring, with its tip, when set
        property string ringTip
        signal ringClicked
        // Columns of readings beside the ring
        property int statColumns: 2
        // Each a label, a value and, under it, a smaller note, and a colour for the value; empty values are left out
        property var stats: []
        readonly property var shownStats: stats.filter(stat => stat.value !== "")

        implicitWidth: 320
        implicitHeight: deviceColumn.implicitHeight + 32

        ColumnLayout {
            id: deviceColumn

            anchors.fill: parent
            anchors.margins: 16
            spacing: 14

            RowLayout {
                spacing: 10

                Rectangle {
                    implicitWidth: 34
                    implicitHeight: 34
                    radius: 10
                    color: Qt.alpha(page.dashboard.accentColor, 0.16)

                    Text {
                        anchors.centerIn: parent
                        text: device.glyph
                        color: page.dashboard.accentColor
                        font.family: page.dashboard.iconFont.family
                        font.pixelSize: 20
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    Label {
                        Layout.fillWidth: true
                        text: device.title
                        font.pixelSize: 14
                        font.weight: 700
                    }
                    Label {
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: device.subtitle
                        color: page.dashboard.tertiaryColor
                        font.pixelSize: 11
                    }
                }
            }

            RowLayout {
                spacing: 14

                ColumnLayout {
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 4

                    Item {
                        implicitWidth: 84
                        implicitHeight: 84
                        ToolTip.visible: ringHover.hovered && device.ringTip !== ""
                        ToolTip.text: device.ringTip
                        ToolTip.delay: 500

                        HoverHandler {
                            id: ringHover

                            enabled: device.ringTip !== ""
                            cursorShape: Qt.PointingHandCursor
                        }
                        TapHandler {
                            enabled: device.ringTip !== ""
                            onTapped: device.ringClicked()
                        }

                        Shape {
                            anchors.fill: parent
                            preferredRendererType: Shape.CurveRenderer

                            ShapePath {
                                fillColor: "transparent"
                                strokeColor: page.dashboard.trackColor
                                strokeWidth: 8
                                capStyle: ShapePath.RoundCap

                                PathAngleArc {
                                    centerX: 42
                                    centerY: 42
                                    radiusX: 37
                                    radiusY: 37
                                    startAngle: 135
                                    sweepAngle: 270
                                }
                            }
                            ShapePath {
                                fillColor: "transparent"
                                strokeColor: device.ringColor
                                strokeWidth: 8
                                capStyle: ShapePath.RoundCap

                                PathAngleArc {
                                    centerX: 42
                                    centerY: 42
                                    radiusX: 37
                                    radiusY: 37
                                    startAngle: 135
                                    sweepAngle: 270 * Math.max(0.001, Math.min(100, device.value) / 100)

                                    Behavior on sweepAngle {
                                        NumberAnimation { duration: 400; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.2, 0, 0, 1, 1, 1] }
                                    }
                                }
                            }
                        }
                        Label {
                            anchors.centerIn: parent
                            text: `${Math.round(device.value)}%`
                            color: ringHover.hovered ? device.ringColor : page.dashboard.textColor
                            font.pixelSize: 20
                            font.weight: 700
                        }
                        Label {
                            visible: text !== ""
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            text: device.ringNote
                            color: ringHover.hovered ? device.ringColor : page.dashboard.tertiaryColor
                            font.pixelSize: 11
                            font.weight: 600
                        }
                    }
                    Label {
                        Layout.alignment: Qt.AlignHCenter
                        visible: text !== ""
                        text: device.caption
                        color: page.dashboard.secondaryColor
                        font.pixelSize: 11
                    }
                }

                ColumnLayout {
                    id: side

                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 10

                    GridLayout {
                        Layout.fillWidth: true
                        columns: device.statColumns
                        columnSpacing: 14
                        rowSpacing: 10

                        Repeater {
                            model: device.shownStats

                            delegate: ColumnLayout {
                                id: stat

                                required property var modelData

                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                spacing: 0

                                Label {
                                    Layout.fillWidth: true
                                    text: stat.modelData.label
                                    color: page.dashboard.tertiaryColor
                                    font.pixelSize: 10
                                }
                                Label {
                                    Layout.fillWidth: true
                                    text: stat.modelData.value
                                    color: stat.modelData.color ?? page.dashboard.textColor
                                    font.pixelSize: 13
                                    font.weight: 600
                                }
                                Label {
                                    Layout.fillWidth: true
                                    visible: (stat.modelData.note ?? "") !== ""
                                    text: stat.modelData.note ?? ""
                                    color: page.dashboard.tertiaryColor
                                    font.pixelSize: 10
                                }
                            }
                        }
                    }
                }
            }

            Item {
                Layout.fillHeight: true
            }
        }
    }

    spacing: dashboard.spacing

RowLayout {
    spacing: dashboard.spacing

    Device {
        readonly property var reading: monitors.item?.cpu.data
        readonly property var sensor: dashboard.sensors.cpu

        Layout.fillWidth: true
        Layout.fillHeight: true
        glyph: "memory"
        title: "CPU"
        subtitle: (sensor?.name || dashboard.cpuName).trim()
        value: reading?.percent.total ?? 0
        stats: [
            { label: qsTr("Clock"), value: `${((reading?.freq.current || 0) / 1000).toFixed(2)} GHz` },
            { label: qsTr("Voltage"), value: sensor?.voltage ? `${sensor.voltage.toFixed(3)} V` : "" },
            { label: qsTr("Temperature"), value: sensor?.temp ? `${Math.round(sensor.temp)} °C` : "",
                note: dashboard.range("cpu") },
            { label: qsTr("Power"), value: sensor?.power ? `${Math.round(sensor.power)} W` : "" },
            { label: qsTr("Cores / threads"), value: `${reading?.cores.physical ?? 0} / ${reading?.cores.total ?? 0}` }
        ]
    }

    Device {
        readonly property var reading: monitors.item?.gpu.data

        Layout.fillWidth: true
        Layout.fillHeight: true
        glyph: "developer_board"
        title: "GPU"
        subtitle: reading?.name || ""
        value: reading?.utilization ?? 0
        // From YASB: the temperature and fan on NVIDIA and AMD cards, the power on NVIDIA's
        stats: [
            { label: qsTr("Temperature"), value: reading?.temp ? `${Math.round(reading.temp)} °C` : "",
                note: dashboard.range("gpu") },
            { label: qsTr("Power"), value: reading?.power_draw ? `${Math.round(reading.power_draw)} W` : "" },
            { label: qsTr("Fan"), value: reading?.fan_speed ? `${Math.round(reading.fan_speed)}%` : "" },
            { label: qsTr("Memory"), value: `${dashboard.gigabytes(reading?.mem_used ?? 0)} / ${dashboard.gigabytes(reading?.mem_total ?? 0)} GB` }
        ]
    }

    Device {
        readonly property var reading: monitors.item?.memory.data

        Layout.fillWidth: true
        Layout.fillHeight: true
        glyph: "memory_alt"
        title: "RAM"
        subtitle: qsTr("%1 GB").arg(dashboard.gigabytes(reading?.virtual?.total ?? 0))
        value: reading?.virtual?.percent ?? 0
        stats: [
            { label: qsTr("In use"), value: `${dashboard.gigabytes(reading?.virtual?.used ?? 0)} GB` },
            { label: qsTr("Free"), value: `${dashboard.gigabytes(reading?.virtual?.available ?? 0)} GB` },
            { label: qsTr("Cached"), value: reading?.cached_bytes ? `${dashboard.gigabytes(reading.cached_bytes)} GB` : "" },
            { label: qsTr("Swap"), value: `${dashboard.gigabytes(reading?.swap?.used ?? 0)} / ${dashboard.gigabytes(reading?.swap?.total ?? 0)} GB` }
        ]
    }
}

    // One card per disk under the hardware, like theirs: how full as the ring, which opens it, and its readings; up to three
    // a row, more wrap to rows below
    GridLayout {
        Layout.fillWidth: true
        visible: page.disks.length > 0
        columns: Math.max(1, Math.min(3, page.disks.length))
        columnSpacing: dashboard.spacing
        rowSpacing: dashboard.spacing

        Repeater {
            model: page.disks

            delegate: Device {
                required property var modelData
                readonly property var disk: modelData
                readonly property int worst: Math.max(0, ...disk.reasons.map(reason => reason.level))
                readonly property real freeBytes: disk.volumes.reduce((sum, volume) => sum + volume.free, 0)
                readonly property real volumeBytes: disk.volumes.reduce((sum, volume) => sum + volume.size, 0)
                readonly property int spaceLevel: Math.max(0, ...disk.volumes.map(volume => volume.level))
                // shortcut: the Windows disk is the one with C:, upgrade if Windows lives on another letter
                readonly property bool system: disk.volumes.some(volume => volume.letter === "C")

                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                glyph: disk.glyph
                title: disk.model
                subtitle: dashboard.join([disk.kind, page.size(disk.size), system ? qsTr("Windows") : ""])
                value: disk.used
                ringColor: spaceLevel > 0 ? page.levelColor(spaceLevel) : dashboard.accentColor
                // Wider cards, when there are fewer disks than hardware cards, spread their readings over more columns
                statColumns: Math.max(2, Math.min(shownStats.length, Math.floor((width - 150) / 110)))
                // The ring is how full, its letters open the disk
                ringNote: disk.volumes.map(volume => `${volume.letter}:`).join(" ")
                caption: `${page.size(volumeBytes - freeBytes)} / ${page.size(volumeBytes)}`
                // shortcut: opens the first volume of a disk with several, upgrade to a menu if that matters
                ringTip: disk.volumes.length > 0 ? qsTr("Open %1:").arg(disk.volumes[0].letter) : ""
                onRingClicked: Qt.openUrlExternally(`file:///${disk.volumes[0].letter}:/`)
                stats: [
                    { label: qsTr("Read"), value: disk.readRate != null ? dashboard.speed(disk.readRate) : "" },
                    { label: qsTr("Write"), value: disk.writeRate != null ? dashboard.speed(disk.writeRate) : "" },
                    // The life left, and what is wrong under it
                    { label: qsTr("Health"), value: disk.life != null ? qsTr("%1%").arg(Math.round(disk.life)) : "",
                        note: disk.reasons.map(reason => reason.text).join(" · "),
                        color: worst > 0 ? page.levelColor(worst) : undefined },
                    { label: qsTr("Temperature"), value: disk.temp != null ? `${Math.round(disk.temp)} °C` : "",
                        color: disk.temp != null && disk.temp >= disk.limits[0] ? page.levelColor(disk.temp >= disk.limits[1] ? 2 : 1) : undefined },
                    { label: qsTr("Written"), value: disk.written != null ? page.size(disk.written) : "" },
                    { label: qsTr("Powered on"), value: disk.hours != null ? page.duration(disk.hours) : "" }
                ]
            }
        }
    }

    Card {
        id: networkCard

        readonly property var reading: monitors.item?.network.data

        Layout.fillWidth: true
        implicitHeight: networkRow.implicitHeight + 28

        RowLayout {
            id: networkRow

            anchors.fill: parent
            anchors.margins: 14
            spacing: 16

            Repeater {
                model: [
                    { glyph: "download", name: qsTr("Download"), history: dashboard.downloadHistory,
                        rate: networkCard.reading?.downloadRate ?? 0, total: networkCard.reading?.sessionDownloaded ?? 0 },
                    { glyph: "upload", name: qsTr("Upload"), history: dashboard.uploadHistory,
                        rate: networkCard.reading?.uploadRate ?? 0, total: networkCard.reading?.sessionUploaded ?? 0 }
                ]

                delegate: RowLayout {
                    id: flow

                    required property var modelData

                    Layout.fillWidth: true
                    spacing: 10

                    Text {
                        Layout.alignment: Qt.AlignVCenter
                        text: flow.modelData.glyph
                        color: dashboard.accentColor
                        font.family: dashboard.iconFont.family
                        font.pixelSize: 20
                    }

                    ColumnLayout {
                        spacing: 0

                        Label {
                            text: dashboard.speed(flow.modelData.rate)
                            font.pixelSize: 14
                            font.weight: 600
                        }

                        Label {
                            text: qsTr("%1 · %2 this session").arg(flow.modelData.name)
                                .arg(dashboard.speed(flow.modelData.total).replace("/s", ""))
                            color: dashboard.tertiaryColor
                            font.pixelSize: 11
                        }
                    }

                    HistoryGraph {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 40
                        visible: flow.modelData.history.length > 1
                        values: flow.modelData.history
                        maximum: Math.max(1024, ...flow.modelData.history)
                        lineColor: dashboard.accentColor
                        gridColor: dashboard.theme.colors.divider
                        grid: false
                    }
                }
            }
        }
    }

    // Each disk (the lettered drives YASB's Disk service gives, grouped by their disk's model) with its kind, its readings
    // (temperature, life left, hours on, data written, speed) and its volumes, each with level 0 fine, 1 warning or 2
    // critical and why; -1 is unknown. The levels are those of the avodahrwx.drives addon
    readonly property var disks: {
        const known = value => value != null && value >= 0 ? value : null
        const groups = {}
        for (const drive of dashboard.drives)
            (groups[drive.model || drive.letter] = groups[drive.model || drive.letter] ?? []).push(drive)
        return Object.keys(groups).map(key => {
            const drives = groups[key].sort((a, b) => a.letter.localeCompare(b.letter))
            const first = field => known(drives.map(drive => drive[field]).find(value => known(value) !== null))
            const type = drives[0].type
            const temp = first("temperature")
            const life = first("health")
            const limit = first("temperature_limit")
            const limits = limit !== null ? [limit - 10, limit] : type === "NVMe" ? [70, 80] : type === "HDD" ? [50, 55] : [60, 70]
            const reasons = []
            if (temp !== null && temp >= limits[0])
                reasons.push({ level: temp >= limits[1] ? 2 : 1, text: qsTr("%1 °C, hot").arg(Math.round(temp)) })
            if (life !== null && life < 20)
                reasons.push({ level: life < 10 ? 2 : 1, text: qsTr("%1% of its life left").arg(Math.round(life)) })
            const volumes = drives.map(drive => ({ letter: drive.letter, size: drive.total, free: drive.free,
                used: drive.percent, level: drive.percent >= 95 ? 2 : drive.percent >= 90 ? 1 : 0 }))
            const total = volumes.reduce((sum, volume) => sum + volume.size, 0)
            return {
                model: drives[0].model || drives[0].name || `${drives[0].letter}:`, size: total, volumes: volumes, reasons: reasons,
                temp: temp, life: life, written: first("written"), hours: first("power_on"), limits: limits,
                readRate: drives.reduce((sum, drive) => sum + (drive.read ?? 0), 0),
                writeRate: drives.reduce((sum, drive) => sum + (drive.write ?? 0), 0),
                used: total > 0 ? volumes.reduce((sum, volume) => sum + volume.size - volume.free, 0) / total * 100 : 0,
                glyph: type === "HDD" ? "hard_drive" : type === "USB" || type === "SD" ? "usb" : "hard_drive_2",
                kind: type === "NVMe" ? qsTr("NVMe SSD") : type === "HDD" ? qsTr("Hard drive") : type === "USB" ? qsTr("USB drive")
                    : type === "SD" ? qsTr("SD card") : type,
                level: Math.max(0, ...reasons.map(reason => reason.level), ...volumes.map(volume => volume.level)),
            }
        // By their first letter, so C: usually comes first
        }).sort((a, b) => a.volumes[0].letter.localeCompare(b.volumes[0].letter))
    }

    function size(bytes: real): string {
        return bytes >= 1e12 ? qsTr("%1 TB").arg((bytes / 1e12).toFixed(1)) : qsTr("%1 GB").arg(Math.round(bytes / 1e9))
    }

    function duration(hours: real): string {
        return hours >= 8760 ? qsTr("%1 years").arg((hours / 8760).toFixed(1))
            : hours >= 48 ? qsTr("%1 days").arg(Math.round(hours / 24)) : qsTr("%1 hours").arg(Math.round(hours))
    }

    function levelColor(level: int): color {
        return [dashboard.theme.colors.success, dashboard.theme.colors.warning, dashboard.theme.colors.critical][level]
    }
}
