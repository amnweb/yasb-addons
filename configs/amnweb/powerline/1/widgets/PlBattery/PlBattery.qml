pragma ComponentBehavior: Bound

// The battery as a powerline segment, red and pulsing when it runs low; it hides on a PC without a battery. A click
// opens the time left and the battery's health.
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
        property list<string> levels
        property list<string> charging
    }

    component Settings: QtObject {
        required property Theme theme

        // The segment's place in the scheme's colours, from the bar's outer ends inwards
        property int tone: 1
        property color fill: Powerline.fill(tone)
        property color ink: Powerline.ink(tone)
        property int updateInterval: 10000
        // The charge, in percent, at or under which the segment turns red while on battery
        property int warnAt: 15
        // {percent} is the charge
        property string label: "{percent}%"
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        property int iconSize: theme.bar.iconFont.pixelSize
        // Glyphs from empty to full
        readonly property Icons icons: Icons {
            levels: ["\ue850", "\ue851", "\ue852", "\ue853", "\ue854", "\ue855", "\ue856", "\ue857", "\ue858", "\ue859", "\ue83f"]
            charging: ["\ue85a", "\ue85b", "\ue85c", "\ue85d", "\ue85e", "\ue85f", "\ue860", "\ue861", "\ue862", "\ue83e", "\uea93"]
        }
        property int popupWidth: 300
        property color popupTextColor: theme.colors.text
        property color goodColor: theme.colors.success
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

    readonly property var info: battery.data
    readonly property int percent: info.percent ?? 0
    readonly property bool low: percent <= settings.warnAt && !info.pluggedIn
    readonly property string status: info.charging ? qsTr("charging") : info.pluggedIn ? qsTr("plugged in") : qsTr("on battery")
    readonly property string glyph: {
        const list = info.charging ? settings.icons.charging : settings.icons.levels
        return list[Math.max(0, Math.min(list.length - 1, Math.round(percent / 100 * (list.length - 1))))]
    }

    function known(value: var, unit: string, digits: int): string {
        return value === null || value === undefined ? "-" : `${Number(value).toFixed(digits)}${unit}`
    }

    visible: battery.available
    implicitWidth: battery.available ? segment.implicitWidth : 0
    implicitHeight: segment.implicitHeight

    Component.onDestruction: popup.hide()

    BatteryMonitor {
        id: battery

        updateInterval: root.settings.updateInterval
    }

    Segment {
        id: segment

        anchors.fill: parent
        home: Qt.resolvedUrl(".")
        fill: root.settings.fill
        ink: root.settings.ink
        alert: root.low
        acceptedButtons: Qt.LeftButton
        showToolTip: !popup.visible
        toolTip: root.info.timeNatural ? `${root.status} · ${root.info.timeNatural}` : root.status
        onClicked: {
            if (!popup.visible)
                battery.refresh()
            popup.toggle()
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.glyph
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
            text: root.settings.label.replace("{percent}", root.percent)
            textFormat: Text.PlainText
            color: segment.shownInk

            TextMetrics {
                id: percentTextSteady

                font: percentText.font
                text: root.settings.label.replace("{percent}", "99")
            }
        }
    }

    PlPopup {
        id: popup

        host: root
        bar: root.bar
        theme: root.theme
        font: root.settings.popupFont
        tone: root.settings.tone
        glyph: root.glyph
        heading: qsTr("bat")
        detail: root.status
        popupWidth: root.settings.popupWidth

        RowLayout {
            Layout.fillWidth: true

            Text {
                text: `${root.percent}%`
                textFormat: Text.PlainText
                color: root.low ? root.settings.warnColor : root.settings.popupTextColor
                font: root.settings.popupValueFont
            }

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignRight
                text: root.info.timeText || (root.info.timeUnlimited ? "∞" : "")
                textFormat: Text.PlainText
                color: root.settings.popupTextColor
                font: root.settings.popupFont
            }
        }

        Meter {
            Layout.fillWidth: true
            value: root.percent / 100
            fillColor: root.low ? root.settings.warnColor : root.settings.goodColor
        }

        Caption {
            theme: root.theme
            text: qsTr("battery")
        }

        InfoRow {
            theme: root.theme
            label: qsTr("Time left")
            value: root.info.timeNatural || "-"
        }

        InfoRow {
            theme: root.theme
            label: qsTr("Rate")
            value: root.known(root.info.rate, " W", 1)
        }

        InfoRow {
            theme: root.theme
            label: qsTr("Health")
            value: root.known(root.info.health, "%", 1)
        }

        InfoRow {
            theme: root.theme
            label: qsTr("Cycles")
            value: root.known(root.info.cycleCount, "", 0)
        }

        InfoRow {
            theme: root.theme
            label: qsTr("Temperature")
            value: root.known(root.info.temperature, " °C", 1)
        }
    }
}
