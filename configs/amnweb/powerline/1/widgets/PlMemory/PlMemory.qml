pragma ComponentBehavior: Bound

// Memory as a powerline segment: how full it is with a small meter, red past warnAt. A click opens RAM and the page
// file in detail, with the use over the last minutes.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Themes
import "../PlKit"

Item {
    id: root

    component Icons: QtObject {
        property string memory
    }

    component Settings: QtObject {
        required property Theme theme

        // The segment's place in the scheme's colours, from the bar's outer ends inwards
        property int tone: 3
        property color fill: Powerline.fill(tone)
        property color ink: Powerline.ink(tone)
        property int updateInterval: 5000
        // The use, in percent, from which the segment turns red
        property real warnAt: 90
        // {percent} in use, {used} and {total} in GB
        property string label: "{percent}%"
        // The meter after the label, in pixels; 0 for none
        property int meterWidth: 22
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        property int iconSize: theme.bar.iconFont.pixelSize
        readonly property Icons icons: Icons {
            memory: "\ueea0"
        }
        property int popupWidth: 320
        property color popupTextColor: theme.colors.text
        property color graphColor: theme.colors.accent
        property color swapColor: theme.colors.warning
        property color warnColor: theme.colors.critical
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 12
        property font popupValueFont
        popupValueFont.family: theme.popup.font.family
        popupValueFont.pixelSize: 30
        popupValueFont.weight: Font.Bold
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: root.theme
    }

    readonly property var ram: monitor.data.virtual
    readonly property var swap: monitor.data.swap
    readonly property real percent: ram.percent
    readonly property bool full: percent >= settings.warnAt
    property list<real> history: []

    function gigabytes(bytes: real): string {
        return (bytes / 1073741824).toFixed(1)
    }

    implicitWidth: segment.implicitWidth
    implicitHeight: segment.implicitHeight

    Component.onDestruction: popup.hide()

    MemoryMonitor {
        id: monitor

        updateInterval: root.settings.updateInterval
        onDataChanged: root.history = [...root.history, monitor.data.virtual.percent].slice(-60)
    }

    Segment {
        id: segment

        anchors.fill: parent
        home: Qt.resolvedUrl(".")
        fill: root.settings.fill
        ink: root.settings.ink
        alert: root.full
        acceptedButtons: Qt.LeftButton
        showToolTip: !popup.visible
        toolTip: qsTr("%1 of %2 GB in use").arg(root.gigabytes(root.ram.used)).arg(root.gigabytes(root.ram.total))
        onClicked: popup.toggle()

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.settings.icons.memory
            textFormat: Text.PlainText
            color: segment.shownInk
            font.family: root.settings.iconFont.family
            font.weight: root.settings.iconFont.weight
            font.variableAxes: root.settings.iconFont.variableAxes
            font.pixelSize: root.settings.iconSize
        }

        // As wide as two digits at least, so the segment and the ones beside it don't move as the number changes
        Label {
            id: percentText

            width: Math.max(implicitWidth, percentTextSteady.advanceWidth)
            anchors.verticalCenter: parent.verticalCenter
            text: root.settings.label.replace("{percent}", root.percent.toFixed(0))
                .replace("{used}", root.gigabytes(root.ram.used)).replace("{total}", root.gigabytes(root.ram.total))
            textFormat: Text.PlainText
            color: segment.shownInk

            TextMetrics {
                id: percentTextSteady

                font: percentText.font
                text: root.settings.label.replace("{percent}", "99")
                    .replace("{used}", root.gigabytes(root.ram.used)).replace("{total}", root.gigabytes(root.ram.total))
            }
        }

        Meter {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.settings.meterWidth > 0
            width: root.settings.meterWidth
            height: 5
            value: root.percent / 100
            fillColor: segment.shownInk
            trackColor: Qt.alpha(segment.shownInk, 0.25)
        }
    }

    PlPopup {
        id: popup

        host: root
        bar: root.bar
        theme: root.theme
        font: root.settings.popupFont
        tone: root.settings.tone
        glyph: root.settings.icons.memory
        heading: qsTr("mem")
        detail: `${root.gigabytes(root.ram.used)} / ${root.gigabytes(root.ram.total)} GB`
        popupWidth: root.settings.popupWidth

        Text {
            text: `${root.percent.toFixed(0)}%`
            textFormat: Text.PlainText
            color: root.full ? root.settings.warnColor : root.settings.popupTextColor
            font: root.settings.popupValueFont
        }

        Sparkline {
            Layout.fillWidth: true
            Layout.preferredHeight: 48
            count: 60
            values: root.history
            color: root.full ? root.settings.warnColor : root.settings.graphColor
        }

        Caption {
            theme: root.theme
            text: qsTr("ram")
        }

        Meter {
            Layout.fillWidth: true
            value: root.percent / 100
            fillColor: root.full ? root.settings.warnColor : root.settings.graphColor
        }

        InfoRow {
            theme: root.theme
            label: qsTr("In use")
            value: `${root.gigabytes(root.ram.used)} GB`
        }

        InfoRow {
            theme: root.theme
            label: qsTr("Available")
            value: `${root.gigabytes(root.ram.available)} GB`
        }

        InfoRow {
            theme: root.theme
            label: qsTr("Cached")
            value: `${root.gigabytes(monitor.data.cached_bytes)} GB`
        }

        Caption {
            theme: root.theme
            text: qsTr("page file")
        }

        Meter {
            Layout.fillWidth: true
            value: root.swap.percent / 100
            fillColor: root.settings.swapColor
        }

        InfoRow {
            theme: root.theme
            label: qsTr("In use")
            value: `${root.gigabytes(root.swap.used)} / ${root.gigabytes(root.swap.total)} GB`
        }
    }
}
