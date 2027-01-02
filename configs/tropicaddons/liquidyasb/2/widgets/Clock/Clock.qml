pragma ComponentBehavior: Bound

import "../_optical/LiquidStrings.js" as Strings
import "CalendarDays.js" as Days
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../_optical" as Glass
import "../Focus" as Counter

// The time and, paler, the date beside it. In the small size both are one line, the date first. A click pulls the calendar out of it, wide rather than tall. While a timer
// runs its time stands here too and opens its panel, and a microphone that is off shows its sign.
Item {
    id: clock
    readonly property bool liquidClockLens: true

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property bool reducedMotion: bar?.reducedMotion === true || Qt.styleHints.accessibility?.motionPreference === 1 || Environment.value("LIQUIDYASB_REDUCED_MOTION") === "1"
    // The bar's own settings window, when its layout has one
    readonly property var barPrefs: bar.prefs ?? {}
    readonly property string edge: bar.edge
    readonly property bool sideways: edge === "left" || edge === "right"
    // What to change here. An empty locale is the one of Windows; time zones are named as "Europe/Istanbul".
    property string locale: ""
    property var timeZones: []
    readonly property bool showWeekNumbers: barPrefs.weekNumbers === true

    readonly property string timeFormat: (barPrefs.clock12 ? "h:mm" : "HH:mm") + (barPrefs.clockSeconds ? ":ss" : "") + (barPrefs.clock12 ? " AP" : "")
    // The right button shows the whole date
    property bool showAlternate: false
    readonly property string dateFormat: showAlternate ? "dddd, d MMMM yyyy" : barPrefs.clockDate ?? true ? "ddd, d MMM" : ""
    readonly property string activeFormat: (dateFormat ? dateFormat + "  " : "") + timeFormat
    readonly property bool small: barPrefs.clockSize === "small"
    property string text: ""
    property string timeText: ""
    property string dateText: ""
    property int timeZoneIndex: 0
    readonly property string timeZone: timeZones.length > 0 ? timeZones[timeZoneIndex % timeZones.length] : ""
    // Changes at midnight
    property string date: ""

    // What the user wrote on the days
    readonly property var dayColors: ["#6fa8ff", "#f08cb8", "#f2b05e", "#6cc99a", "#b79bff"]
    readonly property var events: eventStore.value
    readonly property var todayEvents: date ? Days.on(events, new Date()) : []
    // Whose public holidays the calendar shows: what was chosen in the settings, or the country set in Windows.
    // Never told from a language, and none at all when it is not known.
    readonly property bool followsWindows: (barPrefs.holidays ?? true) && (barPrefs.holidayCountry ?? "auto") === "auto"
    property string windowsCountry: ""
    readonly property string holidayLand: !(barPrefs.holidays ?? true) ? "" : followsWindows ? windowsCountry : barPrefs.holidayCountry
    onFollowsWindowsChanged: if (followsWindows) country.run()
    // Ends at once. Asked at the start and when the calendar is opened an hour or more after the last time.
    Process {
        id: country
        property double asked: 0
        command: [Environment.value("SystemRoot") + "/System32/reg.exe", "query", "HKCU\\Control Panel\\International\\Geo", "/v", "Name"]
        shell: false
        interval: 0
        timeout: 5000
        format: "text"
        onFinished: code => take(code === 0 ? String(output) : "")
        onFailed: error => take("")
        function take(answer) {
            asked = Date.now()
            clock.windowsCountry = answer.match(/REG_SZ\s+([A-Z]{2})\s*$/)?.[1] ?? ""
        }
    }
    // The list is read when the calendar is first opened
    Loader {
        id: holidayBook
        active: false
        sourceComponent: HolidayBook { land: clock.holidayLand }
    }

    function saveEvent(event) {
        const now = new Date()
        // No reminder for a time that is over already
        const late = event.time !== "" && Days.falls(event, now) && event.time <= Qt.formatTime(now, "HH:mm")
        const id = event.id || events.reduce((last, other) => Math.max(last, other.id), 0) + 1
        eventStore.set([...events.filter(other => other.id !== id), Object.assign({}, event, { id: id, reminded: late ? Days.key(now) : "" })])
    }
    function removeEvent(id: int) {
        eventStore.set(events.filter(event => event.id !== id))
    }
    function eventTime(event): string {
        return event.time ? Qt.formatTime(new Date(2000, 0, 1, Number(event.time.slice(0, 2)), Number(event.time.slice(3))), barPrefs.clock12 ? "h:mm AP" : "HH:mm") : ""
    }
    // Under a full-screen app the clock stands still. What came due meanwhile is told afterwards, however late.
    readonly property bool asleep: bar.asleep === true
    onAsleepChanged: if (asleep) tick.stop(); else { refresh(true) }
    function remind(late: bool) {
        if (events.length === 0 || !eventStore.leads()) return
        const now = new Date()
        const due = Days.due(events, now, late ? 1440 : 120)
        if (due.length === 0) return
        eventStore.set(events.map(event => due.some(other => other.id === event.id) ? Object.assign({}, event, { reminded: Days.key(now) }) : event))
        const first = due[0], more = due.length > 1 ? ` +${due.length-1}` : ""
        if (!bar.announce?.({ kind: "event", group: "calendar", glyph: "\ue878", ink: dayColors[first.color], title: first.title, text: eventTime(first) + more, seconds: 15, shake: true, tap: () => toggleCalendar() }))
            for (const event of due) Notifier.toast(event.title, eventTime(event))
        Notifier.playSound()
    }

    DataFolder { id: dayFolder }
    Glass.SavedData { id: eventStore; path: dayFolder.file("days.json"); clean: Days.clean }

    function nextTick(): int {
        const time = new Date()
        if (activeFormat.includes("s")) return 1000 - time.getMilliseconds()
        return 60000 - time.getSeconds() * 1000 - time.getMilliseconds()
    }

    // Calendar days follow the displayed timezone, not the host clock timezone.
    // Use a local-noon Date for calendar grid fields; avoid DST midnight gaps.
    function refreshCalendarDate(resetView: bool) {
        if (!calendar) return
        const parts = zones.format(timeZone, "yyyy-M-d", "C").split("-").map(Number)
        if (parts.length !== 3 || !parts.every(Number.isFinite)) return
        const newDay = new Date(parts[0], parts[1] - 1, parts[2], 12)
        if (newDay.getFullYear() !== parts[0] || newDay.getMonth() !== parts[1] - 1 || newDay.getDate() !== parts[2]) return
        const previous = calendar.today
        const followCurrentMonth = resetView || (calendar.month === previous.getMonth() && calendar.year === previous.getFullYear())
        if (previous.toDateString() !== newDay.toDateString()) calendar.today = newDay
        if (followCurrentMonth) {
            calendar.month = newDay.getMonth()
            calendar.year = newDay.getFullYear()
        }
    }

    function refresh(late = false) {
        text = zones.format(timeZone, activeFormat, locale)
        timeText = zones.format(timeZone, timeFormat, locale)
        dateText = dateFormat ? zones.format(timeZone, dateFormat, locale) : ""
        date = new Date().toDateString()
        if (calendar?.visible) refreshCalendarDate(false)
        if (asleep) return
        remind(late)
        tick.interval = nextTick()
        tick.restart()
    }
    function toggleFormat() { showAlternate = !showAlternate }
    function nextTimeZone() { if (timeZones.length > 1) timeZoneIndex = (timeZoneIndex + 1) % timeZones.length }

    function toggleCalendar() {
        if (calendar.visible && !calendar.closing) {
            calendar.close()
            return
        }
        refreshCalendarDate(true)
        calendar.selected = calendar.today
        placePopup()
        holidayBook.active = true
        calendar.open()
    }
    function placePopup() { calendar.place(clock, edge, theme.popup.gap, "center") }

    implicitWidth: sideways ? upright.implicitWidth : face.implicitWidth + 4
    implicitHeight: sideways ? upright.implicitHeight : face.implicitHeight
    // The timer then needs no figures of its own
    readonly property var counter: bar.counter ?? null
    Binding { target: clock.bar; property: "timeBesideClock"; value: !clock.sideways && !clock.barPrefs.hidden?.includes("Clock") }
    AudioInput { id: microphone }

    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: [text, Strings.tr("Calendar"), ...todayEvents.map(event => event.title)].join(", ")
    Accessible.onPressAction: toggleCalendar()
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            event.accepted = true
            if (!event.isAutoRepeat) clock.toggleCalendar()
        }
    }
    Rectangle {
        anchors.fill: parent
        visible: clock.activeFocus
        radius: 12
        color: "transparent"
        border.width: 1.5
        border.color: Qt.alpha(clock.theme.colors.text, 0.58)
    }

    Component.onCompleted: { refresh(); if (followsWindows) country.run() }
    onActiveFormatChanged: refresh()
    onTimeZoneChanged: refresh()
    onLocaleChanged: refresh()
    Component.onDestruction: calendar.hide()

    TimeZones { id: zones }
    Timer { id: tick; onTriggered: clock.refresh() }
    Connections {
        target: clock.Window.window
        function onVisibleChanged() { if (!clock.Window.window?.visible) calendar.hide() }
        function onXChanged() { if (calendar.visible) clock.placePopup() }
        function onYChanged() { if (calendar.visible) clock.placePopup() }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton) clock.toggleCalendar()
            else if (mouse.button === Qt.MiddleButton) clock.nextTimeZone()
            else clock.bar.showWidgetMenu(clock, "Clock", [
                ["\ue8f4", Strings.tr("Change display"), () => clock.toggleFormat()]
            ])
        }
    }
    Label { id: upright; visible: clock.sideways; text: clock.text; color: clock.theme.colors.text; font.weight: Font.DemiBold; font.pixelSize: 13 }
    // What runs: the ring empties with it
    component Counting: Row {
        id: counting
        property alias amount: ring.amount
        property alias ink: ring.ink
        property alias text: figures.text
        property bool resting: false
        anchors.verticalCenter: parent?.verticalCenter
        spacing: 6
        Counter.FocusRing { id: ring; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; opacity: counting.resting ? 0.55 : 1 }
        Label { id: figures; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 13; font.weight: Font.DemiBold; font.features: ({ "tnum": 1 }); color: counting.resting ? clock.theme.colors.textTertiary : clock.theme.colors.text }
    }
    Row {
        id: face
        visible: !clock.sideways
        x: 2
        anchors.verticalCenter: parent.verticalCenter
        height: parent.height
        spacing: 10
        // It is off, and a click turns it on again
        Item {
            objectName: "microphoneOff"
            visible: microphone.available && microphone.muted
            width: 17; height: parent.height
            Accessible.role: Accessible.Button
            Accessible.name: Strings.tr("Microphone off")
            Accessible.onPressAction: microphone.toggleMute()
            Glass.Symbol { anchors.centerIn: parent; text: "\ue02b"; size: 17; color: "#ff8f87" }
            MouseArea { anchors { fill: parent; margins: -4 } cursorShape: Qt.PointingHandCursor; onClicked: microphone.toggleMute() }
        }
        Item {
            id: remaining
            objectName: "remaining"
            readonly property var of: clock.counter
            visible: of !== null && (of.active || of.nextTimer !== null)
            width: both.implicitWidth; height: parent.height
            Accessible.role: Accessible.Button
            Accessible.name: of?.Accessible.name ?? ""
            Accessible.onPressAction: of.press(remaining, true)
            Row {
                id: both
                height: parent.height
                spacing: 10
                Counting { visible: remaining.of?.active === true; amount: remaining.of?.amount ?? 0; ink: remaining.of?.ink ?? "#ffffff"; text: remaining.of?.clockText ?? ""; resting: remaining.of?.running !== true }
                Counting {
                    readonly property var timer: remaining.of?.nextTimer ?? null
                    visible: timer !== null
                    amount: timer ? remaining.of.timerLeft(timer)/Math.max(1, timer.duration) : 0
                    ink: remaining.of?.timerInk ?? "#ffffff"
                    text: timer ? remaining.of.leftText(remaining.of.timerLeft(timer)) : ""
                    resting: (timer?.paused ?? 0) > 0
                }
            }
            MouseArea { anchors { fill: parent; leftMargin: -5; rightMargin: -5 } cursorShape: Qt.PointingHandCursor; onClicked: remaining.of.press(remaining, true) }
        }
        Label {
            objectName: "time"
            anchors.verticalCenter: parent.verticalCenter
            text: clock.small ? clock.text : clock.timeText
            color: clock.theme.colors.text
            font.pixelSize: clock.small ? 13 : Math.max(13, Math.min(clock.barPrefs.clockSize === "large" ? 18 : 16, clock.bar.height - 15))
            font.weight: Font.DemiBold
            font.features: ({ "tnum": 1 })
        }
        Label {
            objectName: "date"
            anchors.verticalCenter: parent.verticalCenter
            visible: text !== "" && !clock.small
            text: clock.dateText
            color: clock.theme.colors.textSecondary
            font.pixelSize: 13
        }
        // Today holds something
        Row {
            anchors.verticalCenter: parent.verticalCenter
            visible: clock.todayEvents.length > 0
            spacing: 3
            Repeater {
                model: clock.todayEvents.slice(0, 3)
                Rectangle {
                    required property var modelData
                    width: 6; height: 6; radius: 3
                    color: clock.dayColors[modelData.color]
                }
            }
        }
    }

    BackdropPopup {
        id: calendar

        property real reveal: 0
        property date today: new Date()
        property int month: today.getMonth()
        property int year: today.getFullYear()
        property date selected: today
        readonly property var locale: clock.locale ? Qt.locale(clock.locale) : Qt.locale()
        readonly property bool atToday: Days.key(calendar.selected) === Days.key(calendar.today) && calendar.month === calendar.today.getMonth() && calendar.year === calendar.today.getFullYear()

        function choose(day: date) {
            selected = day
            month = day.getMonth()
            year = day.getFullYear()
        }
        function showMonth(offset: int) {
            const shown = new Date(year, month + offset, 1)
            month = shown.getMonth()
            year = shown.getFullYear()
        }

        objectName: "calendar"
        title: Strings.tr("Calendar")
        width: Math.min(620, clock.Screen.width - 16)
        height: 304
        anchor: clock
        font.family: clock.theme.popup.font.family
        font.pixelSize: 13
        theme: clock.theme
        backdropItem: surface
        // Evenly: the glass eases its width and height itself. Eased twice it did most of the way in its first pictures.
        enter: Glass.Move { target: calendar; name: "reveal"; to: 1; duration: clock.reducedMotion ? 0 : 340; fast: true }
        exit: Glass.Move { target: calendar; name: "reveal"; to: 0; duration: clock.reducedMotion ? 0 : 200; fast: true }
        onVisibleChanged: {
            if (!visible) reveal = 0
            else if (clock.followsWindows && Date.now() - country.asked > 3600000) country.run()
        }

        // It leaves the date as a piece of glass as wide as the date itself, runs out to both sides first and then
        // opens downwards. What is on it comes once there is room.
        Rectangle {
            id: surface
            readonly property real far: Math.min(1, calendar.reveal*1.35)
            readonly property real wide: far*(2-far)
            readonly property real tall: 1 - Math.pow(1-Math.max(0, (calendar.reveal-0.18)/0.82), 3)
            readonly property real seed: Math.min(calendar.width, clock.width + 16)
            // Where the date is. At the edge of the screen the calendar is not under its middle.
            readonly property real middle: calendar.visible ? Math.max(seed/2, Math.min(calendar.width-seed/2, clock.mapToGlobal(clock.width/2, 0).x - calendar.x)) : calendar.width/2
            x: (middle - seed/2)*(1-wide)
            y: clock.edge === "bottom" ? parent.height-height : 0
            width: seed + (parent.width-seed)*wide
            height: 26 + (parent.height-26)*tall
            radius: Math.min(height/2, clock.theme.popup.radius)
            clip: calendar.reveal < 1
            color: clock.theme.popup.background
            border.width: 1
            border.color: clock.theme.popup.border
            opacity: Math.min(1, calendar.reveal*5)
            palette.active.accent: clock.theme.colors.accent
            palette.inactive.accent: clock.theme.colors.accent
            Glass.PopupLight { systemReducedMotion: clock.reducedMotion }

            Item {
                // Stands still while the glass opens over it
                x: -surface.x
                y: clock.edge === "bottom" ? surface.height-height : 0
                width: calendar.width; height: calendar.height
                opacity: Math.max(0, Math.min(1, (calendar.reveal-0.45)/0.5))

                // The days are made when the calendar is opened, a closed one costs nothing
                Loader {
                    id: leftSide
                    readonly property real room: 236
                    x: 18; y: 16
                    width: room - 18; height: parent.height - 32
                    active: calendar.visible
                    sourceComponent: DayPanel {
                        host: clock
                        colors: clock.dayColors
                        day: calendar.selected
                        today: calendar.today
                        locale: calendar.locale
                        events: Days.on(clock.events, calendar.selected)
                        coming: Days.coming(clock.events, calendar.selected, 2)
                        holiday: holidayBook.item?.text(calendar.selected) ?? ""
                        onSaved: event => clock.saveEvent(event)
                        onRemoved: id => clock.removeEvent(id)
                        onVisited: day => calendar.choose(day)
                    }
                }
                Rectangle { x: leftSide.room + 18; y: 18; width: 1; height: parent.height - 36; color: clock.theme.colors.divider }
                Loader {
                    x: leftSide.room + 36; y: 12
                    width: parent.width - x - 18; height: parent.height - 24
                    active: calendar.visible
                    sourceComponent: calendar.monthPage
                }
            }
        }

        readonly property Component monthPage: Component {
            ColumnLayout {
                spacing: 4
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Glass.PanelText {
                        objectName: "title"
                        theme: clock.theme
                        Layout.fillWidth: true
                        Layout.leftMargin: 6
                        text: `${calendar.locale.standaloneMonthName(calendar.month)} ${calendar.year}`
                        size: 16
                        font.weight: Font.DemiBold
                    }
                    Glass.GlassAction {
                        visible: !calendar.atToday
                        implicitHeight: 28
                        leftPadding: 12; rightPadding: 12
                        systemReducedMotion: clock.reducedMotion
                        font.pixelSize: 12
                        text: Strings.tr("Today")
                        onClicked: calendar.choose(calendar.today)
                    }
                    Glass.SymbolButton { systemReducedMotion: clock.reducedMotion; implicitWidth: 32; implicitHeight: 32; size: 20; glyph: "\ue5cb"; tip: Strings.tr("Previous month"); onClicked: calendar.showMonth(-1) }
                    Glass.SymbolButton { systemReducedMotion: clock.reducedMotion; implicitWidth: 32; implicitHeight: 32; size: 20; glyph: "\ue5cc"; tip: Strings.tr("Next month"); onClicked: calendar.showMonth(1) }
                }
                GridLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    columns: clock.showWeekNumbers ? 2 : 1
                    columnSpacing: 4
                    rowSpacing: 2
                    Glass.PanelText {
                        visible: clock.showWeekNumbers
                        theme: clock.theme
                        Layout.minimumWidth: 34
                        Layout.alignment: Qt.AlignHCenter
                        text: Strings.tr("Week")
                        size: 11; rank: 2
                        horizontalAlignment: Text.AlignHCenter
                    }
                    DayOfWeekRow {
                        Layout.fillWidth: true
                        locale: calendar.locale
                        delegate: Glass.PanelText {
                            required property string shortName
                            theme: clock.theme
                            text: shortName
                            size: 11; rank: 2
                            horizontalAlignment: Text.AlignHCenter
                        }
                    }
                    WeekNumberColumn {
                        visible: clock.showWeekNumbers
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        month: calendar.month
                        year: calendar.year
                        locale: calendar.locale
                        delegate: Glass.PanelText {
                            required property int weekNumber
                            theme: clock.theme
                            text: weekNumber
                            size: 11; rank: 2
                            opacity: 0.7
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                    }
                    MonthGrid {
                        id: grid
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        month: calendar.month
                        year: calendar.year
                        locale: calendar.locale
                        activeFocusOnTab: true
                        Accessible.role: Accessible.Table
                        Accessible.name: Qt.locale().toString(calendar.selected, "d MMMM dddd")
                        function step(days: int) {
                            const from = calendar.selected
                            calendar.choose(new Date(from.getFullYear(), from.getMonth(), from.getDate() + days, 12))
                        }
                        Keys.onLeftPressed: step(-1)
                        Keys.onRightPressed: step(1)
                        Keys.onUpPressed: step(-7)
                        Keys.onDownPressed: step(7)
                        // The wheel turns the months
                        WheelHandler {
                            property real scrolled: 0
                            onWheel: event => {
                                scrolled += event.angleDelta.y
                                if (Math.abs(scrolled) < 120) return
                                calendar.showMonth(scrolled > 0 ? -1 : 1)
                                scrolled = 0
                            }
                        }
                        delegate: Text {
                            id: day
                            required property var model
                            readonly property date noon: new Date(model.year, model.month, model.day, 12)
                            readonly property bool today: noon.toDateString() === calendar.today.toDateString()
                            readonly property bool chosen: noon.toDateString() === calendar.selected.toDateString()
                            readonly property var events: Days.on(clock.events, noon)
                            readonly property bool holiday: (holidayBook.item?.on(noon).length ?? 0) > 0
                            readonly property bool inMonth: model.month === grid.month
                            readonly property bool weekend: noon.getDay() === 0 || noon.getDay() === 6
                            property bool opticalHover: true
                            property string opticalKind: "calendar-day"
                            property bool opticalBright: today
                            property real opticalCornerRadius: 15
                            property real opticalInsetX: Math.max(0, (width-30)/2)
                            property real opticalInsetY: Math.max(0, (height-30)/2)
                            text: model.day
                            color: today ? clock.theme.colors.textOnAccent : holiday ? Qt.alpha("#ff9a92", inMonth ? 1 : 0.45)
                                : !inMonth ? Qt.alpha(clock.theme.colors.textTertiary, 0.6 + 0.25*(clock.bar.lightLift ?? 0)) : weekend ? clock.theme.colors.textSecondary : clock.theme.colors.text
                            font.family: clock.theme.popup.font.family
                            font.pixelSize: 13
                            font.weight: today ? Font.DemiBold : Font.Normal
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            Rectangle {
                                anchors.centerIn: parent
                                width: 30; height: 30; radius: 15
                                color: clock.theme.colors.accent
                                visible: day.today
                                z: -1
                            }
                            Rectangle {
                                anchors.centerIn: parent
                                width: 30; height: 30; radius: 15
                                visible: day.chosen && (!day.today || grid.activeFocus)
                                color: day.today ? "transparent" : Qt.alpha("#ffffff", 0.12)
                                border.width: grid.activeFocus ? 2 : 1.5
                                border.color: Qt.alpha("#ffffff", grid.activeFocus ? 0.9 : 0.55)
                            }
                            Row {
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: (parent.height + 30) / 2 - 7
                                spacing: 2
                                Repeater {
                                    model: day.events.slice(0, 3)
                                    Rectangle {
                                        required property var modelData
                                        width: 4; height: 4; radius: 2
                                        color: day.today ? clock.theme.colors.textOnAccent : clock.dayColors[modelData.color]
                                    }
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: calendar.choose(day.noon)
                            }
                        }
                    }
                }
            }
        }
    }
}
