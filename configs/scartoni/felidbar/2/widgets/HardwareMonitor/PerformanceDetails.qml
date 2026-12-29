pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import "../../components"
import "../../themes/ColorSchemes"

ColumnLayout {
    id: page

    required property var host
    required property string section
    required property var stats
    required property bool available
    readonly property bool processor: section === "cpu"
    readonly property bool memory: section === "ram"
    readonly property var theme: host.theme
    readonly property color tone: processor ? host.settings.cpuColor : memory ? host.settings.memoryColor : host.settings.gpuColor
    readonly property list<real> samples: !available ? [] : processor ? host.cpuHistory : memory ? host.ramHistory : host.gpuHistory
    readonly property int count: samples.length
    readonly property real current: count ? samples[count - 1] : NaN
    readonly property real minimum: count ? Math.min(...samples) : NaN
    readonly property real maximum: count ? Math.max(...samples) : NaN
    readonly property real average: count ? samples.reduce((sum, value) => sum + value, 0) / count : NaN
    readonly property real temperature: processor ? host.cpuTemperature : host.gpuTemperature
    readonly property bool hasTemperature: !memory && available && Number.isFinite(temperature)
    readonly property real capacity: !available || processor ? 0 : memory ? stats.virtual.total : stats.mem_total
    readonly property real used: !available || processor ? 0 : memory ? stats.virtual.used : stats.mem_used
    readonly property var metrics: {
        if (!available)
            return []
        const data = stats
        if (processor)
            return [
                ["cpu.currentFrequency", data.freq.current > 0 ? host.frequency(data.freq.current) : "—"],
                ["cpu.baseFrequency", data.freq.max > 0 ? host.frequency(data.freq.max) : "—"],
                ["cpu.physicalCores", host.number(data.cores.physical, 0)],
                ["cpu.logicalCores", host.number(data.cores.total, 0)]
            ]
        if (memory)
            return [
                ["memory.cached", host.amount(data.cached_bytes)],
                ["memory.swapInUse", host.usage(data.swap.used, data.swap.total)]
            ]
        const values = []
        if (data.mem_shared_total > 0)
            values.push(["hardware.sharedMemory", host.usage(data.mem_shared_used, data.mem_shared_total)])
        if (data.power_draw > 0)
            values.push(["hardware.powerDraw", ColorSchemes.translate("hardware.watts").arg(host.number(data.power_draw, 1))])
        if (data.fan_speed > 0)
            values.push(["hardware.fan", host.percent(data.fan_speed)])
        return values
    }
    spacing: 8

    component Label: Text {
        font: page.theme.popup.font
        color: page.theme.colors.text
        textFormat: Text.PlainText
        elide: Text.ElideRight
    }

    component Card: Rectangle {
        Layout.fillWidth: true
        radius: 20
        color: page.theme.colors.card
    }

    component Meter: Rectangle {
        required property real fraction
        Layout.fillWidth: true
        implicitHeight: 6
        radius: 3
        color: Qt.alpha(page.tone, 0.18)
        Rectangle {
            height: parent.height
            width: parent.width * Math.min(1, Math.max(0, parent.fraction))
            radius: parent.radius
            color: page.tone
            Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        }
    }

    Label {
        Layout.fillWidth: true
        Layout.leftMargin: 6
        Layout.rightMargin: 6
        visible: text !== ""
        text: !page.available ? page.host.unavailable
            : page.processor ? HardwareInventory.cpuName || ColorSchemes.translate("cpu.processor")
            : page.memory ? ColorSchemes.translate("hardware.installedMemory").arg(page.host.amount(page.capacity))
            : page.stats.name
        font.weight: Font.DemiBold
        wrapMode: Text.Wrap
        maximumLineCount: 2
    }

    RowLayout {
        visible: page.available
        Layout.fillWidth: true
        uniformCellSizes: true
        spacing: 6

        Repeater {
            model: 2
            delegate: Card {
                id: tile
                required property int index
                readonly property bool usage: index === 0
                readonly property color ink: usage ? page.tone
                    : page.memory ? page.theme.colors.success : page.theme.colors.warning
                Layout.minimumWidth: 0
                implicitHeight: 100
                topLeftRadius: usage ? radius : 7
                bottomLeftRadius: topLeftRadius
                topRightRadius: usage ? 7 : radius
                bottomRightRadius: topRightRadius
                color: Qt.tint(page.theme.colors.card, Qt.alpha(ink, 0.11))

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 4
                    RowLayout {
                        spacing: 6
                        Rectangle {
                            implicitWidth: 23
                            implicitHeight: 23
                            radius: 12
                            color: Qt.tint(tile.color, Qt.alpha(tile.ink, 0.2))
                            Text {
                                anchors.centerIn: parent
                                font.family: page.theme.popup.iconFont.family
                                font.pixelSize: 16
                                text: tile.usage ? "\ue9e4" : page.memory ? "\ue322" : "\ue846"
                                color: page.theme.adjustContrast(tile.ink, parent.color, page.theme.colors.text)
                                Accessible.ignored: true
                            }
                        }
                        Label {
                            Layout.fillWidth: true
                            text: ColorSchemes.translate(tile.usage ? "hardware.metricUsage"
                                : page.memory ? "memory.available" : "weather.temperature")
                            font.weight: Font.DemiBold
                        }
                    }
                    Label {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 30
                        verticalAlignment: Text.AlignVCenter
                        text: tile.usage ? (page.count ? page.host.percent(page.current) : "—")
                            : page.memory ? page.host.amount(page.stats.virtual.available)
                            : page.host.temperature(page.temperature)
                        font.pixelSize: 22
                        font.weight: Font.DemiBold
                        fontSizeMode: Text.HorizontalFit
                        minimumPixelSize: 14
                    }
                    Item {
                        Layout.fillWidth: true
                        implicitHeight: 16
                        Meter {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width
                            visible: tile.usage
                            fraction: page.count ? page.current / 100 : 0
                        }
                        Label {
                            visible: !tile.usage
                            anchors.fill: parent
                            font.pixelSize: 12
                            color: page.theme.colors.textSecondary
                            text: tile.usage ? "" : page.memory ? page.host.percent(100 - page.stats.virtual.percent)
                                : !page.hasTemperature ? page.host.unavailable
                                : page.processor ? page.host.temperatureRange(page.host.cpuTemperatureMin, page.host.cpuTemperatureMax)
                                : page.host.temperatureRange(page.host.gpuTemperatureMin, page.host.gpuTemperatureMax)
                        }
                    }
                }
            }
        }
    }

    Card {
        visible: page.metrics.length > 0 || page.capacity > 0
        implicitHeight: readings.implicitHeight + 26
        ColumnLayout {
            id: readings
            anchors.fill: parent
            anchors.margins: 13
            spacing: 9
            RowLayout {
                visible: page.capacity > 0
                Label {
                    Layout.fillWidth: true
                    text: ColorSchemes.translate(page.memory ? "hardware.inUse" : "hardware.videoMemory")
                }
                Label {
                    text: page.host.usage(page.used, page.capacity)
                    font.weight: Font.DemiBold
                }
            }
            Meter {
                visible: page.capacity > 0
                fraction: page.capacity > 0 ? page.used / page.capacity : 0
            }
            Repeater {
                model: page.metrics.length
                delegate: RowLayout {
                    id: row
                    required property int index
                    readonly property var metric: page.metrics[index]
                    Layout.fillWidth: true
                    Label {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        text: row.metric ? ColorSchemes.translate(row.metric[0]) : ""
                        color: page.theme.colors.textSecondary
                        wrapMode: Text.Wrap
                    }
                    Label {
                        text: row.metric?.[1] ?? ""
                        font.weight: Font.DemiBold
                    }
                }
            }
        }
    }

    Card {
        visible: page.count > 0
        implicitHeight: history.implicitHeight + 28
        ColumnLayout {
            id: history
            anchors.fill: parent
            anchors.margins: 14
            spacing: 11
            RowLayout {
                Label {
                    Layout.fillWidth: true
                    text: ColorSchemes.translate("performance.usageHistory")
                    font.pixelSize: 16
                    font.weight: Font.DemiBold
                    Accessible.role: Accessible.Heading
                }
                Label {
                    id: readout
                    font.pixelSize: 12
                    color: page.theme.colors.textSecondary
                    text: plot.current >= 0 ? page.host.percent(page.samples[plot.current])
                        : ColorSchemes.translate("hardware.samples").arg(page.count)
                }
            }
            Item {
                id: plot
                Layout.fillWidth: true
                Layout.leftMargin: 38
                Layout.topMargin: 4
                Layout.bottomMargin: 4
                implicitHeight: 108
                activeFocusOnTab: true
                property int selected: 0
                readonly property int current: !page.count ? -1 : pointer.hovered
                    ? Math.max(0, Math.min(page.count - 1, Math.round((pointer.point.position.x - 3) / Math.max(1, width - 6) * (page.count - 1))))
                    : activeFocus ? Math.min(selected, page.count - 1) : -1
                readonly property int ceiling: page.count ? Math.min(100, Math.max(10, Math.ceil(page.maximum / 10) * 10)) : 100
                Accessible.role: Accessible.Graphic
                Accessible.name: current < 0 ? readout.text
                    : ColorSchemes.translate("hardware.sample").arg(current + 1).arg(page.count) + " · " + readout.text
                onActiveFocusChanged: if (activeFocus) selected = page.count - 1
                Keys.onLeftPressed: selected = Math.max(0, current - 1)
                Keys.onRightPressed: selected = Math.min(page.count - 1, current + 1)
                HoverHandler { id: pointer }
                Repeater {
                    model: 3
                    Label {
                        required property int index
                        anchors.right: parent.left
                        anchors.rightMargin: 6
                        y: index * plot.height / 2 - height / 2
                        font.pixelSize: 10
                        color: page.theme.colors.textSecondary
                        text: page.host.percent(plot.ceiling * (2 - index) / 2)
                    }
                }
                PerformanceGraph {
                    anchors.fill: parent
                    samples: page.samples
                    stretchHistory: true
                    maximum: plot.ceiling
                    ink: page.tone
                    gridColor: Qt.alpha(page.theme.colors.text, 0.1)
                    showEndpoint: plot.current < 0
                }
                Rectangle {
                    visible: plot.current >= 0
                    x: page.count < 2 ? plot.width - 3 : 3 + plot.current * (plot.width - 6) / (page.count - 1)
                    width: 1
                    height: parent.height
                    color: page.tone
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 3 + (1 - (page.samples[plot.current] ?? 0) / plot.ceiling) * (plot.height - 6) - height / 2
                        width: 9
                        height: 9
                        radius: 5
                        color: page.tone
                    }
                }
            }
            Row {
                id: summaryRow
                Layout.fillWidth: true
                Repeater {
                    model: ["hardware.minimum", "hardware.average", "hardware.maximum"]
                    delegate: ColumnLayout {
                        id: summary
                        required property int index
                        required property string modelData
                        width: summaryRow.width / 3
                        spacing: 2
                        Label {
                            Layout.alignment: Qt.AlignHCenter
                            text: ColorSchemes.translate(summary.modelData)
                            font.pixelSize: 12
                            color: page.theme.colors.textSecondary
                        }
                        Label {
                            Layout.alignment: Qt.AlignHCenter
                            text: page.count ? page.host.percent([page.minimum, page.average, page.maximum][summary.index]) : "—"
                            font.weight: Font.DemiBold
                        }
                    }
                }
            }
        }
    }
}
