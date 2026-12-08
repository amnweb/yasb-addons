pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Shapes
import Yasb.Common
import Yasb
import Yasb.Bar
import Yasb.Themes
import "../../layouts"
import "../FrameWelcome"

// Performance: CPU, GPU and memory as rings with their last minute, and the network below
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
    // A part of the PC: its kind and name, how busy it is as a ring beside its readings, and its last minute
    component Device: Card {
        id: device

        required property string glyph
        required property string title
        property string subtitle
        // 0 to 100
        required property real value
        // Each a label, a value and, under it, a smaller note; empty values are left out
        property var stats: []
        // The last minute, 0 to 100
        property list<real> history: []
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

                Item {
                    implicitWidth: 84
                    implicitHeight: 84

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
                            strokeColor: page.dashboard.accentColor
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
                        font.pixelSize: 20
                        font.weight: 700
                    }
                }

                GridLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    columns: 2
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

            Item {
                Layout.fillHeight: true
            }

            HistoryGraph {
                Layout.fillWidth: true
                Layout.preferredHeight: 40
                visible: device.history.length > 1
                values: device.history
                lineColor: page.dashboard.accentColor
                gridColor: page.dashboard.theme.colors.divider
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
        history: dashboard.cpuHistory
        value: reading?.percent.total ?? 0
        stats: [
            { label: qsTr("Clock"), value: `${((sensor?.clock || reading?.freq.current || 0) / 1000).toFixed(2)} GHz` },
            { label: qsTr("Voltage"), value: sensor?.voltage ? `${sensor.voltage.toFixed(3)} V` : "" },
            { label: qsTr("Temperature"), value: sensor?.temp ? `${Math.round(sensor.temp)} °C` : "",
                note: dashboard.range("cpu") },
            { label: qsTr("Power"), value: sensor?.power ? `${Math.round(sensor.power)} W` : "" },
            { label: qsTr("Cores / threads"), value: `${reading?.cores.physical ?? 0} / ${reading?.cores.total ?? 0}` }
        ]
    }

    Device {
        readonly property var reading: monitors.item?.gpu.data
        readonly property var sensor: dashboard.sensors.gpu

        Layout.fillWidth: true
        Layout.fillHeight: true
        glyph: "developer_board"
        title: "GPU"
        subtitle: reading?.name || sensor?.name || ""
        history: dashboard.gpuHistory
        value: reading?.utilization ?? 0
        stats: [
            { label: qsTr("Clock"), value: (sensor?.clock || dashboard.gpuClock) ? `${Math.round(sensor?.clock || dashboard.gpuClock)} MHz` : "" },
            { label: qsTr("Voltage"), value: sensor?.voltage ? `${sensor.voltage.toFixed(3)} V` : "" },
            { label: qsTr("Temperature"), value: (sensor?.temp || reading?.temp) ? `${Math.round(sensor?.temp || reading.temp)} °C` : "",
                note: dashboard.range("gpu") },
            { label: qsTr("Power"), value: (sensor?.power || reading?.power_draw) ? `${Math.round(sensor?.power || reading.power_draw)} W` : "" },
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
        history: dashboard.memoryHistory
        value: reading?.virtual?.percent ?? 0
        stats: [
            { label: qsTr("In use"), value: `${dashboard.gigabytes(reading?.virtual?.used ?? 0)} GB` },
            { label: qsTr("Free"), value: `${dashboard.gigabytes(reading?.virtual?.available ?? 0)} GB` },
            { label: qsTr("Cached"), value: reading?.cached_bytes ? `${dashboard.gigabytes(reading.cached_bytes)} GB` : "" },
            { label: qsTr("Swap"), value: `${dashboard.gigabytes(reading?.swap?.used ?? 0)} / ${dashboard.gigabytes(reading?.swap?.total ?? 0)} GB` }
        ]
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
}
