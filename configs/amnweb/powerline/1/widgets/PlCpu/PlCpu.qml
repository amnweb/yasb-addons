pragma ComponentBehavior: Bound

// The CPU as a powerline segment: its usage with a sparkline of the last minute, red and pulsing past warnAt. A click
// opens a popup with the usage over time, the speed and every core.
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
        property string cpu
    }

    component Settings: QtObject {
        required property Theme theme

        // The segment's place in the scheme's colours, from the bar's outer ends inwards
        property int tone: 4
        property color fill: Powerline.fill(tone)
        property color ink: Powerline.ink(tone)
        // Milliseconds between two readings
        property int updateInterval: 2000
        // The usage, in percent, from which the segment turns red
        property real warnAt: 85
        // {usage} is the usage in percent
        property string label: "{usage}%"
        // The meter after the label, as on the memory segment; 0 for none
        property int meterWidth: 22
        // Keys that open the popup, such as "alt+shift+c"; "" for none
        property string hotkey: ""
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        property int iconSize: theme.bar.iconFont.pixelSize
        readonly property Icons icons: Icons {
            cpu: "\ueea1"
        }
        property int popupWidth: 340
        property color popupTextColor: theme.colors.text
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color graphColor: theme.colors.accent
        property color warnColor: theme.colors.critical
        property color coreTrackColor: theme.colors.card
        property font popupValueFont
        popupValueFont.family: theme.popup.font.family
        popupValueFont.pixelSize: 30
        popupValueFont.weight: Font.Bold
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 12
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: root.theme
    }
    readonly property real usage: monitor.data.percent.total
    readonly property bool busy: usage >= settings.warnAt
    property list<real> history: []

    implicitWidth: segment.implicitWidth
    implicitHeight: segment.implicitHeight

    Component.onDestruction: popup.hide()

    CpuMonitor {
        id: monitor

        updateInterval: root.settings.updateInterval
        onDataChanged: root.history = [...root.history, monitor.data.percent.total].slice(-60)
    }

    Hotkey {
        keys: root.settings.hotkey
        onActivated: popup.toggle()
    }

    Segment {
        id: segment

        anchors.fill: parent
        home: Qt.resolvedUrl(".")
        fill: root.settings.fill
        ink: root.settings.ink
        alert: root.busy
        showToolTip: !popup.visible
        toolTip: qsTr("CPU %1% at %2 GHz").arg(root.usage.toFixed(1)).arg((monitor.data.freq.current / 1000).toFixed(2))
        onClicked: popup.toggle()

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.settings.icons.cpu
            textFormat: Text.PlainText
            color: segment.shownInk
            font.family: root.settings.iconFont.family
            font.weight: root.settings.iconFont.weight
            font.variableAxes: root.settings.iconFont.variableAxes
            font.pixelSize: root.settings.iconSize
        }

        // As wide as two digits at least, so the segment and the ones beside it don't move as the number changes
        Label {
            id: usageText

            width: Math.max(implicitWidth, usageTextSteady.advanceWidth)
            anchors.verticalCenter: parent.verticalCenter
            text: root.settings.label.replace("{usage}", root.usage.toFixed(0))
            textFormat: Text.PlainText
            color: segment.shownInk

            TextMetrics {
                id: usageTextSteady

                font: usageText.font
                text: root.settings.label.replace("{usage}", "99")
            }
        }

        Meter {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.settings.meterWidth > 0
            width: root.settings.meterWidth
            height: 5
            value: root.usage / 100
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
        glyph: root.settings.icons.cpu
        heading: "cpu"
        detail: qsTr("%1 cores · %2 threads").arg(monitor.data.cores.physical).arg(monitor.data.cores.total)
        popupWidth: root.settings.popupWidth

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Text {
                text: `${root.usage.toFixed(0)}%`
                textFormat: Text.PlainText
                color: root.busy ? root.settings.warnColor : root.settings.popupTextColor
                font: root.settings.popupValueFont
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                Text {
                    Layout.alignment: Qt.AlignRight
                    text: `${(monitor.data.freq.current / 1000).toFixed(2)} GHz`
                    textFormat: Text.PlainText
                    color: root.settings.popupTextColor
                    font: root.settings.popupFont
                }

                Text {
                    Layout.alignment: Qt.AlignRight
                    text: qsTr("base %1 GHz").arg((monitor.data.freq.max / 1000).toFixed(2))
                    textFormat: Text.PlainText
                    color: root.settings.popupSecondaryTextColor
                    font: root.settings.popupFont
                }
            }
        }

        Sparkline {
            Layout.fillWidth: true
            Layout.preferredHeight: 64
            count: 60
            values: root.history
            color: root.busy ? root.settings.warnColor : root.settings.graphColor
            fillOpacity: 0.2
            lineWidth: 1.8
        }

        Caption {
            theme: root.theme
            text: qsTr("cores")
        }

        // A bar for each logical core
        Row {
            id: cores

            readonly property list<real> loads: monitor.data.percent.core
            readonly property real barWidth: Math.max(3, (width - spacing * (loads.length - 1)) / Math.max(1, loads.length))

            Layout.fillWidth: true
            Layout.preferredHeight: 40
            spacing: loads.length > 24 ? 2 : 4

            Repeater {
                model: cores.loads.length

                delegate: Rectangle {
                    id: coreBar

                    required property int index
                    readonly property real load: cores.loads[index] ?? 0

                    width: cores.barWidth
                    height: cores.height
                    radius: 2
                    color: root.settings.coreTrackColor

                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: Math.max(2, parent.height * coreBar.load / 100)
                        radius: 2
                        color: coreBar.load >= root.settings.warnAt ? root.settings.warnColor : root.settings.graphColor

                        Behavior on height {
                            NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
                        }
                    }
                }
            }
        }
    }
}
