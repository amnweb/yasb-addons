pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Yasb
import Yasb.Common
import "agenda.js" as Cal

Controls.PanePage {
    id: editor

    readonly property var settings: agenda.settings
    required property Item popupSurface
    property alias titleField: titleField
    property alias locationField: locationField
    property alias notesField: notesField
    property alias repeatMenu: repeatMenu
    property alias remindMenu: remindMenu

    property string editUid: ""
    property string editDay: ""
    property string editEndDay: ""
    property int editStartMinute: 0
    property int editEndMinute: 0
    property bool editAllDay: false
    property string editRepeat: ""
    property int editRemind: -1
    property int editColor: 0
    property string pickTarget: "start"
    property string timeTarget: ""

    readonly property var timeSlots: Array.from({ length: 96 }, (_, i) => i * 15)

    readonly property var repeatOptions: [
        { text: qsTr("Never"), value: "" },
        { text: qsTr("Every day"), value: "daily" },
        { text: qsTr("Every weekday"), value: "weekdays" },
        { text: qsTr("Every week"), value: "weekly" },
        { text: qsTr("Every 2 weeks"), value: "biweekly" },
        { text: qsTr("Every month"), value: "monthly" },
        { text: qsTr("Every year"), value: "yearly" }
    ]
    readonly property var reminderOptions: [
        { text: qsTr("None"), value: -1 },
        { text: qsTr("At start"), value: 0 },
        { text: qsTr("5 min before"), value: 5 },
        { text: qsTr("10 min before"), value: 10 },
        { text: qsTr("15 min before"), value: 15 },
        { text: qsTr("30 min before"), value: 30 },
        { text: qsTr("1 hour before"), value: 60 },
        { text: qsTr("1 day before"), value: 1440 }
    ]

    name: "edit"

    function closeMenus() {
        repeatMenu.close()
        remindMenu.close()
        timePicker.close()
    }

    function load(uid: string) {
        const e = uid !== "" ? AgendaStore.event(uid) : null
        editUid = e ? uid : ""
        if (e) {
            const range = Cal.editorRange(e)
            editDay = range.startDay
            editEndDay = range.endDay
            editStartMinute = range.startMinute
            editEndMinute = range.endMinute
            editAllDay = e.allDay
            titleField.text = e.title
            locationField.text = e.location
            notesField.text = e.notes
            editRepeat = Cal.repeatOf(e.rule)
            editRemind = e.remind
            editColor = e.color
        } else {
            const start = agenda.selectedDay === AgendaStore.today ? Math.min(23, new Date().getHours() + 1) * 60 : 9 * 60
            editDay = agenda.selectedDay
            editEndDay = Cal.shiftKey(agenda.selectedDay, Math.floor((start + 60) / 1440))
            editStartMinute = start
            editEndMinute = (start + 60) % 1440
            editAllDay = false
            titleField.text = ""
            locationField.text = ""
            notesField.text = ""
            editRepeat = ""
            editRemind = agenda.settings.defaultReminder
            editColor = 0
        }
        pickTarget = "start"
    }

    function focusTitle() {
        titleField.forceActiveFocus()
        titleField.cursorPosition = 0
    }

    function save() {
        if (AgendaStore.readFailed)
            return
        const title = titleField.text.replace(/\s+/g, " ").trim()
        if (title === "") {
            titleField.forceActiveFocus()
            return
        }
        const range = Cal.storedRange(editDay, editEndDay, editAllDay, editStartMinute, editEndMinute)
        AgendaStore.saveEvent({
            uid: editUid, title: title, location: locationField.text.trim(), notes: notesField.text.trim(),
            allDay: editAllDay, date: range.date, startMinute: range.startMinute, endMinute: range.endMinute,
            days: range.days, repeat: editRepeat, remind: editRemind, color: editColor
        })
        agenda.view = "agenda"
        agenda.selectDay(range.date)
    }

    function pickDay(key: string) {
        const range = Cal.pickDay({ startDay: editDay, endDay: editEndDay }, pickTarget, key)
        editDay = range.startDay
        editEndDay = range.endDay
        pickTarget = pickTarget === "start" ? "end" : "start"
    }

    function openTimePicker(target: string, button: Item) {
        if (timePicker.visible && timeTarget === target) {
            timePicker.close()
            return
        }
        agenda.closeMenus()
        timeTarget = target
        placeDropdown(timePicker, button)
        timePicker.open()
        const minute = target === "start" ? editStartMinute : editEndMinute
        timeList.positionViewAtIndex(Math.min(95, Math.round(minute / 15)), ListView.Center)
    }

    function pickTime(minute: int) {
        if (timeTarget === "start") {
            const total = Cal.daysBetween(editDay, editEndDay) * 1440 + editEndMinute + minute - editStartMinute
            editStartMinute = minute
            editEndMinute = ((total % 1440) + 1440) % 1440
            editEndDay = Cal.shiftKey(editDay, Math.max(0, Math.floor(total / 1440)))
        } else {
            editEndMinute = minute
            if (editEndDay === editDay && minute <= editStartMinute)
                editEndDay = Cal.shiftKey(editDay, 1)
            else if (Cal.daysBetween(editDay, editEndDay) === 1 && minute > editStartMinute)
                editEndDay = editDay
        }
        timePicker.close()
    }

    function lengthWith(minute: int): int {
        let total = Cal.daysBetween(editDay, editEndDay) * 1440 + minute - editStartMinute
        if (editEndDay === editDay && minute <= editStartMinute)
            total += 1440
        return total
    }

    function placeDropdown(dropdown: Popup, button: Item) {
        const corner = button.mapToItem(editor.popupSurface, 0, 0)
        const width = dropdown.width
        const height = dropdown.height
        dropdown.x = Math.max(8, Math.min(corner.x, editor.popupSurface.width - width - 8))
        const below = corner.y + button.height + 4
        dropdown.y = below + height <= editor.popupSurface.height - 8 ? below : Math.max(8, corner.y - height - 4)
    }

    function optionText(options: var, value: var): string {
        const found = options.find(o => o.value === value)
        return found ? found.text : qsTr("Custom")
    }

    function timeText(minutes: int): string {
        return agenda.calLocale.toString(new Date(2000, 0, 1, 0, minutes), agenda.settings.timeFormat)
    }

    component Dropdown: Popup {
        popupType: Popup.Item
        parent: editor.popupSurface
        leftPadding: 6
        rightPadding: 6
        topPadding: 6
        bottomPadding: 6
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

        enter: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: editor.settings.animationDuration * 0.7; easing.type: Easing.OutCubic }
            NumberAnimation { property: "scale"; from: 0.94; to: 1; duration: editor.settings.animationDuration; easing.type: Easing.OutCubic }
        }
        exit: Transition {
            NumberAnimation { property: "opacity"; to: 0; duration: editor.settings.animationDuration * 0.5 }
        }

        background: Rectangle {
            radius: editor.settings.menuRadius
            color: editor.settings.menuColor
            border.color: editor.settings.menuBorderColor
        }
    }

    component EditorRow: Item {
        id: editorRow

        property string glyph
        property string label
        property bool line: true

        width: parent.width
        height: 40

        Controls.Glyph {
            agenda: editor.agenda
            x: 16
            anchors.verticalCenter: parent.verticalCenter
            width: 16
            horizontalAlignment: Text.AlignHCenter
            visible: editorRow.glyph !== ""
            text: editorRow.glyph
        }

        Controls.BodyText {
            agenda: editor.agenda
            x: 44
            anchors.verticalCenter: parent.verticalCenter
            visible: editorRow.label !== ""
            text: editorRow.label
        }

        Controls.Divider {
            agenda: editor.agenda
            x: 44
            anchors.bottom: parent.bottom
            width: parent.width - 44 - 16
            visible: editorRow.line
        }
    }

    Controls.PaneHeader {
        agenda: editor.agenda
        title: editor.editUid === "" ? qsTr("New event") : qsTr("Edit event")

        Controls.IconButton {
            agenda: editor.agenda
            visible: editor.editUid !== ""
            glyph: editor.settings.icons.remove
            glyphColor: editor.settings.errorColor
            tip: qsTr("Delete event")
            Accessible.name: tip
            onClicked: editor.agenda.deleteEvent(editor.editUid)
        }
    }

    Controls.TextBox {
        id: titleField

        agenda: editor.agenda
        x: 16
        y: 61
        width: parent.width - 32
        height: 36
        placeholderText: qsTr("Add a title")
        font: editor.settings.popupFont
        Accessible.name: qsTr("Title")
        onAccepted: editor.save()
    }

    Column {
        id: editorRows

        y: 105
        width: parent.width

        EditorRow {
            glyph: editor.settings.icons.time
            label: qsTr("All day")

            Controls.Toggle {
                anchors.right: parent.right
                anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                checked: editor.editAllDay
                Accessible.name: qsTr("All day")
                onToggled: {
                    editor.editAllDay = checked
                    checked = Qt.binding(() => editor.editAllDay)
                }
            }
        }

        EditorRow {
            label: qsTr("Starts")

            Row {
                anchors.right: parent.right
                anchors.rightMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                Controls.Pill {
                    agenda: editor.agenda
                    glyph: editor.settings.icons.calendar
                    text: editor.agenda.dateText(editor.editDay)
                    active: editor.pickTarget === "start"
                    Accessible.name: qsTr("Start date: %1, pick it in the calendar").arg(text)
                    onClicked: editor.pickTarget = "start"
                }

                Controls.Pill {
                    id: startTimeButton

                    agenda: editor.agenda
                    width: 60
                    visible: !editor.editAllDay
                    text: editor.timeText(editor.editStartMinute)
                    active: timePicker.visible && editor.timeTarget === "start"
                    Accessible.name: qsTr("Start time: %1").arg(text)
                    onClicked: editor.openTimePicker("start", startTimeButton)
                }
            }
        }

        EditorRow {
            label: qsTr("Ends")

            Row {
                anchors.right: parent.right
                anchors.rightMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                Controls.Pill {
                    agenda: editor.agenda
                    glyph: editor.settings.icons.calendar
                    text: editor.agenda.dateText(editor.editEndDay)
                    active: editor.pickTarget === "end"
                    Accessible.name: qsTr("End date: %1, pick it in the calendar").arg(text)
                    onClicked: editor.pickTarget = "end"
                }

                Controls.Pill {
                    id: endTimeButton

                    agenda: editor.agenda
                    width: 60
                    visible: !editor.editAllDay
                    text: editor.timeText(editor.editEndMinute)
                    active: timePicker.visible && editor.timeTarget === "end"
                    Accessible.name: qsTr("End time: %1").arg(text)
                    onClicked: editor.openTimePicker("end", endTimeButton)
                }
            }
        }

        EditorRow {
            glyph: editor.settings.icons.repeat
            label: qsTr("Repeat")

            Controls.ValueButton {
                id: repeatButton

                agenda: editor.agenda
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                text: editor.optionText(editor.repeatOptions, editor.editRepeat)
                Accessible.name: qsTr("Repeat: %1").arg(text)
                onClicked: editor.agenda.toggleMenu(repeatMenu, repeatButton)
            }
        }

        EditorRow {
            glyph: editor.settings.icons.reminder
            label: qsTr("Reminder")

            Controls.ValueButton {
                id: remindButton

                agenda: editor.agenda
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                text: editor.optionText(editor.reminderOptions, editor.editRemind)
                Accessible.name: qsTr("Reminder: %1").arg(text)
                onClicked: editor.agenda.toggleMenu(remindMenu, remindButton)
            }
        }

        EditorRow {
            glyph: editor.settings.icons.color
            label: qsTr("Colour")

            Row {
                anchors.right: parent.right
                anchors.rightMargin: 18
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                Repeater {
                    model: editor.settings.eventColors

                    delegate: Rectangle {
                        id: swatch

                        required property color modelData
                        required property int index
                        readonly property bool chosen: editor.editColor === index

                        width: 18
                        height: 18
                        radius: 9
                        color: modelData
                        scale: chosen ? 1.15 : swatchArea.containsMouse ? 1.08 : 1
                        Accessible.role: Accessible.Button
                        Accessible.name: qsTr("Colour %1").arg(index + 1)
                        Accessible.onPressAction: editor.editColor = index

                        Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }

                        Controls.Glyph {
                            agenda: editor.agenda
                            anchors.centerIn: parent
                            text: editor.settings.icons.check
                            size: 9
                            color: editor.settings.accentTextColor
                            opacity: swatch.chosen ? 1 : 0

                            Behavior on opacity { NumberAnimation { duration: 120 } }
                        }

                        MouseArea {
                            id: swatchArea

                            anchors.fill: parent
                            anchors.margins: -3
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: editor.editColor = swatch.index
                        }
                    }
                }
            }
        }

        EditorRow {
            glyph: editor.settings.icons.location
            line: false

            Controls.TextBox {
                id: locationField

                agenda: editor.agenda
                x: 44
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 44 - 16
                placeholderText: qsTr("Add a place or a meeting link")
                Accessible.name: qsTr("Place")
                onAccepted: editor.save()
            }
        }

        EditorRow {
            glyph: editor.settings.icons.notes
            line: false

            Controls.TextBox {
                id: notesField

                agenda: editor.agenda
                x: 44
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 44 - 16
                placeholderText: qsTr("Add notes")
                Accessible.name: qsTr("Notes")
                onAccepted: editor.save()
            }
        }
    }

    Controls.PaneFooter {
        agenda: editor.agenda
        y: parent.height - height
        height: 48

        Controls.SmallText {
            agenda: editor.agenda
            x: 16
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 16 - editorButtons.width - 24
            text: AgendaStore.readFailed ? qsTr("Can't save: data file damaged") : qsTr("Pick the days on the calendar")
            color: AgendaStore.readFailed ? editor.settings.errorColor : editor.settings.popupTertiaryTextColor
        }

        Row {
            id: editorButtons

            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Controls.Pill {
                agenda: editor.agenda
                text: qsTr("Cancel")
                onClicked: editor.agenda.view = "agenda"
            }

            Controls.Pill {
                agenda: editor.agenda
                width: Math.max(implicitWidth, 72)
                strong: true
                text: qsTr("Save")
                enabled: titleField.text.trim() !== "" && !AgendaStore.readFailed
                onClicked: editor.save()
            }
        }
    }

    Dropdown {
        id: timePicker

        width: 156
        height: 248
        onClosed: editor.timeTarget = ""

        contentItem: ListView {
            id: timeList

            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: editor.timeSlots
            ScrollBar.vertical: ScrollBar {}

            delegate: AbstractButton {
                id: slot

                required property int modelData
                readonly property int current: editor.timeTarget === "start" ? editor.editStartMinute : editor.editEndMinute
                readonly property bool chosen: Math.round(current / 15) * 15 === modelData

                width: ListView.view.width
                height: 30
                hoverEnabled: true
                onClicked: editor.pickTime(modelData)

                background: Rectangle {
                    radius: 4
                    color: slot.chosen ? Qt.alpha(editor.settings.accentColor, 0.22)
                        : slot.hovered ? editor.settings.popupHoverColor : "transparent"
                }

                contentItem: Item {
                    Text {
                        x: 10
                        anchors.verticalCenter: parent.verticalCenter
                        text: editor.timeText(slot.modelData)
                        textFormat: Text.PlainText
                        color: editor.settings.popupTextColor
                        font: slot.chosen ? editor.settings.strongFont : editor.settings.popupFont
                    }

                    Controls.SmallText {
                        agenda: editor.agenda
                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        visible: editor.timeTarget === "end"
                        text: editor.agenda.durationText(editor.lengthWith(slot.modelData))
                    }
                }
            }
        }
    }

    Controls.ChoiceMenu {
        id: repeatMenu

        agenda: editor.agenda
        options: editor.repeatOptions
        value: editor.editRepeat
        onPicked: choice => editor.editRepeat = choice
    }

    Controls.ChoiceMenu {
        id: remindMenu

        agenda: editor.agenda
        options: editor.reminderOptions
        value: editor.editRemind
        onPicked: choice => editor.editRemind = choice
    }
}
