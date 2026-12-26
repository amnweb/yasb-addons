pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Themes
import "../FrameWelcome"
import "agenda.js" as Cal

// The time stacked for a vertical bar: hours, minutes and AM/PM, with a dot when an event is about to start. Its
// calendar shows in the bar's shared panel with an agenda: a click on a day lists its holidays and events, + adds
// one (with a time or all day, repeating, with a reminder and a colour), a click on your own event edits it. The
// calendars button adds Google's or any calendar from its iCal link, read-only, and imports or exports .ics files.
// Events and calendars are kept by AgendaStore, in the theme's data folder. The alarm button lists YASB's alarms and
// timers: add an alarm for some days or once, turn one off or delete it, start a timer, pause or cancel it.
Item {
    id: clock

    required property BarBase bar
    readonly property Theme theme: bar.theme

    // 24-hour time, or hours, minutes and AM/PM; follows Windows' short time format unless set here
    property bool use24Hour: ThemeSettings.use24Hour
    // How long before an event the clock shows its dot, in minutes
    property int soonMinutes: 15
    property color textColor: theme.colors.text
    property color secondaryColor: theme.colors.textSecondary
    property color tertiaryColor: theme.colors.textTertiary
    property color accentColor: theme.colors.accent
    property color textOnAccentColor: theme.colors.textOnAccent
    property color hoverColor: theme.colors.hover
    property color fieldColor: Qt.alpha(theme.colors.text, 0.07)
    property color criticalColor: theme.colors.critical
    // An event's colour by its number, as the agenda addon numbers them
    readonly property list<color> eventColors: [accentColor,
        theme.dark ? Qt.hsla(0.347, 0.6, 0.48, 1) : Qt.hsla(0.361, 0.75, 0.28, 1),
        theme.dark ? Qt.hsla(0.139, 0.95, 0.55, 1) : Qt.hsla(0.125, 1.0, 0.45, 1),
        theme.dark ? Qt.hsla(0.006, 0.85, 0.56, 1) : Qt.hsla(0.0, 0.78, 0.44, 1),
        theme.colors.textSecondary,
        theme.dark ? Qt.hsla(0.744, 0.8, 0.66, 1) : Qt.hsla(0.744, 0.65, 0.45, 1),
        theme.dark ? Qt.hsla(0.894, 0.95, 0.78, 1) : Qt.hsla(0.894, 0.8, 0.66, 1)]
    readonly property string timeFormat: use24Hour ? "HH:mm" : "h:mm AP"
    property font timeFont
    timeFont.family: theme.bar.font.family
    timeFont.pixelSize: 13
    timeFont.weight: 600
    property font popupFont
    popupFont.family: theme.popup.font.family
    popupFont.pixelSize: 12
    property int dayWidth: 38

    property date now: new Date()
    property int shownMonth: now.getMonth()
    property int shownYear: now.getFullYear()
    // The day the agenda lists, as agenda.js keys days: "2026-12-10"
    property string selectedDay: Cal.dayKey(now.getTime())
    // day, editor, calendars or alarms
    property string view: "day"
    // The alarm being added: the days it rings, 0 Monday to 6 Sunday, none for once
    property var alarmDays: []
    // The event being edited: { uid ("" for a new one), date, title, location, notes, allDay, startMinute, endMinute,
    // days, repeat, remind, color, recurring, occurrenceDay }
    property var draft: null
    property string message: ""
    // The panel takes the keyboard and stays open while something is typed or a file is picked
    readonly property bool takesFocus: view !== "day"
    readonly property bool keepOpen: view !== "day" || filePicker.visible

    readonly property var soon: {
        const next = AgendaStore.next
        return next && next.start - now.getTime() <= soonMinutes * 60000 ? next : null
    }
    readonly property var dayEvents: {
        AgendaStore.revision
        const start = Cal.fromKey(selectedDay).getTime()
        return AgendaStore.occurrences(start, Cal.addDays(start, 1))
    }
    // The colour of each day's first event, by day, over the six weeks the month's grid shows
    readonly property var busyDays: {
        AgendaStore.revision
        const first = new Date(shownYear, shownMonth, 1).getTime()
        const days = {}
        for (const o of AgendaStore.occurrences(Cal.addDays(first, -7), Cal.addDays(first, 42))) {
            const key = Cal.dayKey(o.start)
            if (days[key] === undefined)
                days[key] = o.color
        }
        return days
    }

    readonly property var repeatOptions: [
        { id: "", name: qsTr("Never") }, { id: "daily", name: qsTr("Daily") }, { id: "weekdays", name: qsTr("Weekdays") },
        { id: "weekly", name: qsTr("Weekly") }, { id: "biweekly", name: qsTr("Every 2 weeks") },
        { id: "monthly", name: qsTr("Monthly") }, { id: "yearly", name: qsTr("Yearly") }
    ]
    readonly property var reminderOptions: [
        { id: -1, name: qsTr("None") }, { id: 0, name: qsTr("At start") }, { id: 5, name: qsTr("5 min") },
        { id: 15, name: qsTr("15 min") }, { id: 30, name: qsTr("30 min") }, { id: 60, name: qsTr("1 hour") },
        { id: 1440, name: qsTr("1 day") }
    ]

    // "1:05:00", "5:00" or "0:42"
    function durationText(seconds: int): string {
        const pad = n => String(n).padStart(2, "0")
        const h = Math.floor(seconds / 3600), m = Math.floor(seconds / 60) % 60, s = seconds % 60
        return h > 0 ? `${h}:${pad(m)}:${pad(s)}` : `${m}:${pad(s)}`
    }

    // An alarm's days: Once, Every day, Weekdays, or their short names
    function daysText(days: var): string {
        const sorted = Array.from(days).sort()
        if (sorted.length === 0)
            return qsTr("Once")
        if (sorted.length === 7)
            return qsTr("Every day")
        if (sorted.join() === "0,1,2,3,4")
            return qsTr("Weekdays")
        return sorted.map(day => shortDay(day)).join(" ")
    }

    // YASB numbers days from Monday (0), Qt's locale from Sunday (0)
    function shortDay(day: int): string {
        return Qt.locale().dayName((day + 1) % 7, Locale.ShortFormat)
    }

    // A timer's seconds left, running or paused
    function timeLeft(timer: var): int {
        return timer.endsAt > 0 ? Math.max(0, Math.ceil((timer.endsAt - alarmClock.now) / 1000)) : timer.paused
    }

    function addAlarm(timeText: string, name: string): bool {
        const minute = parseTime(timeText)
        if (minute < 0) {
            message = qsTr("Write the time like 7:30 or 19:00")
            return false
        }
        alarmClock.saveAlarm(0, Math.floor(minute / 60), minute % 60, alarmDays, name.trim())
        alarmDays = []
        message = ""
        return true
    }

    function refresh() {
        now = new Date()
        tick.interval = 60000 - now.getSeconds() * 1000 - now.getMilliseconds()
        tick.restart()
    }

    function showMonth(offset: int) {
        const shown = new Date(shownYear, shownMonth + offset, 1)
        shownMonth = shown.getMonth()
        shownYear = shown.getFullYear()
    }

    function colorOf(index: int): color {
        return eventColors[Math.max(0, index) % eventColors.length]
    }

    function minuteText(minute: int): string {
        return Qt.formatTime(new Date(2000, 0, 1, 0, minute), timeFormat)
    }

    function dayText(key: string): string {
        return key === Cal.dayKey(now.getTime()) ? qsTr("Today") : Qt.formatDate(Cal.fromKey(key), "ddd, MMM d")
    }

    // Minutes from midnight of "9:30", "14:00", "930", "9", "9:30 pm" or "9pm"; -1 for anything else
    function parseTime(text: string): int {
        const m = /^\s*(\d{1,2})(?:[:.h]?(\d{2}))?\s*(?:([ap])\.?m?\.?)?\s*$/i.exec(text)
        if (!m)
            return -1
        let hours = Number(m[1])
        const minutes = Number(m[2] ?? 0)
        if (m[3]) {
            if (hours < 1 || hours > 12)
                return -1
            hours = hours % 12 + (m[3].toLowerCase() === "p" ? 12 : 0)
        }
        return hours > 23 || minutes > 59 ? -1 : hours * 60 + minutes
    }

    function openEditor(occurrence: var) {
        const e = occurrence ? AgendaStore.event(occurrence.uid) : null
        const hour = Math.min(22, now.getHours() + 1) * 60
        draft = e ? {
            uid: e.uid, date: e.date, title: e.title, location: e.location, notes: e.notes, allDay: e.allDay,
            startMinute: e.startMinute, endMinute: e.endMinute, days: e.days || 1, repeat: Cal.repeatOf(e.rule),
            remind: e.remind, color: e.color, recurring: !!e.rule, occurrenceDay: Cal.dayKey(occurrence.start)
        } : {
            uid: "", date: selectedDay, title: "", location: "", notes: "", allDay: false, startMinute: hour,
            endMinute: hour + 60, days: 1, repeat: "", remind: 15, color: 0, recurring: false, occurrenceDay: ""
        }
        message = ""
        view = "editor"
    }

    function change(key: string, value: var) {
        const next = Object.assign({}, draft)
        next[key] = value
        draft = next
    }

    function saveDraft(title: string, location: string, notes: string, startText: string, endText: string) {
        const start = parseTime(startText), end = parseTime(endText)
        if (!draft.allDay && (start < 0 || end < 0)) {
            message = qsTr("Write the times like 9:30 or 14:00")
            return
        }
        AgendaStore.saveEvent({
            uid: draft.uid, title: title.trim() || qsTr("(No title)"), location: location.trim(), notes: notes.trim(),
            allDay: draft.allDay, date: draft.date, startMinute: start,
            // An end before the start is the next day's
            endMinute: end <= start ? end + 1440 : end, days: draft.days, repeat: draft.repeat, remind: draft.remind,
            color: draft.color
        })
        message = AgendaStore.readFailed ? AgendaStore.readFailedMessage : ""
        if (message === "")
            view = "day"
    }

    Component.onCompleted: {
        refresh()
        AgendaStore.start()
    }

    // YASB keeps the alarms and timers and plays the sound; the theme adds a toast saying what rings
    AlarmClock {
        id: alarmClock

        onRingingChanged: {
            if (ringing)
                Notifier.toast(ringing.kind === "alarm" ? qsTr("Alarm") : qsTr("Timer"), ringing.name
                    || (ringing.kind === "alarm" ? Qt.formatTime(new Date(ringing.at), clock.timeFormat) : clock.durationText(ringing.duration)))
        }
    }

    Binding {
        target: AgendaStore
        property: "timeFormat"
        value: clock.timeFormat
    }

    FileDialog {
        id: filePicker

        title: qsTr("A calendar file to import")
        nameFilters: [qsTr("Calendars (*.ics)")]
        onAccepted: {
            const result = AgendaStore.importFile(decodeURIComponent(selectedFile.toString().replace(/^file:\/\/\//, "")))
            clock.message = result.error !== "" ? result.error : qsTr("%n event(s) imported", "", result.count)
        }
    }

    component Glyph: Text {
        id: glyph

        property string label
        signal clicked

        color: enabled ? clock.secondaryColor : clock.tertiaryColor
        font.family: clock.theme.popup.iconFont.family
        font.pixelSize: 16
        leftPadding: 6
        rightPadding: 6
        topPadding: 4
        bottomPadding: 4
        Accessible.role: Accessible.Button
        Accessible.name: label
        ToolTip.visible: label !== "" && glyphHover.hovered
        ToolTip.text: label
        ToolTip.delay: 500

        HoverHandler {
            id: glyphHover

            cursorShape: Qt.PointingHandCursor
        }
        TapHandler {
            onTapped: glyph.clicked()
        }
    }

    component Caption: Text {
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: clock.secondaryColor
        font.family: clock.popupFont.family
        font.pixelSize: 11
    }

    // A rounded choice, filled while picked
    component Chip: Rectangle {
        id: chip

        property string text
        property bool picked
        signal clicked

        implicitWidth: chipText.implicitWidth + 18
        implicitHeight: 24
        radius: 12
        color: picked ? clock.accentColor : chipHover.hovered ? clock.hoverColor : clock.fieldColor
        Accessible.role: Accessible.RadioButton
        Accessible.name: text
        Accessible.checked: picked

        Text {
            id: chipText

            anchors.centerIn: parent
            text: chip.text
            color: chip.picked ? clock.textOnAccentColor : clock.textColor
            font.family: clock.popupFont.family
            font.pixelSize: 11
        }
        HoverHandler {
            id: chipHover

            cursorShape: Qt.PointingHandCursor
        }
        TapHandler {
            onTapped: chip.clicked()
        }
    }

    component Field: TextField {
        Layout.fillWidth: true
        // Fluent reads these from a style config that isn't there once the background is replaced
        leftPadding: 10
        rightPadding: 10
        topPadding: 5
        bottomPadding: 5
        topInset: 0
        bottomInset: 0
        leftInset: 0
        rightInset: 0
        placeholderTextColor: clock.tertiaryColor
        color: clock.textColor
        font.family: clock.popupFont.family
        font.pixelSize: 12
        background: Rectangle {
            radius: 8
            color: clock.fieldColor
        }
    }

    property Component popout: Component {
        ColumnLayout {
            spacing: 8

            Component.onCompleted: {
                clock.shownMonth = clock.now.getMonth()
                clock.shownYear = clock.now.getFullYear()
                clock.selectedDay = Cal.dayKey(clock.now.getTime())
                clock.view = "day"
                clock.message = ""
            }

            // What rings now, to stop or snooze
            Rectangle {
                Layout.preferredWidth: 7 * clock.dayWidth
                visible: alarmClock.ringing !== undefined && alarmClock.ringing !== null
                implicitHeight: ringRow.implicitHeight + 12
                radius: 10
                color: clock.accentColor

                RowLayout {
                    id: ringRow

                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 4
                    spacing: 6

                    Text {
                        text: alarmClock.ringing?.kind === "timer" ? "timer" : "alarm"
                        color: clock.textOnAccentColor
                        font.family: clock.theme.popup.iconFont.family
                        font.pixelSize: 16
                    }
                    Text {
                        Layout.fillWidth: true
                        text: alarmClock.ringing?.name || (alarmClock.ringing?.kind === "timer" ? qsTr("Time's up") : qsTr("Alarm"))
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: clock.textOnAccentColor
                        font.family: clock.popupFont.family
                        font.pixelSize: 12
                        font.weight: 600
                    }
                    Glyph {
                        text: "snooze"
                        color: clock.textOnAccentColor
                        label: qsTr("Snooze 5 minutes")
                        onClicked: alarmClock.snooze(5)
                    }
                    Glyph {
                        text: "stop_circle"
                        color: clock.textOnAccentColor
                        label: qsTr("Stop")
                        onClicked: alarmClock.stop()
                    }
                }
            }

            Text {
                text: Qt.locale().standaloneDayName(clock.now.getDay())
                color: clock.secondaryColor
                font.family: clock.popupFont.family
                font.pixelSize: 12
            }

            Text {
                text: Qt.formatDate(clock.now, "MMMM d, yyyy")
                color: clock.textColor
                font.family: clock.popupFont.family
                font.pixelSize: 20
                font.weight: 600
            }

            RowLayout {
                Layout.topMargin: 6

                Text {
                    Layout.fillWidth: true
                    text: `${Qt.locale().standaloneMonthName(clock.shownMonth)} ${clock.shownYear}`
                    color: clock.textColor
                    font.family: clock.popupFont.family
                    font.pixelSize: 13
                    font.weight: 600
                }

                Glyph {
                    text: "chevron_left"
                    label: qsTr("Previous month")
                    onClicked: clock.showMonth(-1)
                }
                Glyph {
                    text: "chevron_right"
                    label: qsTr("Next month")
                    onClicked: clock.showMonth(1)
                }
                Glyph {
                    text: "alarm"
                    color: clock.view === "alarms" ? clock.accentColor : clock.secondaryColor
                    label: qsTr("Alarms and timers")
                    onClicked: {
                        clock.message = ""
                        clock.view = clock.view === "alarms" ? "day" : "alarms"
                    }
                }
                Glyph {
                    text: AgendaStore.syncing ? "sync" : "calendar_month"
                    color: clock.view === "calendars" ? clock.accentColor : clock.secondaryColor
                    label: qsTr("Calendars")
                    onClicked: {
                        clock.message = ""
                        clock.view = clock.view === "calendars" ? "day" : "calendars"
                    }
                }
            }

            DayOfWeekRow {
                Layout.fillWidth: true

                delegate: Text {
                    required property string shortName

                    text: shortName
                    color: clock.tertiaryColor
                    font.family: clock.popupFont.family
                    font.pixelSize: 11
                    horizontalAlignment: Text.AlignHCenter
                }
            }

            MonthGrid {
                id: grid

                Layout.preferredWidth: 7 * clock.dayWidth
                Layout.preferredHeight: 6 * 30
                month: clock.shownMonth
                year: clock.shownYear
                Component.onCompleted: Holidays.load(year)
                onYearChanged: Holidays.load(year)

                delegate: Text {
                    id: day

                    required property var model
                    readonly property string key: Cal.dayKey(model.date.getTime())
                    readonly property bool today: model.date.toDateString() === clock.now.toDateString()
                    readonly property bool holiday: Holidays.nameOn(model.date) !== ""
                    // The day the agenda lists, or the edited event's
                    readonly property bool picked: key === (clock.view === "editor" ? clock.draft?.date : clock.selectedDay)
                    readonly property var busy: clock.busyDays[key]

                    text: model.day
                    color: today ? clock.textOnAccentColor : model.month !== grid.month ? clock.tertiaryColor
                        : holiday ? clock.accentColor : clock.textColor
                    font.family: clock.popupFont.family
                    font.pixelSize: 12
                    font.weight: today || holiday ? 600 : 400
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter

                    Rectangle {
                        anchors.centerIn: parent
                        width: 26
                        height: 26
                        radius: 13
                        color: day.today ? clock.accentColor : "transparent"
                        border.width: day.picked && !day.today ? 1 : 0
                        border.color: clock.accentColor
                        z: -1
                    }
                    // A holiday's dot, and the first event's beside it
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 1
                        spacing: 2
                        visible: day.model.month === grid.month

                        Rectangle {
                            width: 4
                            height: 4
                            radius: 2
                            color: day.today ? clock.textOnAccentColor : clock.accentColor
                            visible: day.holiday
                        }
                        Rectangle {
                            width: 4
                            height: 4
                            radius: 2
                            color: day.today ? clock.textOnAccentColor : clock.colorOf(day.busy ?? 0)
                            visible: day.busy !== undefined
                        }
                    }

                    TapHandler {
                        onTapped: {
                            if (clock.view === "editor")
                                clock.change("date", day.key)
                            else
                                clock.selectedDay = day.key
                            clock.showMonth((day.model.year - grid.year) * 12 + day.model.month - grid.month)
                        }
                    }
                }
            }

            // The picked day's holidays and events
            ColumnLayout {
                Layout.preferredWidth: 7 * clock.dayWidth
                visible: clock.view === "day"
                spacing: 4

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        Layout.fillWidth: true
                        text: clock.dayText(clock.selectedDay)
                        color: clock.textColor
                        font.family: clock.popupFont.family
                        font.pixelSize: 12
                        font.weight: 600
                    }
                    Glyph {
                        text: "add"
                        label: qsTr("New event")
                        enabled: !AgendaStore.readFailed
                        onClicked: clock.openEditor(null)
                    }
                }

                Repeater {
                    model: Holidays.inMonth(Cal.fromKey(clock.selectedDay).getFullYear(), Cal.fromKey(clock.selectedDay).getMonth())
                        .filter(holiday => holiday.day === Cal.fromKey(clock.selectedDay).getDate())

                    delegate: RowLayout {
                        id: holidayRow

                        required property var modelData

                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            text: "celebration"
                            color: clock.accentColor
                            font.family: clock.theme.popup.iconFont.family
                            font.pixelSize: 14
                        }
                        Caption {
                            Layout.fillWidth: true
                            text: holidayRow.modelData.name
                        }
                    }
                }

                Repeater {
                    model: clock.dayEvents

                    delegate: Rectangle {
                        id: eventRow

                        required property var modelData
                        property bool expanded: false
                        readonly property string calendarName: modelData.source === "" ? ""
                            : (AgendaStore.calendars.find(c => c.id === modelData.source)?.name ?? "")

                        Layout.fillWidth: true
                        implicitHeight: eventColumn.implicitHeight + 10
                        radius: 8
                        color: eventHover.hovered ? clock.hoverColor : "transparent"
                        Accessible.role: Accessible.Button
                        Accessible.name: modelData.title

                        Rectangle {
                            x: 4
                            anchors.verticalCenter: parent.verticalCenter
                            width: 3
                            height: parent.height - 10
                            radius: 2
                            color: clock.colorOf(eventRow.modelData.color)
                        }

                        ColumnLayout {
                            id: eventColumn

                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: 14
                            anchors.rightMargin: 6
                            spacing: 1

                            Text {
                                Layout.fillWidth: true
                                text: eventRow.modelData.title
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                color: clock.textColor
                                font.family: clock.popupFont.family
                                font.pixelSize: 12
                            }
                            Caption {
                                Layout.fillWidth: true
                                text: [eventRow.modelData.allDay ? qsTr("All day")
                                        : `${Qt.formatTime(new Date(eventRow.modelData.start), clock.timeFormat)} – ${Qt.formatTime(new Date(eventRow.modelData.end), clock.timeFormat)}`,
                                    eventRow.modelData.recurring ? "↻" : "", eventRow.modelData.location, eventRow.calendarName]
                                    .filter(part => part).join(" · ")
                            }
                            Caption {
                                Layout.fillWidth: true
                                visible: eventRow.expanded && (eventRow.modelData.notes ?? "") !== ""
                                text: eventRow.modelData.notes ?? ""
                                wrapMode: Text.Wrap
                                elide: Text.ElideNone
                                maximumLineCount: 8
                            }
                        }

                        HoverHandler {
                            id: eventHover

                            cursorShape: Qt.PointingHandCursor
                        }
                        // Your own events open to edit; a calendar's show their notes
                        TapHandler {
                            onTapped: {
                                if (eventRow.modelData.editable)
                                    clock.openEditor(eventRow.modelData)
                                else
                                    eventRow.expanded = !eventRow.expanded
                            }
                        }
                    }
                }

                Caption {
                    visible: clock.dayEvents.length === 0
                    text: qsTr("Nothing planned")
                    color: clock.tertiaryColor
                }
            }

            // A new or edited event, on the day picked in the calendar above
            ColumnLayout {
                id: editor

                Layout.preferredWidth: 7 * clock.dayWidth
                visible: clock.view === "editor" && clock.draft !== null
                spacing: 8

                onVisibleChanged: {
                    if (visible)
                        Qt.callLater(() => {
                            titleField.Window.window?.requestActivate()
                            titleField.forceActiveFocus()
                        })
                }

                Field {
                    id: titleField

                    text: clock.draft?.title ?? ""
                    placeholderText: qsTr("Title")
                    // Into the draft in place, so the bindings don't bring the old text back when it changes
                    onTextEdited: clock.draft.title = text
                    font.pixelSize: 13
                    Keys.onReturnPressed: saveButton.clicked()
                    Keys.onEscapePressed: clock.view = "day"
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Caption {
                        Layout.fillWidth: true
                        text: clock.dayText(clock.draft?.date ?? clock.selectedDay)
                        color: clock.textColor
                    }
                    Chip {
                        text: qsTr("All day")
                        picked: clock.draft?.allDay ?? false
                        onClicked: clock.change("allDay", !clock.draft.allDay)
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    visible: !(clock.draft?.allDay ?? false)
                    spacing: 6

                    Field {
                        id: startField

                        text: clock.minuteText(clock.draft?.startMinute ?? 0)
                        placeholderText: qsTr("Start")
                        onTextEdited: if (clock.parseTime(text) >= 0) clock.draft.startMinute = clock.parseTime(text)
                        horizontalAlignment: Text.AlignHCenter
                        Keys.onReturnPressed: saveButton.clicked()
                    }
                    Caption {
                        text: "–"
                    }
                    Field {
                        id: endField

                        text: clock.minuteText((clock.draft?.endMinute ?? 0) % 1440)
                        placeholderText: qsTr("End")
                        onTextEdited: if (clock.parseTime(text) >= 0) clock.draft.endMinute = clock.parseTime(text)
                        horizontalAlignment: Text.AlignHCenter
                        Keys.onReturnPressed: saveButton.clicked()
                    }
                }

                Caption {
                    text: qsTr("Repeat")
                }
                Flow {
                    Layout.fillWidth: true
                    spacing: 4

                    Repeater {
                        // An imported rule the editor can't make shows as Custom, and is kept while it's picked
                        model: clock.repeatOptions.concat(clock.draft?.repeat === "custom" ? [{ id: "custom", name: qsTr("Custom") }] : [])

                        delegate: Chip {
                            required property var modelData

                            text: modelData.name
                            picked: clock.draft?.repeat === modelData.id
                            onClicked: clock.change("repeat", modelData.id)
                        }
                    }
                }

                Caption {
                    text: qsTr("Reminder")
                }
                Flow {
                    Layout.fillWidth: true
                    spacing: 4

                    Repeater {
                        model: clock.reminderOptions

                        delegate: Chip {
                            required property var modelData

                            text: modelData.name
                            picked: clock.draft?.remind === modelData.id
                            onClicked: clock.change("remind", modelData.id)
                        }
                    }
                }

                Row {
                    spacing: 6

                    Repeater {
                        model: clock.eventColors.length

                        delegate: Rectangle {
                            id: swatch

                            required property int index

                            width: 18
                            height: 18
                            radius: 9
                            color: clock.colorOf(index)
                            border.width: clock.draft?.color === index ? 2 : 0
                            border.color: clock.textColor
                            Accessible.role: Accessible.RadioButton
                            Accessible.name: qsTr("Colour %1").arg(index + 1)

                            TapHandler {
                                onTapped: clock.change("color", swatch.index)
                            }
                        }
                    }
                }

                Field {
                    id: locationField

                    text: clock.draft?.location ?? ""
                    placeholderText: qsTr("Location")
                    onTextEdited: clock.draft.location = text
                }
                Field {
                    id: notesField

                    text: clock.draft?.notes ?? ""
                    placeholderText: qsTr("Notes")
                    onTextEdited: clock.draft.notes = text
                }

                Caption {
                    Layout.fillWidth: true
                    visible: clock.message !== ""
                    text: clock.message
                    color: clock.criticalColor
                    wrapMode: Text.Wrap
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Glyph {
                        visible: (clock.draft?.uid ?? "") !== ""
                        text: "delete"
                        label: clock.draft?.recurring ? qsTr("Delete every one") : qsTr("Delete")
                        onClicked: {
                            AgendaStore.removeEvent(clock.draft.uid)
                            clock.view = "day"
                        }
                    }
                    Glyph {
                        visible: clock.draft?.recurring ?? false
                        text: "event_busy"
                        label: qsTr("Skip this day")
                        onClicked: {
                            AgendaStore.skipDay(clock.draft.uid, clock.draft.occurrenceDay)
                            clock.view = "day"
                        }
                    }
                    Item {
                        Layout.fillWidth: true
                    }
                    Glyph {
                        text: "close"
                        label: qsTr("Cancel")
                        onClicked: clock.view = "day"
                    }
                    Glyph {
                        id: saveButton

                        text: "check"
                        color: clock.accentColor
                        label: qsTr("Save")
                        onClicked: clock.saveDraft(titleField.text, locationField.text, notesField.text, startField.text, endField.text)
                    }
                }
            }

            // Calendars from iCal links, shown read-only, and .ics files in and out
            ColumnLayout {
                Layout.preferredWidth: 7 * clock.dayWidth
                visible: clock.view === "calendars"
                spacing: 6

                Repeater {
                    model: AgendaStore.calendars

                    delegate: RowLayout {
                        id: calendarRow

                        required property var modelData

                        Layout.fillWidth: true
                        spacing: 6

                        Rectangle {
                            width: 10
                            height: 10
                            radius: 5
                            color: clock.colorOf(calendarRow.modelData.color)
                            opacity: calendarRow.modelData.visible === false ? 0.3 : 1
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            Text {
                                Layout.fillWidth: true
                                text: calendarRow.modelData.name || qsTr("Calendar")
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                color: clock.textColor
                                font.family: clock.popupFont.family
                                font.pixelSize: 12
                            }
                            Caption {
                                Layout.fillWidth: true
                                text: calendarRow.modelData.error !== "" ? calendarRow.modelData.error
                                    : calendarRow.modelData.lastSync ? qsTr("%n event(s) · synced %1", "", calendarRow.modelData.count)
                                        .arg(Qt.formatTime(new Date(calendarRow.modelData.lastSync), clock.timeFormat))
                                    : qsTr("Syncing…")
                                color: calendarRow.modelData.error !== "" ? clock.criticalColor : clock.secondaryColor
                                wrapMode: calendarRow.modelData.error !== "" ? Text.Wrap : Text.NoWrap
                            }
                        }
                        Glyph {
                            text: calendarRow.modelData.visible === false ? "visibility_off" : "visibility"
                            label: calendarRow.modelData.visible === false ? qsTr("Show") : qsTr("Hide")
                            onClicked: AgendaStore.updateCalendar(calendarRow.modelData.id, { visible: calendarRow.modelData.visible === false })
                        }
                        Glyph {
                            text: "delete"
                            label: qsTr("Remove")
                            onClicked: AgendaStore.removeCalendar(calendarRow.modelData.id)
                        }
                    }
                }

                Caption {
                    Layout.fillWidth: true
                    text: qsTr("Paste a calendar's iCal link, such as Google Calendar's \"Secret address in iCal format\".")
                    wrapMode: Text.Wrap
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    Field {
                        id: linkField

                        placeholderText: "https://…/basic.ics"
                        onAccepted: addLink.clicked()
                        Keys.onEscapePressed: clock.view = "day"
                    }
                    Glyph {
                        id: addLink

                        text: "add_link"
                        label: qsTr("Add the calendar")
                        enabled: linkField.text.trim() !== "" && !AgendaStore.readFailed
                        onClicked: {
                            AgendaStore.addCalendar("", linkField.text, (AgendaStore.calendars.length + 1) % clock.eventColors.length)
                            linkField.text = ""
                        }
                    }
                }

                Caption {
                    Layout.fillWidth: true
                    visible: clock.message !== "" || AgendaStore.error !== ""
                    text: clock.message || AgendaStore.error
                    color: AgendaStore.error !== "" ? clock.criticalColor : clock.secondaryColor
                    wrapMode: Text.Wrap
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Glyph {
                        text: "sync"
                        label: qsTr("Sync now")
                        enabled: AgendaStore.calendars.length > 0 && !AgendaStore.syncing
                        onClicked: AgendaStore.syncAll()
                    }
                    Glyph {
                        text: "file_open"
                        label: qsTr("Import a .ics file")
                        enabled: !AgendaStore.readFailed
                        onClicked: filePicker.open()
                    }
                    Glyph {
                        text: "ios_share"
                        label: qsTr("Export your events as .ics")
                        onClicked: {
                            const path = AgendaStore.exportIcs()
                            clock.message = path !== "" ? qsTr("Saved to %1").arg(path) : qsTr("The events could not be exported")
                            if (path !== "")
                                Qt.openUrlExternally("file:///" + path.replace(/\\/g, "/").replace(/\/[^\/]*$/, ""))
                        }
                    }
                    Item {
                        Layout.fillWidth: true
                    }
                    Glyph {
                        text: "close"
                        label: qsTr("Back")
                        onClicked: clock.view = "day"
                    }
                }
            }

            // YASB's alarms, to add, turn off or delete, and its timers, to start, pause or cancel
            ColumnLayout {
                Layout.preferredWidth: 7 * clock.dayWidth
                visible: clock.view === "alarms"
                spacing: 6

                Text {
                    text: qsTr("Alarms")
                    color: clock.textColor
                    font.family: clock.popupFont.family
                    font.pixelSize: 12
                    font.weight: 600
                }

                Repeater {
                    model: alarmClock.alarms

                    delegate: RowLayout {
                        id: alarmRow

                        required property var modelData

                        Layout.fillWidth: true
                        spacing: 6
                        opacity: modelData.on ? 1 : 0.55

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            Text {
                                text: clock.minuteText(alarmRow.modelData.hour * 60 + alarmRow.modelData.minute)
                                color: clock.textColor
                                font.family: clock.popupFont.family
                                font.pixelSize: 16
                                font.weight: 600
                            }
                            Caption {
                                Layout.fillWidth: true
                                text: [alarmRow.modelData.name, clock.daysText(alarmRow.modelData.days),
                                    alarmRow.modelData.snoozedUntil > 0 ? qsTr("snoozed until %1").arg(Qt.formatTime(new Date(alarmRow.modelData.snoozedUntil), clock.timeFormat)) : ""]
                                    .filter(part => part).join(" · ")
                            }
                        }
                        Chip {
                            text: alarmRow.modelData.on ? qsTr("On") : qsTr("Off")
                            picked: alarmRow.modelData.on
                            onClicked: alarmClock.turnAlarm(alarmRow.modelData.id, !alarmRow.modelData.on)
                        }
                        Glyph {
                            text: "delete"
                            label: qsTr("Delete")
                            onClicked: alarmClock.removeAlarm(alarmRow.modelData.id)
                        }
                    }
                }

                Caption {
                    visible: alarmClock.alarms.length === 0
                    text: qsTr("No alarms")
                    color: clock.tertiaryColor
                }

                // A new alarm: its time, a name and the days it rings
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Field {
                        id: alarmTimeField

                        Layout.fillWidth: false
                        Layout.preferredWidth: 80
                        placeholderText: clock.use24Hour ? "7:30" : "7:30 am"
                        horizontalAlignment: Text.AlignHCenter
                        Keys.onReturnPressed: addAlarmButton.clicked()
                    }
                    Field {
                        id: alarmNameField

                        placeholderText: qsTr("Name")
                        Keys.onReturnPressed: addAlarmButton.clicked()
                    }
                    Glyph {
                        id: addAlarmButton

                        text: "add_alarm"
                        color: clock.accentColor
                        label: qsTr("Add the alarm")
                        onClicked: {
                            if (clock.addAlarm(alarmTimeField.text, alarmNameField.text)) {
                                alarmTimeField.clear()
                                alarmNameField.clear()
                            }
                        }
                    }
                }
                Flow {
                    Layout.fillWidth: true
                    spacing: 4

                    Repeater {
                        model: 7

                        delegate: Chip {
                            required property int index

                            text: clock.shortDay(index)
                            picked: clock.alarmDays.includes(index)
                            onClicked: clock.alarmDays = picked ? clock.alarmDays.filter(day => day !== index)
                                : clock.alarmDays.concat([index])
                        }
                    }
                }

                Text {
                    Layout.topMargin: 6
                    text: qsTr("Timers")
                    color: clock.textColor
                    font.family: clock.popupFont.family
                    font.pixelSize: 12
                    font.weight: 600
                }

                Repeater {
                    model: alarmClock.timers

                    delegate: RowLayout {
                        id: timerRow

                        required property var modelData

                        Layout.fillWidth: true
                        spacing: 6

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            Text {
                                text: clock.durationText(clock.timeLeft(timerRow.modelData))
                                color: timerRow.modelData.endsAt > 0 ? clock.textColor : clock.secondaryColor
                                font.family: clock.popupFont.family
                                font.pixelSize: 16
                                font.weight: 600
                            }
                            Caption {
                                Layout.fillWidth: true
                                text: [timerRow.modelData.name, qsTr("of %1").arg(clock.durationText(timerRow.modelData.duration)),
                                    timerRow.modelData.endsAt > 0 ? "" : qsTr("paused")].filter(part => part).join(" · ")
                            }
                        }
                        Glyph {
                            text: timerRow.modelData.endsAt > 0 ? "pause" : "play_arrow"
                            label: timerRow.modelData.endsAt > 0 ? qsTr("Pause") : qsTr("Resume")
                            onClicked: {
                                if (timerRow.modelData.endsAt > 0)
                                    alarmClock.pauseTimer(timerRow.modelData.id)
                                else
                                    alarmClock.resumeTimer(timerRow.modelData.id)
                            }
                        }
                        Glyph {
                            text: "close"
                            label: qsTr("Cancel")
                            onClicked: alarmClock.cancelTimer(timerRow.modelData.id)
                        }
                    }
                }

                // A new timer: a few lengths, or minutes written in
                Flow {
                    Layout.fillWidth: true
                    spacing: 4

                    Repeater {
                        model: [1, 5, 10, 15, 25, 60]

                        delegate: Chip {
                            required property int modelData

                            text: modelData < 60 ? qsTr("%1 min").arg(modelData) : qsTr("1 hour")
                            onClicked: alarmClock.runTimer(modelData * 60, "")
                        }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Field {
                        id: timerField

                        placeholderText: qsTr("Minutes, or 1:30 for 1 h 30")
                        Keys.onReturnPressed: startTimerButton.clicked()
                    }
                    Glyph {
                        id: startTimerButton

                        text: "timer"
                        color: clock.accentColor
                        label: qsTr("Start the timer")
                        onClicked: {
                            // "25" is minutes, "1:30" hours and minutes
                            const m = /^\s*(?:(\d+):)?(\d+)\s*$/.exec(timerField.text)
                            const minutes = m ? Number(m[1] ?? 0) * 60 + Number(m[2]) : 0
                            if (minutes <= 0) {
                                clock.message = qsTr("Write the minutes, like 20 or 1:30")
                                return
                            }
                            alarmClock.runTimer(minutes * 60, "")
                            timerField.clear()
                            clock.message = ""
                        }
                    }
                }

                Caption {
                    Layout.fillWidth: true
                    visible: clock.message !== ""
                    text: clock.message
                    color: clock.criticalColor
                    wrapMode: Text.Wrap
                }
            }
        }
    }

    // The time sits in a pill like FrameStatus's icons, as wide as that pill
    property color pillColor: theme.colors.card
    property int pillWidth: 38
    property int pillPadding: 10

    implicitWidth: Math.max(pillWidth, time.implicitWidth + 8)
    implicitHeight: time.implicitHeight + 2 * pillPadding

    // Centered at its own width: the bar can make the widget wider than the pill
    Rectangle {
        id: pill

        anchors.centerIn: parent
        width: Math.max(clock.pillWidth, time.implicitWidth + 8)
        height: parent.height
        radius: width / 2
        color: clock.pillColor

        // An event starts within soonMinutes, or has just started
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: 4
            width: 6
            height: 6
            radius: 3
            visible: clock.soon !== null || !!alarmClock.ringing
            color: alarmClock.ringing ? clock.accentColor : clock.colorOf(clock.soon?.color ?? 0)
        }
    }

    ToolTip.visible: (clock.soon !== null || !!alarmClock.ringing) && pillHover.hovered
    ToolTip.text: alarmClock.ringing ? (alarmClock.ringing.name || (alarmClock.ringing.kind === "timer" ? qsTr("Time's up") : qsTr("Alarm")))
        : clock.soon ? `${clock.soon.title} · ${Qt.formatTime(new Date(clock.soon.start), clock.timeFormat)}` : ""
    ToolTip.delay: 300

    HoverHandler {
        id: pillHover
    }

    Timer {
        id: tick

        onTriggered: clock.refresh()
    }

    Column {
        id: time

        anchors.centerIn: parent

        Repeater {
            model: clock.use24Hour ? ["HH", "mm"] : ["hh AP", "mm", "AP"]

            delegate: Text {
                required property string modelData

                anchors.horizontalCenter: parent.horizontalCenter
                text: modelData === "hh AP" ? Qt.formatTime(clock.now, modelData).replace(/\s*(AM|PM)$/, "") : Qt.formatTime(clock.now, modelData)
                color: modelData === "AP" ? clock.secondaryColor : clock.textColor
                font.family: clock.timeFont.family
                font.pixelSize: modelData === "AP" ? 12 : clock.timeFont.pixelSize
                font.weight: clock.timeFont.weight
            }
        }
    }
}
