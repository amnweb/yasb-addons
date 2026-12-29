pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import "../../components"
import "../../themes/ColorSchemes"

ColumnLayout {
    id: page

    required property var hardware
    required property var monitor
    readonly property var theme: hardware.theme
    readonly property var stats: monitor.data
    readonly property var history: monitor.history
    readonly property bool online: hardware.networkRatesAvailable
    readonly property color down: hardware.settings.downloadColor
    readonly property color up: {
        const tone = theme.clockAccent
        const distance = Math.abs(tone.r - down.r) + Math.abs(tone.g - down.g) + Math.abs(tone.b - down.b)
        return distance < 0.25 ? theme.colors.success : tone
    }
    property int days: 7
    readonly property var points: {
        if (!online || history.loading)
            return []
        if (days === 1)
            return history.hourly
        const start = new Date()
        start.setHours(0, 0, 0, 0)
        start.setDate(start.getDate() - days + 1)
        return history.daily.filter(point => point.stamp >= start.getTime())
    }
    readonly property real received: points.reduce((sum, p) => sum + p.downloaded, 0)
    readonly property real sent: points.reduce((sum, p) => sum + p.uploaded, 0)
    readonly property real ceiling: {
        const peak = Math.max(2, ...points.map(p => p.downloaded + p.uploaded))
        const unit = 1024 ** Math.floor(Math.log(peak) / Math.log(1024))
        const step = unit * 10 ** Math.floor(Math.log10(peak / unit / 2))
        return Math.ceil(peak / step) * step
    }
    onDaysChanged: reveal.restart()
    readonly property string status: ColorSchemes.translate(!online ? "hardware.disconnected"
        : stats.internetAvailable === true ? "hardware.internet"
        : stats.internetAvailable === false ? "hardware.noInternet" : "common.connected")
    spacing: 8

    function elapsed(seconds: real): string {
        const minutes = Math.floor(seconds / 60)
        return minutes >= 60 ? ColorSchemes.translate("format.hoursMinutes").arg(Math.floor(minutes / 60)).arg(minutes % 60)
            : `${String(minutes).padStart(2, "0")}:${String(Math.floor(seconds % 60)).padStart(2, "0")}`
    }

    function stamp(point: var, shortLabel: bool): string {
        const format = days === 1 ? (shortLabel ? "HH" : "HH:mm")
            : shortLabel ? (days === 7 ? "ddd" : "dd") : "ddd, d MMM"
        return ColorSchemes.locale.toString(new Date(point.stamp), format)
    }

    component Label: Text {
        font: page.theme.popup.font
        color: page.theme.colors.text
        textFormat: Text.PlainText
        elide: Text.ElideRight
    }

    component Card: Rectangle {
        Layout.fillWidth: true
        color: page.theme.colors.card
        radius: 20
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 6
        Layout.rightMargin: 6
        spacing: 9
        Text {
            font: page.theme.popup.iconFont
            text: page.stats.isWifi ? "\ue63e" : "\ueb2f"
            color: page.theme.colors.accent
            Accessible.ignored: true
        }
        Label {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            text: page.stats.adapterName || ColorSchemes.translate("hardware.network")
            font.weight: Font.DemiBold
        }
        Rectangle {
            width: 8
            height: 8
            radius: 4
            color: !page.online ? page.theme.colors.textSecondary
                : page.stats.internetAvailable === true ? page.theme.colors.success
                : page.stats.internetAvailable === false ? page.theme.colors.warning : page.theme.colors.accent
        }
        Label { text: page.status }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 6
        uniformCellSizes: true
        Repeater {
            model: 2
            delegate: Card {
                id: rate
                required property int index
                readonly property bool download: index === 0
                readonly property color tone: download ? page.down : page.up
                implicitHeight: 100
                Layout.minimumWidth: 0
                color: Qt.tint(page.theme.colors.card, Qt.alpha(tone, 0.11))
                topRightRadius: download ? 7 : radius
                bottomRightRadius: topRightRadius
                topLeftRadius: download ? radius : 7
                bottomLeftRadius: topLeftRadius

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 11
                    spacing: 3
                    RowLayout {
                        spacing: 6
                        Rectangle {
                            implicitWidth: 23
                            implicitHeight: 23
                            radius: 12
                            color: Qt.tint(rate.color, Qt.alpha(rate.tone, 0.2))
                            Text {
                                anchors.centerIn: parent
                                font.family: page.theme.popup.iconFont.family
                                font.pixelSize: 16
                                text: rate.download ? "\ue5db" : "\ue5d8"
                                color: page.theme.adjustContrast(rate.tone, parent.color, page.theme.colors.text)
                                Accessible.ignored: true
                            }
                        }
                        Label {
                            Layout.fillWidth: true
                            text: ColorSchemes.translate(rate.download ? "hardware.download" : "hardware.upload")
                            font.weight: Font.DemiBold
                        }
                    }
                    Label {
                        Layout.fillWidth: true
                        font.pixelSize: 18
                        font.weight: Font.DemiBold
                        fontSizeMode: Text.HorizontalFit
                        minimumPixelSize: 12
                        text: page.online ? page.hardware.speed(rate.download ? page.stats.downloadRate : page.stats.uploadRate) : "—"
                    }
                    PerformanceGraph {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        visible: page.online
                        samples: rate.download ? page.hardware.downloadHistory : page.hardware.uploadHistory
                        stretchHistory: true
                        maximum: Math.max(1, page.hardware.networkPeak)
                        ink: rate.tone
                        showGrid: false
                    }
                }
            }
        }
    }

    Card {
        implicitHeight: session.implicitHeight + 24
        GridLayout {
            id: session
            anchors.fill: parent
            anchors.margins: 12
            columns: 2
            rowSpacing: 6
            columnSpacing: 8
            Label { Layout.fillWidth: true; text: ColorSchemes.translate("hardware.session"); font.weight: Font.DemiBold }
            Label {
                Layout.alignment: Qt.AlignRight
                text: page.online ? page.elapsed(page.stats.sessionSeconds) : "—"
                color: page.theme.colors.textSecondary
            }
            Label {
                Layout.fillWidth: true
                Layout.columnSpan: 2
                text: page.online ? `↓  ${page.hardware.amount(page.stats.sessionDownloaded)}      ↑  ${page.hardware.amount(page.stats.sessionUploaded)}` : "—"
            }
            Label { text: ColorSchemes.translate("hardware.peak"); color: page.theme.colors.textSecondary }
            Label {
                Layout.alignment: Qt.AlignRight
                color: page.theme.colors.textSecondary
                text: page.online ? page.hardware.speed(page.hardware.networkPeak) : "—"
            }
        }
    }

    Card {
        implicitHeight: usage.implicitHeight + 28
        ColumnLayout {
            id: usage
            anchors.fill: parent
            anchors.margins: 14
            spacing: 10

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 8
                Label {
                    Layout.fillWidth: true
                    text: ColorSchemes.translate("performance.usageHistory")
                    font.pixelSize: 16
                    font.weight: Font.DemiBold
                    Accessible.role: Accessible.Heading
                }
                RowLayout {
                    Layout.fillWidth: true
                    uniformCellSizes: true
                    spacing: 3
                    Repeater {
                        model: [1, 7, 30]
                        delegate: T.Button {
                            id: tab
                            required property int modelData
                            required property int index
                            readonly property bool selected: page.days === modelData
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            implicitHeight: 34
                            hoverEnabled: true
                            focusPolicy: Qt.StrongFocus
                            Accessible.role: Accessible.RadioButton
                            Accessible.checkable: true
                            Accessible.checked: selected
                            text: modelData === 1 ? ColorSchemes.translate("common.today")
                                : ColorSchemes.translate("hardware.historyDays").arg(modelData)
                            onClicked: page.days = modelData
                            Keys.onReturnPressed: page.days = modelData
                            Keys.onEnterPressed: page.days = modelData
                            HoverHandler { cursorShape: Qt.PointingHandCursor }
                            background: Rectangle {
                                radius: tab.selected ? 17 : 5
                                topLeftRadius: tab.index === 0 ? 17 : radius
                                bottomLeftRadius: topLeftRadius
                                topRightRadius: tab.index === 2 ? 17 : radius
                                bottomRightRadius: topRightRadius
                                color: tab.selected ? page.theme.colors.accent
                                    : Qt.tint(page.theme.colors.card, Qt.alpha(page.theme.colors.accent,
                                        tab.down ? 0.28 : tab.hovered ? 0.19 : 0.09))
                                border.width: tab.visualFocus ? 2 : 0
                                border.color: page.theme.colors.text
                                Behavior on radius { NumberAnimation { duration: page.theme.popup.openDuration; easing.type: Easing.OutCubic } }
                            }
                            contentItem: Label {
                                text: tab.text
                                color: tab.selected ? page.theme.colors.textOnAccent : page.theme.colors.text
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                        }
                    }
                }
            }

            Label {
                visible: !page.points.length
                Layout.fillWidth: true
                Layout.preferredHeight: 100
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                wrapMode: Text.Wrap
                text: !page.online ? page.status : ColorSchemes.translate(page.history.loading
                    ? "hardware.historyLoading" : "hardware.historyEmpty")
                color: page.theme.colors.textSecondary
            }

            GridLayout {
                visible: page.points.length > 0
                Layout.fillWidth: true
                columns: width < 275 ? 1 : 2
                Label {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    font.pixelSize: 25
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 15
                    font.weight: Font.DemiBold
                    text: page.hardware.amount(page.received + page.sent)
                }
                GridLayout {
                    columns: 3
                    columnSpacing: 6
                    rowSpacing: 4
                    Rectangle { implicitWidth: 8; implicitHeight: 8; radius: 4; color: page.down }
                    Label { text: ColorSchemes.translate("hardware.download"); font.pixelSize: 12 }
                    Label { Layout.alignment: Qt.AlignRight; text: page.hardware.amount(page.received); font.pixelSize: 12 }
                    Rectangle { implicitWidth: 8; implicitHeight: 8; radius: 4; color: page.up }
                    Label { text: ColorSchemes.translate("hardware.upload"); font.pixelSize: 12 }
                    Label { Layout.alignment: Qt.AlignRight; text: page.hardware.amount(page.sent); font.pixelSize: 12 }
                }
            }

            Item {
                id: plot
                Layout.fillWidth: true
                Layout.leftMargin: 51
                Layout.topMargin: 5
                implicitHeight: 137
                readonly property int chartHeight: 112
                property real progress: 1
                visible: page.points.length > 0
                activeFocusOnTab: true
                property int selected: -1
                readonly property real slot: Math.max(1, width / Math.max(1, page.points.length))
                readonly property int current: pointer.hovered
                    ? Math.min(page.points.length - 1, Math.floor(pointer.point.position.x / slot))
                    : activeFocus ? selected : -1
                readonly property var point: page.points[current]
                Accessible.role: Accessible.Graphic
                Accessible.name: detail.text
                onActiveFocusChanged: if (activeFocus) selected = page.points.length - 1
                Keys.onLeftPressed: selected = Math.max(0, selected - 1)
                Keys.onRightPressed: selected = Math.min(page.points.length - 1, selected + 1)
                HoverHandler { id: pointer }
                NumberAnimation {
                    id: reveal
                    target: plot
                    property: "progress"
                    from: 0
                    to: 1
                    duration: page.theme.popup.openDuration
                    easing.type: Easing.OutCubic
                }

                Repeater {
                    model: 3
                    Rectangle {
                        required property int index
                        width: plot.width
                        height: 1
                        y: index * plot.chartHeight / 2
                        color: Qt.alpha(page.theme.colors.text, index === 2 ? 0.16 : 0.08)
                        Label {
                            anchors.right: parent.left
                            anchors.rightMargin: 7
                            anchors.verticalCenter: parent.verticalCenter
                            width: 46
                            horizontalAlignment: Text.AlignRight
                            font.pixelSize: 10
                            fontSizeMode: Text.HorizontalFit
                            minimumPixelSize: 8
                            color: page.theme.colors.textSecondary
                            text: parent.index === 2 ? "0" : page.hardware.amount(page.ceiling * (2 - parent.index) / 2)
                        }
                    }
                }
                Repeater {
                    model: page.points.length
                    delegate: Item {
                        id: bar
                        required property int index
                        readonly property var entry: page.points[index]
                        readonly property real scaleFactor: plot.chartHeight * plot.progress / page.ceiling
                        readonly property real total: entry ? entry.downloaded + entry.uploaded : 0
                        readonly property int totalHeight: total > 0 ? Math.max(1, Math.round(total * scaleFactor)) : 0
                        readonly property bool highlighted: plot.current === index
                        width: plot.slot
                        height: plot.chartHeight
                        x: index * width
                        opacity: plot.current < 0 || highlighted ? 1 : 0.48
                        Behavior on opacity { NumberAnimation { duration: 90 } }
                        Rectangle {
                            visible: bar.highlighted
                            anchors.fill: parent
                            anchors.leftMargin: 1
                            anchors.rightMargin: 1
                            radius: Math.min(9, width / 2)
                            color: Qt.alpha(page.theme.colors.accent, 0.12)
                        }
                        Rectangle {
                            id: downloaded
                            anchors.bottom: parent.bottom
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: Math.max(1, Math.min(19, Math.round(bar.width * 0.58)))
                            height: bar.total > 0 ? Math.round(bar.totalHeight * bar.entry.downloaded / bar.total) : 0
                            topLeftRadius: height === bar.totalHeight ? Math.min(6, height / 2) : 0
                            topRightRadius: topLeftRadius
                            color: page.down
                        }
                        Rectangle {
                            anchors.bottom: downloaded.top
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: downloaded.width
                            height: bar.totalHeight - downloaded.height
                            topLeftRadius: Math.min(6, height / 2)
                            topRightRadius: topLeftRadius
                            color: page.up
                        }
                        Label {
                            anchors.top: parent.bottom
                            anchors.topMargin: 5
                            anchors.horizontalCenter: parent.horizontalCenter
                            visible: bar.index % Math.max(1, Math.ceil(30 / plot.slot)) === 0
                            text: bar.entry ? page.stamp(bar.entry, true) : ""
                            font.pixelSize: 11
                            color: bar.highlighted ? page.theme.colors.accent : page.theme.colors.textSecondary
                        }
                    }
                }
            }
            Label {
                id: detail
                Layout.fillWidth: true
                visible: plot.visible
                horizontalAlignment: Text.AlignHCenter
                color: plot.point ? page.theme.colors.text : page.theme.colors.textSecondary
                font.pixelSize: 12
                text: plot.point ? `${page.stamp(plot.point, false)}   ·   ↓ ${page.hardware.amount(plot.point.downloaded)}   ↑ ${page.hardware.amount(plot.point.uploaded)}`
                    : page.history.updatedAt > 0 ? ColorSchemes.translate("hardware.historyUpdated")
                        .arg(ColorSchemes.locale.toString(new Date(page.history.updatedAt), "HH:mm")) : ""
            }
        }
    }
}
