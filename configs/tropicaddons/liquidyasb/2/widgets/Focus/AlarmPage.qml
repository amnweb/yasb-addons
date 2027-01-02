pragma ComponentBehavior: Bound

import "../_optical/LiquidStrings.js" as Strings
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../_optical" as Glass

// The alarms, and the page to set one
ColumnLayout {
    id: page
    // The widget, which has the alarm clock of YASB
    required property Item host
    readonly property var theme: host.theme
    readonly property bool still: host.reducedMotion
    readonly property int count: host.alarms.alarms.length
    property bool editing: false
    // 0 is a new one
    property int editId: 0
    property var days: []
    readonly property int hour: host.twelveHours ? hours.value % 12 + half.currentIndex*12 : hours.value
    spacing: 8

    function edit(id: int) {
        const alarm = host.alarms.alarms.find(item => item.id === id)
        const next = (new Date().getHours()+1) % 24, at = alarm ? alarm.hour : next
        editId = alarm ? id : 0
        days = alarm ? Array.from(alarm.days) : []
        name.text = alarm ? alarm.name : ""
        hours.show(host.twelveHours ? at % 12 || 12 : at)
        minutes.show(alarm ? alarm.minute : 0)
        half.show(at < 12 ? 0 : 1)
        editing = true
        hours.forceActiveFocus()
    }
    function save() {
        host.alarms.saveAlarm(editId, hour, minutes.value, days, name.text.trim())
        editing = false
    }

    ListView {
        id: list
        Layout.fillWidth: true
        Layout.preferredHeight: implicitHeight
        implicitHeight: Math.min(4.5, count)*58 - (count > 0 && count < 5 ? 4 : 0)
        visible: !page.editing && count > 0
        clip: true
        interactive: count > 4
        boundsBehavior: Flickable.StopAtBounds
        spacing: 4
        model: page.count
        delegate: Glass.GlassAction {
            id: card
            required property int index
            readonly property var alarm: page.host.alarms.alarms[index] ?? ({ id: 0, hour: 0, minute: 0, days: [], name: "", on: false })
            readonly property string time: page.host.timeText(new Date(2000, 0, 1, alarm.hour, alarm.minute))
            // Day by day, "Today" and "Tomorrow" change their meaning
            readonly property string note: page.host.today ? page.host.alarmText(alarm) : ""
            width: ListView.view?.width ?? 0
            height: 54
            opticalCornerRadius: 15
            systemReducedMotion: page.still
            leftPadding: 14; rightPadding: 14
            Accessible.name: Strings.tr("Change %1 %2").arg(time).arg(note)
            onClicked: page.edit(alarm.id)
            contentItem: Item {
                Column {
                    anchors.left: parent.left
                    anchors.right: onOff.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    Glass.PanelText { theme: page.theme; width: parent.width; text: card.time; size: 20; font.weight: Font.DemiBold; font.features: ({ "tnum": 1 }); rank: card.alarm.on ? 0 : 2 }
                    Glass.PanelText { theme: page.theme; width: parent.width; text: card.note; size: 11; rank: card.alarm.on ? 1 : 2 }
                }
                Switch {
                    id: onOff
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    leftPadding: 0; rightPadding: 0
                    width: indicator.width
                    checked: card.alarm.on
                    Accessible.name: card.time
                    onToggled: { page.host.alarms.turnAlarm(card.alarm.id, checked); checked = Qt.binding(() => card.alarm.on) }
                }
            }
        }
    }
    // Without an alarm there is only this, large and in the middle of the page
    Glass.GlassAction {
        id: add
        readonly property bool alone: page.count === 0
        visible: !page.editing
        Layout.fillWidth: true
        implicitHeight: alone ? 116 : 40
        opticalCornerRadius: alone ? 20 : 20
        systemReducedMotion: page.still
        primary: !alone
        Accessible.name: Strings.tr("Add alarm")
        onClicked: page.edit(0)
        contentItem: Item {
            Grid {
                anchors.centerIn: parent
                columns: add.alone ? 1 : 2
                spacing: add.alone ? 8 : 7
                horizontalItemAlignment: Grid.AlignHCenter
                verticalItemAlignment: Grid.AlignVCenter
                Glass.Symbol { text: "\ue856"; size: add.alone ? 34 : 19; color: add.alone ? page.host.alarmInk : page.theme.colors.text }
                Glass.PanelText { theme: page.theme; text: Strings.tr("Add alarm"); size: add.alone ? 14 : 13; font.weight: add.alone ? Font.DemiBold : Font.Normal }
            }
        }
    }

    // YASB rings them itself: it asks Windows for nothing that would wake the PC, and one that is over a minute late is left out
    Glass.PanelText {
        objectName: "alarmNote"
        visible: !page.editing
        theme: page.theme
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        text: Strings.tr("Silent while YASB is closed or the PC sleeps")
        size: 11; rank: 2
    }

    // One alarm
    TimeWheels {
        visible: page.editing
        TimeWheel { id: hours; objectName: "alarmHours"; theme: page.theme; reducedMotion: page.still; model: page.host.twelveHours ? 12 : 24; first: page.host.twelveHours ? 1 : 0; name: Strings.tr("Hour"); onAccepted: page.save() }
        Glass.PanelText { theme: page.theme; text: ":"; size: 22; rank: 1; Layout.bottomMargin: 3 }
        TimeWheel { id: minutes; objectName: "alarmMinutes"; theme: page.theme; reducedMotion: page.still; model: 60; name: Strings.tr("Minute"); onAccepted: page.save() }
        TimeWheel { id: half; visible: page.host.twelveHours; theme: page.theme; reducedMotion: page.still; model: 2; words: ["AM", "PM"]; name: "AM/PM"; onAccepted: page.save() }
    }
    RowLayout {
        visible: page.editing
        Layout.fillWidth: true
        Layout.topMargin: 4
        Layout.bottomMargin: 2
        // Seven of 30 and six gaps are the width of the page
        spacing: 8
        Repeater {
            model: page.host.dayShort
            Item {
                id: dayPlace
                required property string modelData
                required property int index
                implicitWidth: 30
                implicitHeight: 30
                Glass.GlassAction {
                    readonly property bool on: page.days.includes(dayPlace.index)
                    anchors.fill: parent
                    leftPadding: 0; rightPadding: 0
                    systemReducedMotion: page.still
                    checked: on
                    selectedFill: page.host.alarmInk
                    textColor: on ? "#1c1408" : page.theme.colors.textSecondary
                    font.pixelSize: 11
                    font.weight: on ? Font.DemiBold : Font.Normal
                    text: dayPlace.modelData
                    Accessible.role: Accessible.CheckBox
                    Accessible.checked: on
                    Accessible.name: page.host.dayNames[dayPlace.index]
                    onClicked: page.days = on ? page.days.filter(day => day !== dayPlace.index) : page.days.concat([dayPlace.index]).sort()
                }
            }
        }
    }
    Glass.PanelText {
        visible: page.editing
        theme: page.theme
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        size: 12; rank: 1
        text: page.days.length > 0 ? page.host.daysText(page.days) : page.host.onceIsToday(page.hour, minutes.value) ? Strings.tr("Once, today") : Strings.tr("Once, tomorrow")
    }
    RowLayout {
        visible: page.editing
        Layout.fillWidth: true
        spacing: 6
        GlassLine { id: name; Layout.fillWidth: true; theme: page.theme; placeholderText: Strings.tr("Name"); onAccepted: page.save() }
        Glass.SymbolButton { systemReducedMotion: page.still; visible: page.editId > 0; implicitWidth: 36; implicitHeight: 36; size: 19; quiet: false; glyph: "\ue872"; tip: Strings.tr("Delete the alarm"); onClicked: { page.host.alarms.removeAlarm(page.editId); page.editing = false } }
    }
    RowLayout {
        visible: page.editing
        Layout.fillWidth: true
        spacing: 6
        Glass.GlassAction { Layout.fillWidth: true; Layout.preferredWidth: 1; systemReducedMotion: page.still; text: Strings.tr("Cancel"); onClicked: page.editing = false }
        Glass.GlassAction { Layout.fillWidth: true; Layout.preferredWidth: 1; systemReducedMotion: page.still; primary: true; text: Strings.tr("Save"); onClicked: page.save() }
    }
}
