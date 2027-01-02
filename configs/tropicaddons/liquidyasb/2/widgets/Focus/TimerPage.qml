pragma ComponentBehavior: Bound

import "../_optical/LiquidStrings.js" as Strings
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../_optical" as Glass

// The running timers, and the time of the next one
ColumnLayout {
    id: page
    // The widget, which has the alarm clock of YASB
    required property Item host
    readonly property var theme: host.theme
    readonly property bool still: host.reducedMotion
    readonly property int seconds: hours.value*3600 + minutes.value*60 + rest.value
    spacing: 12

    function start() {
        if (seconds === 0) return
        host.alarms.runTimer(seconds, name.text.trim())
        name.clear()
    }
    Component.onCompleted: minutes.show(5)

    ListView {
        id: list
        Layout.fillWidth: true
        Layout.preferredHeight: implicitHeight
        implicitHeight: Math.min(3, count)*54 - (count > 0 ? 4 : 0)
        visible: count > 0
        clip: true
        interactive: count > 3
        boundsBehavior: Flickable.StopAtBounds
        spacing: 4
        // By number, so a second that passes does not make the rows anew
        model: page.host.alarms.timers.length
        delegate: Rectangle {
            id: card
            required property int index
            readonly property var timer: page.host.alarms.timers[index] ?? null
            readonly property bool paused: (timer?.paused ?? 0) > 0
            readonly property int secondsLeft: timer ? page.host.timerLeft(timer) : 0
            width: ListView.view?.width ?? 0
            height: 50
            radius: 15
            color: Qt.alpha("#ffffff", 0.055)
            border.width: 1
            border.color: Qt.alpha("#ffffff", 0.09)
            FocusRing {
                id: ring
                x: 12; anchors.verticalCenter: parent.verticalCenter
                width: 26; height: 26
                thickness: 3.5
                amount: card.timer ? card.secondsLeft / Math.max(1, card.timer.duration) : 0
                ink: page.host.timerInk
                opacity: card.paused ? 0.5 : 1
            }
            Column {
                anchors.left: ring.right
                anchors.leftMargin: 11
                anchors.right: buttons.left
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                Glass.PanelText { theme: page.theme; width: parent.width; text: page.host.leftText(card.secondsLeft); size: 17; font.weight: Font.DemiBold; font.features: ({ "tnum": 1 }); rank: card.paused ? 1 : 0 }
                Glass.PanelText { theme: page.theme; width: parent.width; text: card.timer ? page.host.timerText(card.timer) : ""; size: 11; rank: 2 }
            }
            Row {
                id: buttons
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                Glass.SymbolButton { systemReducedMotion: page.still; glyph: card.paused ? "\ue037" : "\ue034"; size: 20; tip: card.paused ? Strings.tr("Resume") : Strings.tr("Pause"); onClicked: card.paused ? page.host.alarms.resumeTimer(card.timer.id) : page.host.alarms.pauseTimer(card.timer.id) }
                Glass.SymbolButton { systemReducedMotion: page.still; glyph: "\ue5cd"; size: 18; tip: Strings.tr("Cancel"); onClicked: page.host.alarms.cancelTimer(card.timer.id) }
            }
        }
    }
    RowLayout {
        Layout.fillWidth: true
        Layout.bottomMargin: -6
        spacing: 0
        Repeater {
            model: [Strings.tr("Hours"), Strings.tr("Minutes"), Strings.tr("Seconds")]
            Glass.PanelText { required property string modelData; theme: page.theme; Layout.fillWidth: true; Layout.preferredWidth: 1; horizontalAlignment: Text.AlignHCenter; text: modelData; size: 11; rank: 2 }
        }
    }
    TimeWheels {
        TimeWheel { id: hours; theme: page.theme; reducedMotion: page.still; model: 24; name: Strings.tr("Hours"); onAccepted: page.start() }
        TimeWheel { id: minutes; objectName: "timerMinutes"; theme: page.theme; reducedMotion: page.still; model: 60; name: Strings.tr("Minutes"); onAccepted: page.start() }
        TimeWheel { id: rest; theme: page.theme; reducedMotion: page.still; model: 60; name: Strings.tr("Seconds"); onAccepted: page.start() }
    }
    // These start at once
    RowLayout {
        Layout.fillWidth: true
        spacing: 6
        Repeater {
            model: [5, 10, 25]
            Glass.GlassAction {
                required property int modelData
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: 30
                leftPadding: 0; rightPadding: 0
                systemReducedMotion: page.still
                font.pixelSize: 12
                text: Strings.tr("%1 min").arg(modelData)
                Accessible.name: `${Strings.tr("Start")} ${text}`
                onClicked: page.host.alarms.runTimer(modelData*60, "")
            }
        }
    }
    GlassLine { id: name; Layout.fillWidth: true; theme: page.theme; placeholderText: Strings.tr("Name"); onAccepted: page.start() }
    Glass.GlassAction { Layout.fillWidth: true; systemReducedMotion: page.still; primary: true; enabled: page.seconds > 0; text: Strings.tr("Start"); onClicked: page.start() }
}
