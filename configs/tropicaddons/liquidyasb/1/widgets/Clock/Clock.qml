pragma ComponentBehavior: Bound

import "../_optical/PrismStrings.js" as Strings
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../_optical" as Glass

Label {
    id: clock
    readonly property bool prismClockLens: true

    component Icons: QtObject {
        property string timer
        property string alarm
        property string pause
        property string resume
        property string cancel
        property string previous
        property string next
        property string remove
    }

    component Settings: QtObject {
        required property Theme theme

        property string format: "HH:mm"
        property string alternateFormat: "ddd d MMM yyyy  HH:mm"
        property string locale: ""
        property var timeZones: []
        property bool showWeekNumbers: false
        // false leaves only the calendar
        property bool showAlarms: true
        // "h:mm AP" for a 12-hour clock
        property string alarmFormat: "HH:mm"
        // Beside the clock, for the next timer
        property bool showTimeLeft: true
        // The quick start buttons
        property list<int> timerMinutes: [5, 10, 15, 30]
        property int snoozeMinutes: 5
        // Repeats every soundInterval milliseconds, for soundSeconds
        property bool sound: true
        property int soundSeconds: 60
        property int soundInterval: 3000
        // Your own WAV, such as Qt.resolvedUrl("ding.wav")
        property url soundFile
        // The clock's text takes the bar's font, each part unless set here
        property font font
        // The timer icon on the bar
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        property int iconSize: theme.bar.iconFont.pixelSize
        readonly property Icons icons: Icons {
            timer: "\ue916"
            alarm: "\uea8f"
            pause: "\ue769"
            resume: "\ue768"
            cancel: "\ue711"
            previous: "\ue70e"
            next: "\ue70d"
            remove: "\ue74d"
        }
        property color accentColor: theme.colors.accent
        // Today in the calendar and the chosen days of an alarm
        property color todayTextColor: theme.colors.textOnAccent
        property int popupWidth: 300
        property int popupHeight: 350
        // The popup: the theme's, unless set here
        property color popupColor: theme.popup.background
        property color popupBorderColor: theme.popup.border
        property color popupTextColor: theme.colors.text
        property color popupSecondaryTextColor: theme.colors.textSecondary
        // Other months, turned off alarms and paused timers
        property color popupOffTextColor: theme.colors.textTertiary
        property color popupHoverColor: theme.colors.hover
        // Days an alarm doesn't ring
        property color popupControlColor: theme.colors.control
        property color popupCardColor: theme.colors.card
        property color popupCardBorderColor: theme.colors.cardBorder
        // Behind the chosen time
        property color popupChosenColor: theme.colors.selected
        property real popupRadius: theme.popup.radius
        property real popupGap: theme.popup.gap
        // Text in the popup: the theme's font family, in this widget's sizes
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 13
        property font popupSmallFont
        popupSmallFont.family: theme.popup.font.family
        popupSmallFont.pixelSize: 12
        property int popupOpenDuration: theme.popup.openDuration
        property int popupCloseDuration: theme.popup.closeDuration
        property font popupTitleFont
        popupTitleFont.family: theme.popup.font.family
        popupTitleFont.pixelSize: 16
        popupTitleFont.weight: 600
        property font popupTabFont
        popupTabFont.family: theme.popup.font.family
        popupTabFont.pixelSize: 12
        popupTabFont.weight: 600
        property font popupIconFont
        popupIconFont.family: theme.popup.iconFont.family
        popupIconFont.weight: theme.popup.iconFont.weight
        popupIconFont.variableAxes: theme.popup.iconFont.variableAxes
        property int popupIconSize: 12
        // Times on the cards, and the chosen one in the picker
        property font timeFont
        timeFont.family: theme.popup.font.family
        timeFont.pixelSize: 20
        timeFont.weight: 600
        timeFont.features: { "tnum": 1 }
        // The other times in the picker
        property font pickerFont
        pickerFont.family: theme.popup.font.family
        pickerFont.pixelSize: 15
        property font weekdayFont
        weekdayFont.family: theme.popup.font.family
        weekdayFont.pixelSize: 11
        property font weekNumberFont
        weekNumberFont.family: theme.popup.font.family
        weekNumberFont.pixelSize: 11
        property color popupDividerColor: theme.colors.divider
    }

    component Glyph: Text {
        textFormat: Text.PlainText
        color: clock.settings.popupSecondaryTextColor
        font.family: clock.settings.popupIconFont.family
        font.weight: clock.settings.popupIconFont.weight
        font.variableAxes: clock.settings.popupIconFont.variableAxes
        font.pixelSize: clock.settings.popupIconSize
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }

    // One shared pill silhouette for quick timers, add actions and editor buttons.
    component GlassPill: Glass.GlassAction { systemReducedMotion: clock.reducedMotion; 
        opticalKind: "clock-pill"
        textColor: clock.settings.popupTextColor
        offTextColor: clock.settings.popupOffTextColor
    }

    component GlassField: TextField {
        id: field
        property bool opticalHover: true
        property real opticalCornerRadius: 13
        implicitHeight: 36
        leftPadding: 12
        rightPadding: 12
        background: Rectangle {
            radius: 13
            color: Qt.alpha("#ffffff",0.065)
            border.width: field.activeFocus ? 1.5 : 1
            border.color: Qt.alpha("#ffffff",field.activeFocus?0.35:0.115)
        }
    }
    component IconButton: Glass.GlassAction { systemReducedMotion: clock.reducedMotion; 
        id: iconButton
        property int size: clock.settings.popupIconSize
        opticalKind: "clock-icon"
        opticalCornerRadius: 16
        quiet: true
        implicitWidth: 32
        implicitHeight: 32
        padding: 0; leftPadding: 0; rightPadding: 0; topPadding: 0; bottomPadding: 0
        contentItem: Glyph {
            text: iconButton.text
            font.pixelSize: iconButton.size
        }
    }

    component PickerRow: Text {
        id: pickerRow

        property bool chosen
        property bool opticalHover: true
        property real opticalCornerRadius: 12
        property real opticalInsetX: 4
        property real opticalInsetY: 2
        signal clicked()

        height: 40
        textFormat: Text.PlainText
        font: chosen ? clock.settings.timeFont : clock.settings.pickerFont
        color: chosen ? clock.settings.popupTextColor : clock.settings.popupOffTextColor
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter

        TapHandler {
            onTapped: pickerRow.clicked()
        }
    }

    // One column of the time picker
    component Loop: PathView {
        id: loop

        property string name
        // 1 on a 12-hour clock
        property int first: 0
        readonly property int value: currentIndex + first
        property string typed: ""
        property real scrolled: 0
        signal accepted()

        function show(number: int) {
            highlightMoveDuration = 0
            currentIndex = number - first
            highlightMoveDuration = Qt.binding(() => clock.reducedMotion ? 0 : 150)
        }

        function type(digit: string) {
            let text = typed + digit
            if (text.length > 2 || Number(text) >= count + first)
                text = digit
            typed = text
            typing.restart()
            if (Number(text) >= first)
                currentIndex = Number(text) - first
        }

        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: 120
        clip: true
        activeFocusOnTab: true
        pathItemCount: 5
        preferredHighlightBegin: 0.5
        preferredHighlightEnd: 0.5
        highlightRangeMode: PathView.StrictlyEnforceRange
        snapMode: PathView.SnapToItem
        highlightMoveDuration: clock.reducedMotion ? 0 : 150
        Accessible.role: Accessible.SpinBox
        Accessible.name: `${name} ${value}`
        Keys.onUpPressed: decrementCurrentIndex()
        Keys.onDownPressed: incrementCurrentIndex()
        Keys.onReturnPressed: accepted()
        Keys.onPressed: event => {
            if (event.text >= "0" && event.text <= "9") {
                type(event.text)
                event.accepted = true
            }
        }
        onActiveFocusChanged: typed = ""

        path: Path {
            startX: loop.width / 2
            startY: -40

            PathLine {
                x: loop.width / 2
                y: 160
            }
        }

        delegate: PickerRow {
            required property int index

            width: PathView.view?.width ?? 0
            text: String(index + loop.first).padStart(2, "0")
            chosen: PathView.isCurrentItem
            onClicked: {
                loop.forceActiveFocus()
                loop.currentIndex = index
            }
        }

        Timer {
            id: typing

            interval: 1500
            onTriggered: loop.typed = ""
        }

        WheelHandler {
            onWheel: event => {
                loop.scrolled += event.angleDelta.y
                if (Math.abs(loop.scrolled) < 120)
                    return
                if (loop.scrolled > 0)
                    loop.decrementCurrentIndex()
                else
                    loop.incrementCurrentIndex()
                loop.scrolled = 0
            }
        }
    }

    component PickerLine: Rectangle {
        Layout.fillHeight: true
        implicitWidth: 1
        color: clock.settings.popupDividerColor
    }

    component Picker: Item {
        default property alias columns: pickerColumns.data

        Layout.fillWidth: true
        implicitHeight: 120

        Rectangle {
            y: 40
            width: parent.width
            height: 40
            radius: 12
            color: clock.settings.popupChosenColor
        }

        RowLayout {
            id: pickerColumns

            anchors.fill: parent
            spacing: 0
        }
    }

    // The two buttons at the bottom of a page
    component ButtonPair: RowLayout {
        id: pair

        property string main
        property string other
        property bool mainEnabled: true
        signal mainClicked()
        signal otherClicked()

        Layout.fillWidth: true
        spacing: 8

        GlassPill {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            text: pair.main
            primary: true
            enabled: pair.mainEnabled
            onClicked: pair.mainClicked()
        }

        GlassPill {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            text: pair.other
            onClicked: pair.otherClicked()
        }
    }

    component DayButton: AbstractButton {
        id: dayButton

        required property string modelData
        required property int index
        readonly property bool chosen: clock.editDays.includes(index)
        property bool opticalHover: true
        property bool opticalBright: chosen
        property real opticalCornerRadius: 16

        text: clock.dayShort[index]
        implicitWidth: 32
        implicitHeight: 32
        hoverEnabled: true
        Accessible.role: Accessible.CheckBox
        Accessible.name: modelData
        Accessible.checked: chosen
        onClicked: clock.toggleDay(index)
        contentItem: Text {
            text: dayButton.text
            textFormat: Text.PlainText
            font: clock.settings.popupFont
            color: dayButton.chosen ? clock.settings.todayTextColor : clock.settings.popupSecondaryTextColor
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle {
            radius: 16
            color: dayButton.chosen ? clock.settings.accentColor : clock.settings.popupControlColor
            border.width: dayButton.visualFocus ? 2 : 0
            border.color: dayButton.chosen ? clock.settings.todayTextColor : clock.settings.popupTextColor

        }
    }

    component Card: Rectangle {
        property bool opticalHover: true
        property real opticalCornerRadius: radius
        property string opticalKind: "timer-alarm-card"
        property string time
        property string info
        property bool on: true
        // Where the buttons start
        property real textEnd: width

        width: ListView.view?.width ?? 0
        height: 60
        radius: 14
        color: clock.settings.popupCardColor
        border.width: 1
        border.color: clock.settings.popupCardBorderColor

        Text {
            x: 12
            y: 6
            width: parent.textEnd - x - 8
            text: parent.time
            textFormat: Text.PlainText
            elide: Text.ElideRight
            font: clock.settings.timeFont
            color: parent.on ? clock.settings.popupTextColor : clock.settings.popupOffTextColor
        }

        Text {
            x: 12
            y: 33
            width: parent.textEnd - x - 8
            text: parent.info
            textFormat: Text.PlainText
            elide: Text.ElideRight
            font: clock.settings.popupSmallFont
            color: parent.on ? clock.settings.popupSecondaryTextColor : clock.settings.popupOffTextColor
        }
    }

    // Updates its rows in place, to keep the scroll position
    component CardList: ListView {
        property var rows: []

        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: 4
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: ListModel {
            id: cards
        }
        onRowsChanged: {
            for (let i = 0; i < rows.length; i++)
                cards.set(i, rows[i])
            if (cards.count > rows.length)
                cards.remove(rows.length, cards.count - rows.length)
        }
        ScrollBar.vertical: ScrollBar {}
    }

    component TimerCard: Card {
        id: timerCard

        required property var model
        readonly property bool paused: model.paused > 0
        readonly property int secondsLeft: clock.timerLeft(model)

        time: clock.leftText(secondsLeft)
        info: clock.timerText(model)
        on: !paused
        textEnd: timerButtons.x

        Row {
            id: timerButtons

            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            IconButton {
                text: timerCard.paused ? clock.settings.icons.resume : clock.settings.icons.pause
                size: 14
                Accessible.name: timerCard.paused ? Strings.tr("Resume") : Strings.tr("Pause")
                onClicked: {
                    if (timerCard.paused)
                        alarms.resumeTimer(timerCard.model.id)
                    else
                        alarms.pauseTimer(timerCard.model.id)
                }
            }

            IconButton {
                text: clock.settings.icons.cancel
                size: 14
                Accessible.name: Strings.tr("Cancel")
                onClicked: alarms.cancelTimer(timerCard.model.id)
            }
        }

        Rectangle {
            x: 12
            y: 54
            width: parent.width - 24
            height: 2
            radius: 1
            color: clock.settings.popupDividerColor

            Rectangle {
                width: parent.width * timerCard.secondsLeft / timerCard.model.duration
                height: 2
                radius: 1
                color: timerCard.paused ? clock.settings.popupOffTextColor : clock.settings.accentColor
            }
        }
    }

    component AlarmCard: Card {
        id: card

        required property var model

        time: model.time
        info: model.text
        on: model.on
        textEnd: alarmSwitch.x
        border.width: cardArea.activeFocus ? 2 : 1
        border.color: cardArea.activeFocus ? Qt.alpha(clock.settings.popupTextColor,0.6) : clock.settings.popupCardBorderColor

        MouseArea {
            id: cardArea
            property Item opticalOwner: card

            anchors.fill: parent
            hoverEnabled: true
            Accessible.role: Accessible.Button
            Accessible.name: Strings.tr("Change %1 %2").arg(card.model.time).arg(card.model.text)
            activeFocusOnTab: true
            Accessible.onPressAction: clock.editAlarm(card.model.id)
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                    event.accepted = true
                    if (!event.isAutoRepeat) clock.editAlarm(card.model.id)
                }
            }
            onClicked: { forceActiveFocus(Qt.MouseFocusReason); clock.editAlarm(card.model.id) }
        }

        Switch {
            id: alarmSwitch

            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            leftPadding: 0
            rightPadding: 0
            checked: card.model.on
            Accessible.name: card.model.time
            onToggled: alarms.turnAlarm(card.model.id, checked)
        }
    }

    required property BarBase bar
    readonly property bool reducedMotion: bar?.reducedMotion === true || Qt.styleHints.accessibility?.motionPreference === 1 || Environment.value("PRISM_REDUCED_MOTION") === "1"
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: clock.theme
        format: "ddd, d MMM  HH:mm"
        alternateFormat: "dddd, d MMMM yyyy  HH:mm"
        locale: "" // Follow the system locale.
        showWeekNumbers: true
        font.weight: Font.DemiBold
        font.pixelSize: 13

        onLocaleChanged: clock.refresh()
    }

    property bool showAlternate: false
    property int timeZoneIndex: 0

    readonly property string activeFormat: showAlternate ? settings.alternateFormat : settings.format
    readonly property string timeZone: settings.timeZones.length > 0
        ? settings.timeZones[timeZoneIndex % settings.timeZones.length] : ""
    readonly property bool dark: theme.dark
    readonly property string edge: bar.edge
    readonly property bool sideways: edge === "left" || edge === "right"

    readonly property list<string> dayNames: ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"].map(name => Strings.tr(name))
    readonly property list<string> dayShort: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"].map(name => Strings.tr(name))
    readonly property bool twelveHours: /ap/i.test(settings.alarmFormat)
    readonly property bool rings: Boolean(alarms.ringing)
    // The one on the bar
    readonly property var nextTimer: alarms.timers[0] ?? null
    // Updates Strings.tr("Today") and Strings.tr("Tomorrow") at midnight
    property string date: ""

    // {id, time, text, on}
    readonly property var alarmCards: date && alarms.alarms.map(alarm => ({ id: alarm.id,
        time: timeText(new Date(2000, 0, 1, alarm.hour, alarm.minute)), text: alarmText(alarm), on: alarm.on }))

    // "alarm", "timer" or empty; editId 0 is a new alarm
    property string editor: ""
    property int editId: 0
    property var editDays: []

    function nextTick(): int {
        const time = new Date()
        if (activeFormat.includes("s"))
            return 1000 - time.getMilliseconds()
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

    function refresh() {
        text = zones.format(timeZone, activeFormat, settings.locale)
        date = new Date().toDateString()
        if (calendar?.visible) refreshCalendarDate(false)
        tick.interval = nextTick()
        tick.restart()
    }

    function toggleFormat() {
        showAlternate = !showAlternate
    }

    function nextTimeZone() {
        if (settings.timeZones.length > 1)
            timeZoneIndex = (timeZoneIndex + 1) % settings.timeZones.length
    }

    function toggleCalendar() {
        if (calendar.visible) {
            calendar.close()
            return
        }
        // The ringing window is there now
        if (rings)
            return
        refreshCalendarDate(true)
        tabs.currentIndex = 0
        editor = ""
        placePopup()
        calendar.open()
    }

    function placePopup() {
        calendar.place(clock, edge, settings.popupGap, "center")
    }

    function timeText(at: var): string {
        return Qt.formatTime(new Date(at), settings.alarmFormat)
    }

    function daysText(days: var): string {
        switch (days.join("")) {
        case "0123456":
            return Strings.tr("Every day")
        case "01234":
            return Strings.tr("Monday to Friday")
        case "56":
            return Strings.tr("Saturday and Sunday")
        }
        return days.length === 1 ? Strings.tr("Every %1").arg(dayNames[days[0]]) : days.map(day => dayShort[day]).join(", ")
    }

    // For alarms that ring once
    function onceIsToday(hour: int, minute: int): bool {
        const now = new Date()
        return hour * 60 + minute > now.getHours() * 60 + now.getMinutes()
    }

    function onceText(hour: int, minute: int): string {
        return onceIsToday(hour, minute) ? Strings.tr("Today") : Strings.tr("Tomorrow")
    }

    function alarmText(alarm: var): string {
        const text = alarm.snoozedUntil ? Strings.tr("Snoozed until %1").arg(timeText(alarm.snoozedUntil))
            : alarm.days.length > 0 ? daysText(alarm.days) : alarm.on ? onceText(alarm.hour, alarm.minute) : Strings.tr("Once")
        return alarm.name ? `${alarm.name} · ${text}` : text
    }

    function ringTitle(ring: var): string {
        return ring.name || (ring.kind === "timer" ? Strings.tr("Time's up") : timeText(ring.at))
    }

    function ringText(ring: var): string {
        if (ring.kind === "alarm")
            return ring.name ? timeText(ring.at) : ""
        const parts = [[Math.floor(ring.duration / 3600), "h"], [Math.floor(ring.duration / 60) % 60, "min"], [ring.duration % 60, "s"]]
        return parts.filter(part => part[0] > 0).map(part => part.join(" ")).join(" ")
    }

    function leftText(seconds: int): string {
        const hours = Math.floor(seconds / 3600)
        const text = [Math.floor(seconds / 60) % 60, seconds % 60].map(part => String(part).padStart(2, "0")).join(":")
        return hours > 0 ? `${hours}:${text}` : text
    }

    function addAlarm() {
        openEditor(0, (new Date().getHours() + 1) % 24, 0, [], "")
    }

    function editAlarm(id: int) {
        const alarm = alarms.alarms.find(item => item.id === id)
        openEditor(id, alarm.hour, alarm.minute, alarm.days, alarm.name)
    }

    function openEditor(id: int, hour: int, minute: int, days: var, name: string) {
        editId = id
        editDays = days
        nameField.text = name
        hourLoop.show(twelveHours ? hour % 12 || 12 : hour)
        minuteLoop.show(minute)
        halfList.currentIndex = hour < 12 ? 0 : 1
        editor = "alarm"
        hourLoop.forceActiveFocus()
    }

    function editHour(): int {
        return twelveHours ? hourLoop.value % 12 + halfList.currentIndex * 12 : hourLoop.value
    }

    function saveAlarm() {
        alarms.saveAlarm(editId, editHour(), minuteLoop.value, editDays, nameField.text.trim())
        editor = ""
    }

    function toggleDay(day: int) {
        editDays = editDays.includes(day) ? editDays.filter(other => other !== day) : editDays.concat([day]).sort()
    }

    function timerLeft(timer: var): int {
        return timer.paused || Math.max(0, Math.ceil((timer.endsAt - alarms.now) / 1000))
    }

    function timerText(timer: var): string {
        const text = timer.paused ? Strings.tr("Paused") : Strings.tr("Rings at %1").arg(timeText(timer.endsAt))
        return timer.name ? `${timer.name} · ${text}` : text
    }

    function addTimer() {
        timerName.text = ""
        timerHours.show(0)
        timerMinutes.show(5)
        timerSeconds.show(0)
        editor = "timer"
        timerMinutes.forceActiveFocus()
    }

    function startTimer() {
        const seconds = timerHours.value * 3600 + timerMinutes.value * 60 + timerSeconds.value
        if (seconds === 0)
            return
        alarms.runTimer(seconds, timerName.text.trim())
        editor = ""
    }

    // The theme's text colour, and the bar's font with the parts settings.font sets
    color: theme.colors.text
    font: clock.settings.font
    verticalAlignment: Text.AlignVCenter
    // Room for the timer
    leftPadding: sideways ? 0 : 2
    rightPadding: sideways ? 0 : 2 + (timeLeft.visible ? timeLeft.width + 10 : 0)
    bottomPadding: timeLeft.visible && sideways ? timeLeft.height + 4 : 0

    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: text + ", " + Strings.tr("Calendar")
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
        border.color: Qt.alpha(clock.settings.popupTextColor, 0.58)
    }

    Component.onCompleted: refresh()
    onActiveFormatChanged: refresh()
    onTimeZoneChanged: refresh()
    onRingsChanged: {
        if (rings) {
            calendar.close()
            ringWindow.appear()
        } else {
            ringWindow.leave()
        }
    }
    Component.onDestruction: {
        calendar.hide()
        ringWindow.hide()
    }

    TimeZones {
        id: zones
    }

    AlarmClock {
        id: alarms

        soundFile: clock.settings.soundFile.toString()
        soundSeconds: clock.settings.sound ? clock.settings.soundSeconds : 0
        soundInterval: clock.settings.soundInterval
    }

    Timer {
        id: tick

        onTriggered: clock.refresh()
    }

    Connections {
        target: clock.Window.window
        function onVisibleChanged() {
            if (!clock.Window.window?.visible)
                calendar.hide()
        }
        function onXChanged() { if (calendar.visible) clock.placePopup() }
        function onYChanged() { if (calendar.visible) clock.placePopup() }
    }

    Grid {
        id: timeLeft

        x: clock.sideways ? (clock.width - width) / 2 : clock.leftPadding + clock.contentWidth + 10
        y: clock.sideways ? (clock.height - height + clock.contentHeight + 4) / 2 : (clock.height - height) / 2
        visible: clock.nextTimer !== null && clock.settings.showTimeLeft
        columns: clock.sideways ? 1 : 2
        spacing: clock.sideways ? 0 : 5
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter
        opacity: clock.nextTimer?.paused ? 0.6 : 1

        Text {
            text: clock.settings.icons.timer
            textFormat: Text.PlainText
            color: clock.color
            font.family: clock.settings.iconFont.family
            font.weight: clock.settings.iconFont.weight
            font.variableAxes: clock.settings.iconFont.variableAxes
            font.pixelSize: clock.settings.iconSize
        }

        Text {
            text: clock.nextTimer ? clock.leftText(clock.timerLeft(clock.nextTimer)) : ""
            textFormat: Text.PlainText
            color: clock.color
            font: clock.font
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton)
                clock.toggleCalendar()
            else if (mouse.button === Qt.MiddleButton)
                clock.nextTimeZone()
            else
                clock.toggleFormat()
        }
    }

    PopupWindow {
        id: ringWindow

        property real reveal: 0
        // Kept while the window closes
        property var ring: ({ kind: "alarm", name: "", at: 0 })

        function appear() {
            ring = alarms.ringing
            placeRing()
            ringFade.to = 1
            ringFade.restart()
            show()
        }

        function placeRing() {
            place(clock, clock.edge, clock.settings.popupGap, "center")
        }

        function leave() {
            ringFade.to = 0
            ringFade.restart()
        }

        objectName: "ringing"
        title: ring.kind === "timer" ? Strings.tr("Timer") : Strings.tr("Alarm")
        width: clock.settings.popupWidth
        height: ringContent.implicitHeight + 32
        // Never takes focus while you type
        flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.NoDropShadowWindowHint
            | Qt.WindowDoesNotAcceptFocus
        onHeightChanged: if (visible) placeRing()

        NumberAnimation {
            id: ringFade

            target: ringWindow
            property: "reveal"
            duration: clock.reducedMotion ? 0 : to === 1 ? clock.settings.popupOpenDuration : clock.settings.popupCloseDuration
            easing.type: to === 1 ? Easing.OutCubic : Easing.InCubic
            onFinished: {
                if (to === 0)
                    ringWindow.hide()
            }
        }

        Connections {
            target: alarms
            function onRingingChanged() {
                if (clock.rings)
                    ringWindow.ring = alarms.ringing
            }
        }

        Backdrop {
            bar: ringWindow.visible ? clock.Window.window : null
            item: ringSurface
        }

        Rectangle {
            id: ringSurface
            Glass.PopupLight { systemReducedMotion: clock.reducedMotion; }

            anchors.fill: parent
            radius: clock.settings.popupRadius
            color: clock.settings.popupColor
            border.width: 1
            border.color: clock.settings.popupBorderColor
            opacity: ringWindow.reveal
            scale: 0.85 + ringWindow.reveal * 0.15
            transformOrigin: clock.edge === "bottom" ? Item.Bottom : Item.Top
            palette.active.accent: clock.settings.accentColor
            palette.inactive.accent: clock.settings.accentColor

            Control {
                x: 16
                y: 16
                width: parent.width - 32
                font: clock.settings.popupFont
                contentItem: ColumnLayout {
                    id: ringContent

                    spacing: 0

                    Row {
                        spacing: 8

                        Glyph {
                            anchors.verticalCenter: parent.verticalCenter
                            text: ringWindow.ring.kind === "timer" ? clock.settings.icons.timer : clock.settings.icons.alarm
                            font.pixelSize: 14
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: ringWindow.title
                            textFormat: Text.PlainText
                            font: clock.settings.popupSmallFont
                            color: clock.settings.popupSecondaryTextColor
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.topMargin: 8
                        objectName: "ringTitle"
                        text: clock.ringTitle(ringWindow.ring)
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                        maximumLineCount: 3
                        elide: Text.ElideRight
                        font: clock.settings.popupTitleFont
                        color: theme.colors.text
                    }

                    Text {
                        visible: text !== ""
                        objectName: "ringText"
                        text: clock.ringText(ringWindow.ring)
                        textFormat: Text.PlainText
                        font: clock.settings.popupFont
                        color: clock.settings.popupSecondaryTextColor
                    }

                    ButtonPair {
                        Layout.topMargin: 12
                        main: Strings.tr("Stop")
                        other: Strings.tr("Snooze %1 min").arg(clock.settings.snoozeMinutes)
                        onMainClicked: alarms.stop()
                        onOtherClicked: alarms.snooze(clock.settings.snoozeMinutes)
                    }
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

        readonly property var locale: clock.settings.locale ? Qt.locale(clock.settings.locale) : Qt.locale()

        function showMonth(offset: int) {
            const shown = new Date(year, month + offset, 1)
            month = shown.getMonth()
            year = shown.getFullYear()
        }

        objectName: "calendar"
        title: Strings.tr("Calendar")
        width: clock.settings.popupWidth
        height: Math.min(clock.settings.popupHeight - (clock.settings.showAlarms ? 0 : 45),
            Math.max(1, Math.min(clock.Screen.height, clock.Screen.desktopAvailableHeight) - clock.bar.height - clock.settings.popupGap - 10))
        anchor: clock
        font: clock.settings.popupFont
        theme: clock.theme
        backdropItem: surface
        enter: NumberAnimation { target: calendar; property: "reveal"; to: 1; duration: clock.reducedMotion ? 0 : clock.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: calendar; property: "reveal"; to: 0; duration: clock.reducedMotion ? 0 : clock.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onVisibleChanged: {
            if (!visible)
                reveal = 0
        }

        Rectangle {
            id: surface
            Glass.PopupLight { systemReducedMotion: clock.reducedMotion; }

            anchors.fill: parent
            radius: clock.settings.popupRadius
            color: clock.settings.popupColor
            palette.active.accent: clock.settings.accentColor
            palette.inactive.accent: clock.settings.accentColor
            border.width: 1
            border.color: clock.settings.popupBorderColor
            opacity: calendar.reveal
            scale: 0.90 + calendar.reveal * 0.10
            transformOrigin: clock.edge === "bottom" ? Item.Bottom : Item.Top

            TabBar {
                id: tabs

                objectName: "tabs"
                height: 42
                spacing: 0
                padding: 0
                topInset: 0; bottomInset: 0; leftInset: 0; rightInset: 0
                x: 8
                y: 1
                width: parent.width - 16
                visible: clock.settings.showAlarms
                // Selection follows the native TabBar instantly. Only this
                // background lens interpolates; TabButton focus and click
                // geometry and all page-state bindings remain native.
                readonly property bool reducedMotion: clock.reducedMotion
                readonly property bool traceSelection: Environment.value("PRISM_PRESS_TRACE") === "1"
                property bool tracedSelection: false
                property int tracedAlignments: 0
                property bool lensReady: false
                property rect lensFrom: Qt.rect(0,0,0,0)
                property rect lensTo: Qt.rect(0,0,0,0)
                property real lensProgress: 1
                readonly property rect paintedLens: lensBetween(lensFrom,lensTo,lensProgress,selectionLayer.width)

                function lensBetween(a,b,p,limit) {
                    p=Math.max(0,Math.min(1,p))
                    const x=a.x+(b.x-a.x)*p, y=a.y+(b.y-a.y)*p
                    const w=a.width+(b.width-a.width)*p
                    const h=a.height+(b.height-a.height)*p
                    const dx=b.x+b.width/2-a.x-a.width/2
                    const stretch=Math.min(4,Math.abs(dx)*0.032)*Math.sin(Math.PI*p)
                    const left=Math.max(0,x-(dx<0 ? stretch*0.8 : stretch*0.2))
                    const right=Math.min(limit,x+w+(dx<0 ? stretch*0.2 : stretch*0.8))
                    return Qt.rect(left,y,Math.max(0,right-left),h)
                }
                function selectedBounds() {
                    if (!selectionLayer || currentIndex<0 || currentIndex>=count) return Qt.rect(0,0,0,0)
                    const item=itemAt(currentIndex)
                    if (!item || !item.background || item.background.width<=0 || item.background.height<=0)
                        return Qt.rect(0,0,0,0)
                    // Map the actual former per-tab capsule background. It
                    // already includes the Qt style's resolved insets; do not
                    // infer them from the outer button or clamp in another plane.
                    const b=item.background
                    const p=b.mapToItem(selectionLayer,0,0)
                    return Qt.rect(p.x,p.y,b.width,b.height)
                }
                function sameBounds(a,b) {
                    return Math.abs(a.x-b.x)<0.05 && Math.abs(a.y-b.y)<0.05
                        && Math.abs(a.width-b.width)<0.05 && Math.abs(a.height-b.height)<0.05
                }
                function syncSelection(animate) {
                    const target=selectedBounds()
                    if (target.width<=0 || target.height<=0) {
                        lensReady=false
                        return
                    }
                    if (lensReady && sameBounds(lensTo,target)) {
                        if (!animate) { selectionTravel.stop();lensFrom=target;lensProgress=1 }
                        return
                    }
                    const start=paintedLens
                    selectionTravel.stop()
                    const mayGlide=animate && lensReady && !reducedMotion && visible
                        && calendar.visible && !calendar.opening && !calendar.closing && calendar.reveal>=0.995 && clock.editor===""
                        && start.width>0
                    if (mayGlide) {
                        lensFrom=start; lensTo=target; lensProgress=0
                        // Two-tab moves stay below 230ms; reversals begin at
                        // the current painted rectangle without teleports.
                        selectionTravel.duration=Math.abs(target.x-start.x)>target.width*1.35 ? 225 : 205
                        if (traceSelection && !tracedSelection) {
                            tracedSelection=true
                            console.info("Prism TabGlide: selection x"+Math.round(start.x)+" -> x"+Math.round(target.x)
                                +" ("+selectionTravel.duration+"ms)")
                        }
                        selectionTravel.start()
                    } else {
                        lensFrom=target; lensTo=target; lensProgress=1
                    }
                    lensReady=true
                }
                function snapSelectionLater() { Qt.callLater(tabs.snapSelection) }
                function snapSelection() { syncSelection(false); traceAlignment() }
                function traceAlignment() {
                    if (!traceSelection || !lensReady || lensProgress<0.999 || !calendar.visible || calendar.reveal<0.995) return
                    const bit=1<<currentIndex
                    if (tracedAlignments & bit) return
                    const item=itemAt(currentIndex)
                    if (!item || !item.contentItem) return
                    const label=item.contentItem
                    const p=label.mapToItem(selectionLayer,label.width/2,label.height/2)
                    const r=paintedLens
                    const dx=p.x-(r.x+r.width/2),dy=p.y-(r.y+r.height/2)
                    tracedAlignments |= bit
                    console.info("Prism TabGlideFix: index="+currentIndex+" dx="+dx.toFixed(2)+" dy="+dy.toFixed(2)
                        +" lens="+r.width.toFixed(2)+"x"+r.height.toFixed(2)+" contentX="+fixedTabStrip.contentX.toFixed(2))
                }

                onCurrentIndexChanged: syncSelection(true)
                onCountChanged: snapSelectionLater()
                onWidthChanged: snapSelectionLater()
                onHeightChanged: snapSelectionLater()
                onVisibleChanged: snapSelectionLater()
                onMirroredChanged: snapSelectionLater()
                onReducedMotionChanged: snapSelection()
                Component.onCompleted: snapSelectionLater()
                Connections {
                    target: calendar
                    function onVisibleChanged() { tabs.snapSelectionLater() }
                }
                Connections {
                    target: clock
                    function onEditorChanged() { tabs.snapSelectionLater() }
                }
                NumberAnimation {
                    id: selectionTravel
                    target: tabs; property: "lensProgress"; from: 0; to: 1
                    duration: 205; easing.type: Easing.OutCubic
                    onFinished: tabs.traceAlignment()
                }
                // The native styled TabBar uses a Flickable ListView with
                // ApplyRange highlight positioning. This is a fixed three-tab
                // strip: keep the native contentModel/currentIndex but remove
                // auto-scroll and flicking, so text and lens share one plane.
                contentItem: ListView {
                    id: fixedTabStrip
                    model: tabs.contentModel
                    currentIndex: tabs.currentIndex
                    orientation: ListView.Horizontal
                    layoutDirection: tabs.mirrored ? Qt.RightToLeft : Qt.LeftToRight
                    spacing: 0
                    interactive: false
                    boundsBehavior: Flickable.StopAtBounds
                    highlightRangeMode: ListView.NoHighlightRange
                    snapMode: ListView.NoSnap
                    highlightMoveDuration: 0
                    clip: true
                    onContentXChanged: tabs.snapSelectionLater()
                }
                background: Item {
                    id: selectionLayer
                    Rectangle {
                        id: selectedLens
                        objectName: "clockTabSelectionLens"
                        x: tabs.paintedLens.x; y: tabs.paintedLens.y
                        width: tabs.paintedLens.width; height: tabs.paintedLens.height
                        visible: tabs.lensReady && width>0 && height>0
                        radius: 16
                        color: Qt.alpha("#ffffff",0.14)
                        border.width: 1
                        border.color: Qt.alpha("#ffffff",0.14)
                        Accessible.ignored: true
                    }
                }


                Repeater {
                    model: [Strings.tr("Calendar"), Strings.tr("Alarms"), Strings.tr("Timer")]

                    delegate: TabButton {
                        id: glassTab
                        width: tabs.availableWidth/3
                        padding: 0
                        leftPadding: 4
                        rightPadding: 4
                        height: tabs.height
                        property bool opticalHover: true
                        property string opticalKind: "clock-tab"
                        property real opticalCornerRadius: 18
                        property real opticalInsetX: 3
                        property real opticalInsetY: 5
                        topInset: 5; bottomInset: 5; leftInset: 3; rightInset: 3
                        background: Rectangle {
                            radius: height/2
                            color: glassTab.down ? Qt.alpha("#ffffff",0.07) : "transparent"
                            border.width: glassTab.visualFocus ? 2 : 0
                            border.color: Qt.alpha("#ffffff",glassTab.visualFocus ? 0.53 : 0.14)
                        }
                        contentItem: Text {
                            text: glassTab.text
                            font: glassTab.font
                            color: clock.settings.popupTextColor
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }

                        onXChanged: tabs.snapSelectionLater()
                        onYChanged: tabs.snapSelectionLater()
                        onWidthChanged: tabs.snapSelectionLater()
                        onHeightChanged: tabs.snapSelectionLater()
                        Component.onCompleted: tabs.snapSelectionLater()

                        required property string modelData

                        text: modelData
                        font: clock.settings.popupTabFont
                        onClicked: clock.editor = ""
                    }
                }
            }

            Rectangle {
                x: 1
                y: 44
                width: parent.width - 2
                height: 1
                visible: tabs.visible
                color: clock.settings.popupDividerColor
            }

            // Calendar page
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                anchors.topMargin: clock.settings.showAlarms ? 57 : 12
                visible: clock.editor === "" && tabs.currentIndex === 0
                spacing: 8

                RowLayout {
                    spacing: 4

                    Text {
                        objectName: "title"
                        Layout.preferredHeight: 32
                        verticalAlignment: Text.AlignVCenter
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                        text: `${calendar.locale.standaloneMonthName(calendar.month)} ${calendar.year}`
                        textFormat: Text.PlainText
                        font: clock.settings.popupTitleFont
                        color: theme.colors.text
                    }

                    IconButton {
                        text: clock.settings.icons.previous
                        Accessible.name: Strings.tr("Previous month")
                        onClicked: calendar.showMonth(-1)
                    }

                    IconButton {
                        text: clock.settings.icons.next
                        Accessible.name: Strings.tr("Next month")
                        onClicked: calendar.showMonth(1)
                    }
                }

                GridLayout {
                    columns: clock.settings.showWeekNumbers ? 2 : 1
                    columnSpacing: 4
                    rowSpacing: 4

                    Item {
                        visible: clock.settings.showWeekNumbers
                    }

                    DayOfWeekRow {
                        Layout.fillWidth: true
                        locale: calendar.locale

                        delegate: Text {
                            required property string shortName

                            text: shortName
                            color: clock.settings.popupOffTextColor
                            font: clock.settings.weekdayFont
                            horizontalAlignment: Text.AlignHCenter
                        }
                    }

                    WeekNumberColumn {
                        visible: clock.settings.showWeekNumbers
                        Layout.fillHeight: true
                        month: calendar.month
                        year: calendar.year
                        locale: calendar.locale

                        delegate: Text {
                            required property int weekNumber

                            text: weekNumber
                            color: clock.settings.popupOffTextColor
                            font: clock.settings.weekNumberFont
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

                        delegate: Text {
                            id: day

                            required property var model
                            readonly property bool today: model.date.toDateString() === calendar.today.toDateString()
                            property bool opticalHover: true
                            property string opticalKind: "calendar-day"
                            property bool opticalBright: today
                            property real opticalCornerRadius: 14
                            property real opticalInsetX: Math.max(0,(width-28)/2)
                            property real opticalInsetY: Math.max(0,(height-28)/2)

                            text: model.day
                            color: today ? clock.settings.todayTextColor
                                : model.month === grid.month ? clock.settings.popupTextColor : clock.settings.popupOffTextColor
                            font: clock.settings.popupSmallFont
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter

                            Rectangle {
                                anchors.centerIn: parent
                                width: 28
                                height: 28
                                radius: 14
                                color: clock.settings.accentColor
                                visible: day.today
                                z: -1
                            }
                        }
                    }
                }
            }

            // Alarms page
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                anchors.topMargin: 59
                visible: clock.editor === "" && tabs.currentIndex === 1
                spacing: 8

                CardList {
                    objectName: "alarms"
                    rows: clock.alarmCards
                    delegate: AlarmCard {}

                    Text {
                        anchors.centerIn: parent
                        visible: parent.count === 0
                        text: Strings.tr("No alarms yet")
                        textFormat: Text.PlainText
                        font: clock.settings.popupFont
                        color: clock.settings.popupSecondaryTextColor
                    }
                }

                GlassPill {
                    Layout.fillWidth: true
                    text: Strings.tr("Add alarm")
                    primary: true
                    onClicked: clock.addAlarm()
                }
            }

            // Alarm editor
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                anchors.topMargin: 57
                visible: clock.editor === "alarm"
                spacing: 0

                Picker {
                    Loop {
                        id: hourLoop

                        name: Strings.tr("Hour")
                        model: clock.twelveHours ? 12 : 24
                        first: clock.twelveHours ? 1 : 0
                        onAccepted: clock.saveAlarm()
                    }

                    PickerLine {}

                    Loop {
                        id: minuteLoop

                        objectName: "minutes"
                        name: Strings.tr("Minute")
                        model: 60
                        onAccepted: clock.saveAlarm()
                    }

                    PickerLine {
                        visible: clock.twelveHours
                    }

                    ListView {
                        id: halfList

                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.fillHeight: true
                        visible: clock.twelveHours
                        clip: true
                        activeFocusOnTab: true
                        boundsBehavior: Flickable.StopAtBounds
                        preferredHighlightBegin: 40
                        preferredHighlightEnd: 80
                        highlightRangeMode: ListView.StrictlyEnforceRange
                        snapMode: ListView.SnapToItem
                        highlightMoveDuration: clock.reducedMotion ? 0 : 150
                        model: ["AM", "PM"]
                        Keys.onReturnPressed: clock.saveAlarm()

                        delegate: PickerRow {
                            required property string modelData
                            required property int index

                            width: ListView.view.width
                            text: modelData
                            chosen: ListView.isCurrentItem
                            onClicked: halfList.currentIndex = index
                        }
                    }
                }

                Row {
                    Layout.fillWidth: true
                    Layout.topMargin: 12
                    spacing: (width - 7 * 32) / 6

                    Repeater {
                        model: clock.dayNames

                        delegate: DayButton {}
                    }
                }

                Text {
                    Layout.topMargin: 6
                    text: clock.editDays.length > 0 ? clock.daysText(clock.editDays)
                        : clock.onceIsToday(clock.editHour(), minuteLoop.value)
                                    ? Strings.tr("Once, today") : Strings.tr("Once, tomorrow")
                    textFormat: Text.PlainText
                    font: clock.settings.popupSmallFont
                    color: clock.settings.popupSecondaryTextColor
                }

                RowLayout {
                    Layout.topMargin: 10
                    spacing: 8

                    GlassField {
                        id: nameField

                        ContextMenu.menu: null
                        Layout.fillWidth: true
                        placeholderText: Strings.tr("Name")
                        maximumLength: 100
                        onAccepted: clock.saveAlarm()
                    }

                    IconButton {
                        visible: clock.editId > 0
                        text: clock.settings.icons.remove
                        size: 14
                        Accessible.name: Strings.tr("Delete the alarm")
                        onClicked: {
                            alarms.removeAlarm(clock.editId)
                            clock.editor = ""
                        }
                    }
                }

                Item {
                    Layout.fillHeight: true
                }

                ButtonPair {
                    main: Strings.tr("Save")
                    other: Strings.tr("Cancel")
                    onMainClicked: clock.saveAlarm()
                    onOtherClicked: clock.editor = ""
                }
            }

            // Timers page
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                anchors.topMargin: 59
                visible: clock.editor === "" && tabs.currentIndex === 2
                spacing: 8

                CardList {
                    rows: alarms.timers
                    delegate: TimerCard {}

                    Text {
                        anchors.centerIn: parent
                        visible: parent.count === 0
                        text: Strings.tr("No timers yet")
                        textFormat: Text.PlainText
                        font: clock.settings.popupFont
                        color: clock.settings.popupSecondaryTextColor
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Repeater {
                        model: clock.settings.timerMinutes

                        delegate: GlassPill {
                            required property int modelData

                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            leftPadding: 0
                            rightPadding: 0
                            text: Strings.tr("%1 min").arg(modelData)
                            font: clock.settings.popupSmallFont
                            onClicked: alarms.runTimer(modelData * 60, "")
                        }
                    }
                }

                GlassPill {
                    Layout.fillWidth: true
                    text: Strings.tr("Add timer")
                    primary: true
                    onClicked: clock.addTimer()
                }
            }

            // Timer editor
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                anchors.topMargin: 57
                visible: clock.editor === "timer"
                spacing: 0

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    Repeater {
                        model: [Strings.tr("Hours"), Strings.tr("Minutes"), Strings.tr("Seconds")]

                        delegate: Text {
                            required property string modelData

                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            text: modelData
                            textFormat: Text.PlainText
                            horizontalAlignment: Text.AlignHCenter
                            font: clock.settings.popupSmallFont
                            color: clock.settings.popupSecondaryTextColor
                        }
                    }
                }

                Picker {
                    Layout.topMargin: 8

                    Loop {
                        id: timerHours

                        name: Strings.tr("Hours")
                        model: 24
                        onAccepted: clock.startTimer()
                    }

                    PickerLine {}

                    Loop {
                        id: timerMinutes

                        name: Strings.tr("Minutes")
                        model: 60
                        onAccepted: clock.startTimer()
                    }

                    PickerLine {}

                    Loop {
                        id: timerSeconds

                        name: Strings.tr("Seconds")
                        model: 60
                        onAccepted: clock.startTimer()
                    }
                }

                Item {
                    Layout.fillHeight: true
                }

                GlassField {
                    id: timerName

                    ContextMenu.menu: null
                    Layout.fillWidth: true
                    Layout.bottomMargin: 8
                    placeholderText: Strings.tr("Name")
                    maximumLength: 100
                    onAccepted: clock.startTimer()
                }

                ButtonPair {
                    main: Strings.tr("Start")
                    mainEnabled: timerHours.value + timerMinutes.value + timerSeconds.value > 0
                    other: Strings.tr("Cancel")
                    onMainClicked: clock.startTimer()
                    onOtherClicked: clock.editor = ""
                }
            }
        }
    }
}
