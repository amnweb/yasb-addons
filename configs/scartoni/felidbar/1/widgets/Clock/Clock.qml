pragma ComponentBehavior: Bound

import QtQuick
import "../../themes" as Themes
import "../../layouts" as Layouts
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar as Bars
import Yasb.Common
import Yasb.Themes
import "Holidays.js" as Holidays
import "MoonPhase.js" as MoonPhase
import "../../components"
import "../../themes/ColorSchemes"

Label {
    id: clock

    component Settings: QtObject {
        required property Theme theme

        readonly property string timePattern: {
            const mode = ColorSchemes.options.clockFormat
            const twelveHour = mode === "12h" || (mode === "auto"
                && Qt.locale().timeFormat(Locale.ShortFormat).replace(/'[^']*'/g, "").includes("h"))
            return twelveHour ? "h:mm AP" : "HH:mm"
        }
        property string format: "ddd, dd MMM " + timePattern
        property string alternateFormat: "dddd, dd MMM " + timePattern
        property string locale: ColorSchemes.localeName
        property var timeZones: []
        // The clock's text takes the bar's font, each part unless set here
        property font font
        property color accentColor: theme.colors.accent
        property color currentTimeColor: (theme as Themes.FelidbarTheme)?.clockAccent ?? accentColor
        property color todayTextColor: theme.colors.textOnAccent
        property color popupColor: theme.popup.background
        property color popupTextColor: theme.colors.text
        property color popupSecondaryColor: theme.colors.textSecondary
        property color popupCardColor: theme.colors.card
        property color holidayColor: theme.colors.warning
        // Set to BR for Brazilian national holidays.
        property string holidayRegion: ""
        property color currentDayColor: theme.colors.success
        property color reminderColor: theme.colors.critical
        property real popupRadius: 28
        property real popupGap: theme.popup.gap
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
        popupTitleFont.pixelSize: 18
        popupTitleFont.weight: Font.DemiBold
        property font hourFont
        hourFont.family: theme.popup.font.family
        hourFont.pixelSize: 42
        hourFont.weight: Font.DemiBold
    }

    required property Bars.BarBase bar
    readonly property bool showText: bar.widgetText.Clock
    property string formattedTime: ""
    readonly property bool showWeatherDivider: {
        if (clock.bar.pillFormat === true && clock.bar.weatherLinked === false)
            return false
        const widgets = (clock.bar as Layouts.TopBarServices)?.widgetPreview?.[1]
            ?? (clock.bar as Bars.Bar)?.centerSlot.widgets ?? []
        for (let index = 1; index < widgets.length; ++index) {
            if (widgets[index].name === "Clock" && widgets[index - 1].name === "Weather")
                return true
        }
        return false
    }
    readonly property int dividerInset: showWeatherDivider ? 7 : 0

    readonly property ReminderStore reminderStore: ReminderStore {}

    readonly property Theme theme: bar.theme
    function filledText(fill: color): color {
        return surfaceText(settings.todayTextColor, fill)
    }

    function surfaceText(ink: color, fill: color): color {
        return (theme as Themes.FelidbarTheme)?.readableText(ink, fill) ?? ink
    }

    readonly property Settings settings: Settings {
        theme: clock.theme
        onLocaleChanged: clock.refresh()
    }

    property bool showAlternate: false
    property int timeZoneIndex: 0
    property bool keyboardActivation: false

    readonly property string activeFormat: bar.compactLabels ? (showAlternate ? "dd MMM" : settings.timePattern)
        : showAlternate ? settings.alternateFormat : settings.format
    readonly property string timeZone: settings.timeZones.length > 0
        ? settings.timeZones[timeZoneIndex % settings.timeZones.length] : ""
    readonly property string edge: bar.edge

    function nextTick(): int {
        const time = new Date()
        if (activeFormat.includes("s"))
            return 1000 - time.getMilliseconds()
        return 60000 - time.getSeconds() * 1000 - time.getMilliseconds()
    }

    function currentCivilDay(): date {
        const datePart = zones.format(timeZone, "yyyy-M-d", "C")
        const [year, month, day] = datePart.split("-").map(Number)
        const date = new Date(year, month - 1, day, 12)
        return Number.isNaN(date.getTime()) ? new Date() : date
    }

    function isoWeek(date: date): int {
        // The Thursday determines the ISO week-year; UTC avoids daylight-saving shifts.
        const thursday = new Date(Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()))
        thursday.setUTCDate(thursday.getUTCDate() + 4 - (thursday.getUTCDay() || 7))
        return Math.floor((thursday.getTime() - Date.UTC(thursday.getUTCFullYear(), 0, 1)) / 604800000) + 1
    }

    function refresh() {
        const verticalFormat = showAlternate ? "dd\nMM" : settings.timePattern.replace(":", "\n").replace(" AP", "\nAP")
        formattedTime = zones.format(timeZone, bar.vertical ? verticalFormat : activeFormat, settings.locale)
        if (calendar.visible)
            calendar.refreshNow()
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
        calendar.refreshNow()
        calendar.showToday()
        reminderStore.load()
        calendar.remindersExpanded = false
        calendar.holidaysExpanded = false
        calendar.daysActive = true
        calendarScroll.contentY = 0
        placePopup()
        calendar.open()
    }

    function restoreBarActivation() {
        if (keyboardActivation && clock.Window.window)
            clock.Window.window.flags |= Qt.WindowDoesNotAcceptFocus
        keyboardActivation = false
    }

    function placePopup() {
        if (calendar.manuallyPositioned)
            return
        const start = mapToGlobal(0, 0)
        const center = bar.mapToGlobal(bar.width / 2, bar.height / 2)
        // Center along the bar while keeping the clock as the click anchor.
        calendar.horizontalOffset = bar.vertical ? 0 : center.x - start.x - width / 2
        calendar.verticalOffset = bar.vertical ? center.y - start.y - height / 2 : 0
        calendar.place(clock, edge, settings.popupGap, "center")
    }

    color: clockHover.color
    text: showText ? formattedTime : "\ue935"
    font: showText ? clock.settings.font : theme.bar.iconFont
    verticalAlignment: Text.AlignVCenter
    horizontalAlignment: bar.vertical ? Text.AlignHCenter : Text.AlignLeft
    leftPadding: bar.vertical ? 0 : (showText ? 22 : 0) + dividerInset
    topPadding: bar.vertical ? dividerInset : 0
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: ColorSchemes.translate("format.dotSeparated")
        .arg(ColorSchemes.translate("calendar.calendar")).arg(formattedTime)
    Accessible.expanded: calendar.visible
    Accessible.onPressAction: toggleCalendar()
    Keys.onReturnPressed: toggleCalendar()
    Keys.onEnterPressed: toggleCalendar()
    Keys.onSpacePressed: toggleCalendar()

    Rectangle {
        anchors.fill: parent
        anchors.leftMargin: clock.bar.vertical ? 0 : clock.dividerInset
        anchors.topMargin: 3
        anchors.bottomMargin: 3
        visible: clock.activeFocus && clock.Window.active
        color: "transparent"
        radius: height / 2
        border.color: clock.theme.colors.text
        border.width: 1
    }

    Rectangle {
        anchors.left: clock.bar.vertical ? undefined : parent.left
        anchors.horizontalCenter: clock.bar.vertical ? parent.horizontalCenter : undefined
        anchors.top: clock.bar.vertical ? parent.top : undefined
        anchors.verticalCenter: clock.bar.vertical ? undefined : parent.verticalCenter
        visible: clock.showWeatherDivider
        width: clock.bar.vertical ? 16 : 1
        height: clock.bar.vertical ? 1 : 16
        color: Qt.alpha(clock.settings.accentColor, 0.30)
    }

    Text {
        anchors.left: parent.left
        anchors.leftMargin: clock.dividerInset
        anchors.verticalCenter: parent.verticalCenter
        text: "\ue935"
        visible: !clock.bar.vertical && clock.showText
        color: clockHover.color
        font: clock.theme.bar.iconFont
        Accessible.ignored: true

        BarIconHover {
            id: clockHover
            theme: clock.theme
            baseColor: clock.settings.accentColor
            hovered: clockArea.containsMouse
        }
    }

    Component.onCompleted: refresh()
    onActiveFormatChanged: refresh()
    onTimeZoneChanged: refresh()
    Component.onDestruction: {
        restoreBarActivation()
        calendar.hide()
    }

    TimeZones {
        id: zones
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
        function onActiveChanged() {
            if (!clock.Window.active)
                clock.restoreBarActivation()
        }
        function onXChanged() { if (calendar.visible) clock.placePopup() }
        function onYChanged() { if (calendar.visible) clock.placePopup() }
    }

    Connections {
        target: clock.bar
        function onWidthChanged() { if (calendar.visible) clock.placePopup() }
        function onHeightChanged() { if (calendar.visible) clock.placePopup() }
    }

    MouseArea {
        id: clockArea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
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

    BarInfoToolTip {
        id: calendarTip

        property date today: new Date()
        property var nextReminder: null
        readonly property var holiday: Holidays.onDate(today, clock.settings.holidayRegion)
        readonly property string moonPhase: MoonPhase.forDate(today)
        readonly property string alternateZone: clock.settings.timeZones.find(zone => zone !== "" && zone !== clock.timeZone) ?? ""

        bar: clock.bar
        anchorItem: clock.bar
        hoverRequested: clockArea.containsMouse && !clockArea.pressed && !calendar.visible
        width: Math.min(Math.ceil(summary.implicitWidth + leftPadding + rightPadding),
            maximumWidth, clock.bar.Screen.width - 16)
        horizontalPadding: 10
        verticalPadding: 8
        text: ColorSchemes.translate("calendar.calendar")
        onAboutToShow: {
            today = clock.currentCivilDay()
            if (!clock.reminderStore.load()) {
                nextReminder = null
                return
            }
            const now = zones.format(clock.timeZone, "yyyy-MM-dd HH:mm", "C")
                || Qt.formatDateTime(new Date(), "yyyy-MM-dd HH:mm")
            nextReminder = clock.reminderStore.entries.filter(entry => !entry.done && `${entry.date} ${entry.time}` >= now)
                .sort((a, b) => `${a.date} ${a.time}`.localeCompare(`${b.date} ${b.time}`))[0] ?? null
        }

        contentItem: ColumnLayout {
            id: summary

            spacing: 4

            PopupText {
                text: calendarTip.text
                font.weight: Font.DemiBold
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    Layout.preferredWidth: Math.max(34, dayNumber.implicitWidth + 12)
                    Layout.preferredHeight: Math.max(34, dayNumber.implicitHeight + 4)
                    radius: 11
                    color: Qt.tint(clock.settings.popupColor, Qt.alpha(clock.settings.currentTimeColor, 0.18))

                    PopupText {
                        id: dayNumber

                        anchors.centerIn: parent
                        text: ColorSchemes.locale.toString(calendarTip.today, "d")
                        font.pixelSize: 22
                        font.weight: Font.DemiBold
                        color: clock.surfaceText(clock.settings.currentTimeColor, parent.color)
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    PopupText {
                        Layout.fillWidth: true
                        text: ColorSchemes.locale.toString(calendarTip.today, "MMMM yyyy")
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }

                    PopupText {
                        Layout.fillWidth: true
                        text: ColorSchemes.translate("format.dotSeparated")
                            .arg(ColorSchemes.locale.standaloneDayName(calendarTip.today.getDay() || 7))
                            .arg(ColorSchemes.translate("calendar.isoWeek").arg(clock.isoWeek(calendarTip.today)))
                        font: clock.settings.popupSmallFont
                        color: clock.settings.popupSecondaryColor
                        elide: Text.ElideRight
                    }
                }
            }

            BarInfoBadge {
                theme: clock.theme
                glyph: "\ue51c"
                tone: clock.settings.currentTimeColor
                text: ColorSchemes.translate("calendar.moon." + calendarTip.moonPhase)
            }

            BarInfoBadge {
                theme: clock.theme
                visible: !!calendarTip.holiday
                glyph: "\ue153"
                tone: clock.settings.holidayColor
                text: calendarTip.holiday ? ColorSchemes.translate(calendarTip.holiday.nameKey) : ""
            }

            PopupText {
                Layout.fillWidth: true
                visible: calendarTip.alternateZone !== ""
                text: visible ? ColorSchemes.translate("format.dotSeparated")
                    .arg(calendarTip.alternateZone.split("/").pop().replace(/_/g, " "))
                    .arg(zones.format(calendarTip.alternateZone, clock.settings.timePattern, clock.settings.locale)) : ""
                font: clock.settings.popupSmallFont
                color: clock.settings.popupSecondaryColor
                elide: Text.ElideRight
            }

            PopupText {
                Layout.fillWidth: true
                visible: text !== ""
                text: calendarTip.nextReminder?.title ?? clock.reminderStore.error
                elide: Text.ElideRight
                font.weight: calendarTip.nextReminder ? Font.DemiBold : Font.Normal
            }

            PopupText {
                Layout.fillWidth: true
                visible: !!calendarTip.nextReminder
                text: calendarTip.nextReminder ? ColorSchemes.translate("format.dotSeparated")
                    .arg(ColorSchemes.locale.toString(clock.reminderStore.readDate(calendarTip.nextReminder.date),
                        ColorSchemes.translate("calendar.weekdayDateFormat"))).arg(calendarTip.nextReminder.time) : ""
                font: clock.settings.popupSmallFont
                color: clock.settings.popupSecondaryColor
                elide: Text.ElideRight
            }
        }
    }

    HoverHandler { id: triggerHover }

    Hotkey {
        keys: "ctrl+alt+shift+b"
        onActivated: {
            const window = clock.Window.window
            if (!window)
                return
            // The normal bar does not take focus away from the foreground app.
            if (!clock.keyboardActivation) {
                clock.keyboardActivation = true
                window.flags |= Qt.WindowDoesNotAcceptFocus
                window.flags &= ~Qt.WindowDoesNotAcceptFocus
            }
            window.requestActivate()
            clock.forceActiveFocus(Qt.ShortcutFocusReason)
            verifyKeyboardActivation.restart()
        }
    }

    Timer {
        id: verifyKeyboardActivation
        interval: 400
        onTriggered: {
            if (!clock.Window.active)
                clock.restoreBarActivation()
        }
    }

    component PopupText: Text {
        textFormat: Text.PlainText
        color: clock.settings.popupTextColor
        font: clock.settings.popupFont
    }

    component CalendarButton: Button {
        id: control

        property color tone: clock.settings.accentColor
        property bool filled: false
        property string leadingGlyph: ""
        property string trailingGlyph: ""
        readonly property color fill: !enabled ? clock.settings.popupCardColor : filled ? tone
            : Qt.tint(clock.settings.popupColor, Qt.alpha(tone, down ? 0.29 : hovered ? 0.24 : 0.13))
        readonly property color ink: !enabled ? clock.theme.colors.textDisabled
            : filled ? clock.filledText(fill) : clock.surfaceText(tone, fill)

        implicitWidth: Math.max(34, implicitContentWidth + leftPadding + rightPadding)
        implicitHeight: 34
        leftPadding: 10
        rightPadding: 10
        topPadding: 0
        bottomPadding: 0
        font: clock.settings.popupFont
        HoverHandler { cursorShape: Qt.PointingHandCursor }

        contentItem: Item {
            implicitWidth: buttonContents.implicitWidth
            implicitHeight: buttonContents.implicitHeight

            Row {
                id: buttonContents
                anchors.centerIn: parent
                spacing: 4

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: control.leadingGlyph !== ""
                    text: control.leadingGlyph
                    font.family: clock.theme.popup.iconFont.family
                    font.pixelSize: 14
                    color: control.ink
                    Accessible.ignored: true
                }

                PopupText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: control.text
                    font: control.font
                    color: control.ink
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: control.trailingGlyph !== ""
                    text: control.trailingGlyph
                    font.family: clock.theme.popup.iconFont.family
                    font.pixelSize: 14
                    color: control.ink
                }
            }
        }
        background: Rectangle {
            radius: control.down ? 10 : height / 2
            color: control.fill
            border.width: control.visualFocus ? 1 : 0
            border.color: control.filled ? clock.filledText(control.tone) : control.tone
            Behavior on radius { NumberAnimation { duration: 120 } }
        }
    }

    component ReminderField: TextField {
        id: field

        Layout.fillWidth: true
        implicitHeight: 34
        leftPadding: 10
        rightPadding: 10
        topPadding: 0
        bottomPadding: 0
        font: clock.settings.popupFont
        color: clock.settings.popupTextColor
        placeholderTextColor: clock.settings.popupSecondaryColor
        selectByMouse: true
        background: Rectangle {
            radius: 12
            color: clock.settings.popupColor
            border.width: field.activeFocus ? 1 : 0
            border.color: clock.settings.accentColor
        }
    }

    component ReminderMenuItem: MenuItem {
        id: action

        property color tone: clock.settings.popupTextColor

        implicitHeight: 34
        leftPadding: 12
        rightPadding: 12
        topPadding: 0
        bottomPadding: 0

        contentItem: PopupText {
            text: action.text
            color: action.tone
            verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle {
            radius: 10
            color: action.highlighted ? clock.theme.colors.controlHover : "transparent"
        }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
    }

    MovableBackdropPopup {
        id: calendar
        dragHandle: clockCard
        Component.onCompleted: Qt.callLater(() => {
            hoverPreview = (clock.bar as Layouts.PopupWatchingBar)?.watchPopup(calendar, () => clock.toggleCalendar(),
                () => triggerHover.hovered, () => panelHover.hovered, null) ?? null
        })
        property Layouts.PopupHoverPreview hoverPreview
        property real reveal: 0
        property string currentTime: ""
        property date today: new Date()
        property date selected: new Date()
        property int month: today.getMonth()
        property int year: today.getFullYear()
        property bool holidaysExpanded: false
        property bool remindersExpanded: false
        property bool editingReminder: false
        property var pendingRemoval: null
        property string editingId: ""

        readonly property var locale: clock.settings.locale ? Qt.locale(clock.settings.locale) : Qt.locale()
        readonly property int leadingDays: (new Date(year, month, 1, 12).getDay() - locale.firstDayOfWeek + 7) % 7
        readonly property int monthDays: new Date(year, month + 1, 0, 12).getDate()
        readonly property int weekCount: Math.ceil((leadingDays + monthDays) / 7)
        property bool daysActive: false
        readonly property var monthHolidays: Holidays.forMonth(year, month, clock.settings.holidayRegion)
        readonly property var selectedHoliday: Holidays.onDate(selected, clock.settings.holidayRegion)
        readonly property string selectedMoonPhase: MoonPhase.forDate(selected)
        readonly property var reminders: clock.reminderStore.forDate(clock.reminderStore.dateKey(selected))
        readonly property date reminderDate: Date.fromLocaleDateString(Qt.locale("C"), dateField.text, "dd/MM/yyyy")
        readonly property bool validReminder: titleField.text.trim() !== ""
            && clock.reminderStore.validTime(timeField.text) && Qt.formatDate(reminderDate, "dd/MM/yyyy") === dateField.text
            && dateField.text !== ""

        onRemindersChanged: {
            reminderMenu.close()
            pendingRemoval = null
        }
        onRemindersExpandedChanged: {
            if (!remindersExpanded) {
                reminderMenu.close()
                pendingRemoval = null
            }
        }

        function openReminderMenu(button: Item, entry: var) {
            if (reminderMenu.visible && reminderMenu.entry.id === entry.id) {
                reminderMenu.close()
                return
            }
            const top = button.mapToItem(surface, button.width, 0)
            const below = top.y + button.height + 4
            const bottom = surface.height - reminderMenu.implicitHeight - 8
            reminderMenu.entry = entry
            reminderMenu.x = Math.max(8, Math.min(top.x - reminderMenu.implicitWidth,
                surface.width - reminderMenu.implicitWidth - 8))
            reminderMenu.y = Math.max(8, below <= bottom ? below : top.y - reminderMenu.implicitHeight - 4)
            reminderMenu.open()
        }

        function showLowerContent() {
            if (visible)
                calendarScroll.contentY = Math.max(0, calendarScroll.contentHeight - calendarScroll.height)
        }

        function openReminder(entry: var) {
            reminderMenu.close()
            pendingRemoval = null
            if (hoverPreview?.openedByHover) {
                hoverPreview.dismissForClick(calendar)
                clock.placePopup()
                open()
            }
            editingId = entry?.id ?? ""
            titleField.text = entry?.title ?? ""
            dateField.text = Qt.formatDate(entry ? clock.reminderStore.readDate(entry.date) : selected, "dd/MM/yyyy")
            timeField.text = entry?.time ?? "09:00"
            editingReminder = true
            Qt.callLater(() => {
                if (visible && editingReminder) {
                    showLowerContent()
                    titleField.forceActiveFocus()
                    titleField.cursorPosition = titleField.length
                }
            })
        }

        function saveReminder() {
            if (!validReminder)
                return
            const key = clock.reminderStore.dateKey(reminderDate)
            if (clock.reminderStore.save(editingId, titleField.text.trim(), key, timeField.text)) {
                // Preserve the civil date when moving from the typed field to the local month grid.
                const [year, month, day] = key.split("-").map(Number)
                const date = new Date(2000, 0, 1, 12)
                date.setFullYear(year, month - 1, day)
                selectDate(date)
                closeReminderEditor()
            }
        }

        function closeReminderEditor() {
            editingReminder = false
            editingId = ""
        }

        function refreshNow() {
            const date = clock.currentCivilDay()
            currentTime = zones.format(clock.timeZone, clock.settings.timePattern, clock.settings.locale)
            if (!isToday(date)) {
                const followedToday = isToday(selected)
                today = date
                if (followedToday)
                    showToday()
            }
        }

        function showMonth(offset: int) {
            const shown = new Date(year, month + offset, 1)
            month = shown.getMonth()
            year = shown.getFullYear()
            selected = new Date(year, month, 1, 12)
        }

        function selectDate(date: date) {
            const localDate = new Date(date.getTime())
            localDate.setHours(12, 0, 0, 0)
            selected = localDate
            month = selected.getMonth()
            year = selected.getFullYear()
            if (reminders.length > 0 && !holidaysExpanded)
                remindersExpanded = true
        }

        function showToday() {
            selectDate(today)
        }

        function isToday(date: date): bool {
            return date.getFullYear() === today.getFullYear()
                && date.getMonth() === today.getMonth()
                && date.getDate() === today.getDate()
        }

        objectName: "calendar"
        title: ColorSchemes.translate("calendar.calendar")
        width: Math.min(360, clock.Screen.width - 16)
        height: Math.min(calendarScroll.contentHeight, clock.Screen.desktopAvailableHeight - 24
            - (clock.edge === "top" || clock.edge === "bottom" ? clock.bar.height : 0))
        anchor: clock
        font: clock.settings.popupFont
        theme: clock.theme
        backdropItem: surface
        enter: NumberAnimation { target: calendar; property: "reveal"; to: 1; duration: clock.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: calendar; property: "reveal"; to: 0; duration: clock.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onVisibleChanged: {
            if (!visible) {
                reveal = 0
                reminderMenu.close()
                pendingRemoval = null
                closeReminderEditor()
                daysActive = false
            }
        }
        onHeightChanged: { if (visible) clock.placePopup() }
        onWidthChanged: { if (visible) clock.placePopup() }

        Rectangle {
            id: surface
            HoverHandler { id: panelHover }
            anchors.fill: parent
            radius: (clock.theme as Themes.FelidbarTheme)?.popupCornerRadius ?? clock.settings.popupRadius
            border.width: (clock.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
            border.color: clock.theme.popup.border
            color: ColorSchemes.popupSurface(clock.settings.popupColor)
            clip: true
            opacity: calendar.reveal
            scale: 0.85 + calendar.reveal * 0.15
            transformOrigin: clock.edge === "bottom" ? Item.Bottom : Item.Top

            Menu {
                id: reminderMenu

                property var entry: null

                popupType: Popup.Item
                focus: true
                padding: 6
                spacing: 2
                topInset: 0
                leftInset: 0
                rightInset: 0
                bottomInset: 0
                closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
                background: Rectangle {
                    implicitWidth: 144
                    radius: 16
                    color: clock.settings.popupCardColor
                    border.width: (clock.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
                    border.color: clock.theme.colors.cardBorder
                }

                ReminderMenuItem {
                    text: ColorSchemes.translate("common.edit")
                    onTriggered: calendar.openReminder(reminderMenu.entry)
                }
                ReminderMenuItem {
                    text: ColorSchemes.translate("common.delete")
                    tone: clock.settings.reminderColor
                    onTriggered: {
                        calendar.pendingRemoval = reminderMenu.entry
                        reminderMenu.close()
                        Qt.callLater(calendar.showLowerContent)
                    }
                }
            }

            Flickable {
                id: calendarScroll
                anchors.fill: parent
                contentWidth: width
                contentHeight: popupContent.implicitHeight + 24
                boundsBehavior: Flickable.StopAtBounds
                flickableDirection: Flickable.VerticalFlick
                onContentYChanged: reminderMenu.close()
                ScrollBar.vertical: ThemedScrollBar { ink: clock.settings.popupSecondaryColor }

                ColumnLayout {
                    id: popupContent
                    x: 12
                    y: 12
                    width: calendarScroll.width - 24
                    spacing: 8

                    Rectangle {
                        id: clockCard

                        Layout.fillWidth: true
                        implicitHeight: clockFace.implicitHeight + 20
                        radius: 22
                        color: clock.settings.popupCardColor

                        RowLayout {
                            id: clockFace
                            anchors.fill: parent
                            anchors.margins: 10
                            anchors.leftMargin: 16
                            anchors.rightMargin: 14
                            spacing: 12

                            PopupText {
                                text: calendar.currentTime
                                font: clock.settings.hourFont
                                // The Material theme provides the optional contrast adjustment.
                                color: (clock.theme as Themes.FelidbarTheme)?.adjustContrast(clock.settings.currentTimeColor, clockCard.color,
                                    clock.settings.popupTextColor) ?? clock.settings.currentTimeColor
                            }

                            Rectangle {
                                Layout.preferredWidth: 1
                                Layout.preferredHeight: 38
                                color: clock.theme.colors.divider
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                PopupText {
                                    text: ColorSchemes.translate("common.now")
                                    color: clock.settings.popupSecondaryColor
                                    font: clock.settings.popupSmallFont
                                }
                                PopupText {
                                    Layout.fillWidth: true
                                    text: calendar.locale.toString(calendar.today, "dddd")
                                    font: clock.settings.popupTitleFont
                                    elide: Text.ElideRight
                                }
                                PopupText {
                                    Layout.fillWidth: true
                                    text: calendar.locale.toString(calendar.today, ColorSchemes.translate("calendar.fullDateFormat"))
                                    color: clock.settings.popupSecondaryColor
                                    wrapMode: Text.WordWrap
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: monthPanel.implicitHeight + 20
                        radius: 20
                        color: clock.settings.popupCardColor

                        ColumnLayout {
                            id: monthPanel
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 4

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 4

                                Rectangle {
                                    Layout.preferredWidth: 28
                                    Layout.preferredHeight: 28
                                    radius: 9
                                    color: clock.theme.colors.controlHover

                                    Text {
                                        anchors.centerIn: parent
                                        text: "\ue935"
                                        font.family: clock.theme.popup.iconFont.family
                                        font.pixelSize: 17
                                        color: clock.settings.popupTextColor
                                        Accessible.ignored: true
                                    }
                                }

                                PopupText {
                                    Layout.fillWidth: true
                                    Layout.minimumWidth: 0
                                    text: ColorSchemes.translate("calendar.monthYear").arg(calendar.locale.standaloneMonthName(calendar.month)).arg(calendar.year)
                                    font: clock.settings.popupTitleFont
                                    wrapMode: Text.Wrap
                                }
                                CalendarButton {
                                    text: ColorSchemes.translate("common.today")
                                    filled: true
                                    tone: clock.settings.currentDayColor
                                    Accessible.name: ColorSchemes.translate("calendar.backToToday")
                                    onClicked: calendar.showToday()
                                }
                                CalendarButton {
                                    text: "\ue5cb"
                                    leftPadding: 7
                                    rightPadding: 7
                                    font.family: clock.theme.popup.iconFont.family
                                    font.pixelSize: 20
                                    Accessible.name: ColorSchemes.translate("common.previousMonth")
                                    onClicked: calendar.showMonth(-1)
                                }
                                CalendarButton {
                                    text: "\ue5cc"
                                    leftPadding: 7
                                    rightPadding: 7
                                    font.family: clock.theme.popup.iconFont.family
                                    font.pixelSize: 20
                                    Accessible.name: ColorSchemes.translate("common.nextMonth")
                                    onClicked: calendar.showMonth(1)
                                }
                            }

                            DayOfWeekRow {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 20
                                Layout.topMargin: 3
                                locale: calendar.locale
                                spacing: grid.columnSpacing

                                delegate: PopupText {
                                    required property string shortName
                                    text: shortName
                                    color: clock.settings.popupTextColor
                                    font: clock.settings.popupSmallFont
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter

                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: parent.width - 4
                                        height: 18
                                        radius: height / 2
                                        z: -1
                                        color: clock.theme.colors.controlHover
                                    }
                                }
                            }

                            GridLayout {
                                id: grid

                                Layout.fillWidth: true
                                columns: 7
                                uniformCellWidths: true
                                columnSpacing: 2
                                rowSpacing: 2

                                Repeater {
                                    model: calendar.daysActive ? calendar.weekCount * 7 : 0

                                    delegate: DayButton {
                                        date: new Date(calendar.year, calendar.month, index + 1 - calendar.leadingDays, 12)
                                    }
                                }

                                component DayButton: Button {
                                    id: day
                                    required property int index
                                    required property date date
                                    readonly property bool inMonth: date.getMonth() === calendar.month
                                    readonly property bool today: calendar.isToday(date)
                                    readonly property bool selectedDay: date.getTime() === calendar.selected.getTime()
                                    readonly property var holiday: inMonth ? Holidays.onDate(date, clock.settings.holidayRegion) : null
                                    readonly property bool hasReminder: inMonth
                                        && (clock.reminderStore.pendingDays[clock.reminderStore.dateKey(date)] ?? false)
                                    readonly property color selectionTone: today
                                        ? clock.settings.currentDayColor : clock.settings.accentColor
                                    readonly property color selectionInk: clock.filledText(selectionTone)

                                    Layout.fillWidth: true
                                    Layout.minimumWidth: 0
                                    implicitHeight: 28
                                    text: date.getDate()
                                    font: clock.settings.popupFont
                                    leftPadding: 0
                                    rightPadding: 0
                                    topPadding: 0
                                    bottomPadding: 0
                                    Accessible.name: calendar.locale.toString(date, ColorSchemes.translate("calendar.weekdayDateFormat"))
                                        + (today ? ColorSchemes.translate("calendar.todaySuffix") : "") + (holiday ? `, ${ColorSchemes.translate(holiday.nameKey)}` : "")
                                        + (hasReminder ? ColorSchemes.translate("calendar.remindersSuffix") : "")
                                    Accessible.selected: selectedDay
                                    onClicked: calendar.selectDate(date)
                                    HoverHandler { cursorShape: Qt.PointingHandCursor }

                                    contentItem: PopupText {
                                        text: day.text
                                        color: day.selectedDay ? day.selectionInk
                                            : day.holiday ? clock.settings.holidayColor : clock.settings.popupTextColor
                                        opacity: day.inMonth ? 1 : 0.40
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                        bottomPadding: day.holiday || day.hasReminder ? 4 : 0
                                    }
                                    background: Item {
                                        Rectangle {
                                            anchors.centerIn: parent
                                            width: Math.min(parent.width, day.selectedDay ? 38 : 30)
                                            height: parent.height
                                            radius: day.down ? 8 : height / 2
                                            color: day.selectedDay ? day.selectionTone
                                                : day.down ? clock.theme.colors.controlPressed
                                                : day.hovered ? clock.theme.colors.controlHover : "transparent"
                                            border.width: day.visualFocus ? 2 : day.today && !day.selectedDay ? 1 : 0
                                            border.color: day.selectedDay ? day.selectionInk
                                                : day.visualFocus ? clock.settings.popupTextColor : day.selectionTone
                                        }
                                        Row {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            anchors.bottom: parent.bottom
                                            anchors.bottomMargin: 2
                                            spacing: 3

                                            Rectangle {
                                                visible: !!day.holiday
                                                width: 4
                                                height: width
                                                radius: width / 2
                                                color: day.selectedDay ? day.selectionInk : clock.settings.holidayColor
                                            }
                                            Rectangle {
                                                visible: day.hasReminder
                                                width: 6
                                                height: 3
                                                anchors.verticalCenter: parent.verticalCenter
                                                radius: height / 2
                                                color: day.selectedDay ? day.selectionInk : clock.settings.reminderColor
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        id: selectedCard

                        Layout.fillWidth: true
                        implicitHeight: dateDetails.implicitHeight + 16
                        radius: 16
                        color: calendar.selectedHoliday
                            ? Qt.tint(clock.settings.popupColor, Qt.alpha(clock.settings.holidayColor, 0.14))
                            : clock.settings.popupCardColor

                        RowLayout {
                            id: dateDetails
                            anchors.fill: parent
                            anchors.margins: 8
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 9

                            Rectangle {
                                Layout.preferredWidth: 32
                                Layout.preferredHeight: 32
                                radius: 10
                                color: clock.theme.colors.controlHover

                                Text {
                                    anchors.centerIn: parent
                                    text: calendar.selectedHoliday ? "\ue153" : "\ue935"
                                    font.family: clock.theme.popup.iconFont.family
                                    font.pixelSize: 18
                                    color: clock.settings.popupTextColor
                                    Accessible.ignored: true
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                spacing: 2

                                PopupText {
                                    Layout.fillWidth: true
                                    text: calendar.locale.toString(calendar.selected, ColorSchemes.translate("calendar.weekdayDateFormat"))
                                    font.weight: Font.DemiBold
                                    wrapMode: Text.Wrap
                                }
                                PopupText {
                                    Layout.fillWidth: true
                                    text: calendar.selectedHoliday
                                        ? `${ColorSchemes.translate(calendar.selectedHoliday.nameKey)} · ${ColorSchemes.translate(calendar.selectedHoliday.scopeKey)}`
                                        : ColorSchemes.translate("calendar.noHolidayOnThisDate")
                                    color: calendar.selectedHoliday
                                        ? clock.surfaceText(clock.settings.holidayColor, selectedCard.color)
                                        : clock.settings.popupSecondaryColor
                                    font: clock.settings.popupSmallFont
                                    wrapMode: Text.Wrap
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: moonDetails.implicitHeight + 12
                        radius: 16
                        color: clock.settings.popupCardColor

                        RowLayout {
                            id: moonDetails
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 9

                            Rectangle {
                                Layout.preferredWidth: 32
                                Layout.preferredHeight: 32
                                radius: 10
                                color: clock.theme.colors.controlHover

                                Text {
                                    anchors.centerIn: parent
                                    text: "\ue51c"
                                    font.family: clock.theme.popup.iconFont.family
                                    font.pixelSize: 18
                                    color: clock.settings.popupTextColor
                                    Accessible.ignored: true
                                }
                            }

                            PopupText {
                                Layout.fillWidth: true
                                text: ColorSchemes.translate("calendar.moonPhase")
                                color: clock.settings.popupSecondaryColor
                                wrapMode: Text.Wrap
                            }

                            PopupText {
                                text: ColorSchemes.translate("calendar.moon." + calendar.selectedMoonPhase)
                                font.weight: Font.DemiBold
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        uniformCellSizes: true

                        CalendarButton {
                            Layout.fillWidth: true
                            tone: clock.settings.reminderColor
                            text: ColorSchemes.translate("calendar.reminders").arg(calendar.reminders.length)
                            leadingGlyph: "\ue7f5"
                            trailingGlyph: calendar.remindersExpanded ? "\ue5ce" : "\ue5cf"
                            font: clock.settings.popupSmallFont
                            Accessible.expanded: calendar.remindersExpanded
                            enabled: !calendar.editingReminder
                            onClicked: {
                                calendar.remindersExpanded = !calendar.remindersExpanded
                                if (calendar.remindersExpanded) {
                                    calendar.holidaysExpanded = false
                                    Qt.callLater(calendar.showLowerContent)
                                }
                            }
                        }
                        CalendarButton {
                            Layout.fillWidth: true
                            tone: clock.settings.holidayColor
                            visible: clock.settings.holidayRegion !== ""
                            text: ColorSchemes.translate("calendar.holidaysThisMonth").arg(calendar.monthHolidays.length)
                            leadingGlyph: "\ue153"
                            trailingGlyph: calendar.holidaysExpanded ? "\ue5ce" : "\ue5cf"
                            font: clock.settings.popupSmallFont
                            Accessible.expanded: calendar.holidaysExpanded
                            enabled: !calendar.editingReminder
                            Accessible.name: calendar.holidaysExpanded
                                ? ColorSchemes.translate("calendar.hideThisMonthsHolidays") : ColorSchemes.translate("calendar.showThisMonthsHolidays")
                            onClicked: {
                                calendar.holidaysExpanded = !calendar.holidaysExpanded
                                if (calendar.holidaysExpanded) {
                                    calendar.remindersExpanded = false
                                    Qt.callLater(calendar.showLowerContent)
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        visible: !calendar.holidaysExpanded && !calendar.editingReminder

                        PopupText {
                            Layout.fillWidth: true
                            text: calendar.reminders.length === 0 ? ColorSchemes.translate("calendar.noRemindersOnThisDay")
                                : ColorSchemes.translate("calendar.remindersForThisDay")
                            color: clock.settings.popupSecondaryColor
                            font: clock.settings.popupSmallFont
                            wrapMode: Text.Wrap
                        }
                        CalendarButton {
                            text: ColorSchemes.translate("calendar.reminder")
                            leadingGlyph: "\ue145"
                            Accessible.name: ColorSchemes.translate("calendar.addReminder")
                            tone: clock.settings.reminderColor
                            enabled: clock.reminderStore.readable
                            onClicked: {
                                calendar.remindersExpanded = true
                                calendar.openReminder(null)
                            }
                        }
                    }

                    ListView {
                        id: reminderList
                        visible: calendar.remindersExpanded && !calendar.editingReminder && count > 0
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.min(count, 3) * 34 + Math.max(0, Math.min(count, 3) - 1) * spacing
                        clip: true
                        spacing: 4
                        boundsBehavior: Flickable.StopAtBounds
                        ScrollBar.vertical: ThemedScrollBar { ink: clock.settings.popupSecondaryColor }
                        onContentYChanged: reminderMenu.close()
                        onModelChanged: positionViewAtBeginning()
                        model: calendar.reminders

                        delegate: RowLayout {
                            id: reminderRow
                            required property var modelData
                            width: reminderList.width
                            height: 34
                            spacing: 4

                            CalendarButton {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                tone: clock.settings.reminderColor
                                Accessible.name: ColorSchemes.translate("calendar.editReminderWithTitle").arg(reminderRow.modelData.title)
                                onClicked: calendar.openReminder(reminderRow.modelData)

                                contentItem: RowLayout {
                                    spacing: 8
                                    PopupText {
                                        text: reminderRow.modelData.time
                                        color: clock.settings.reminderColor
                                    }
                                    PopupText {
                                        Layout.fillWidth: true
                                        text: reminderRow.modelData.title
                                        elide: Text.ElideRight
                                        font.strikeout: reminderRow.modelData.done
                                    }
                                }
                            }
                            CalendarButton {
                                text: reminderRow.modelData.done ? "\ue668" : "\ue836"
                                font.family: clock.theme.popup.iconFont.family
                                tone: clock.settings.currentDayColor
                                filled: reminderRow.modelData.done
                                Accessible.name: reminderRow.modelData.done
                                    ? ColorSchemes.translate("calendar.reopenReminder") : ColorSchemes.translate("calendar.markReminderAsDone")
                                onClicked: clock.reminderStore.setDone(reminderRow.modelData.id, !reminderRow.modelData.done)
                            }
                            CalendarButton {
                                id: reminderActions
                                text: "\ue5d3"
                                font.family: clock.theme.popup.iconFont.family
                                tone: clock.settings.popupSecondaryColor
                                Accessible.name: ColorSchemes.translate("calendar.reminderActions").arg(reminderRow.modelData.title)
                                onClicked: calendar.openReminderMenu(reminderActions, reminderRow.modelData)
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        visible: calendar.pendingRemoval !== null

                        PopupText {
                            Layout.fillWidth: true
                            text: ColorSchemes.translate("common.deleteConfirmation").arg(calendar.pendingRemoval?.title ?? "")
                            textFormat: Text.PlainText
                            color: clock.settings.reminderColor
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                        }
                        CalendarButton {
                            text: ColorSchemes.translate("common.cancel")
                            onClicked: calendar.pendingRemoval = null
                        }
                        CalendarButton {
                            text: ColorSchemes.translate("common.delete")
                            tone: clock.settings.reminderColor
                            filled: true
                            onClicked: {
                                if (clock.reminderStore.remove(calendar.pendingRemoval.id))
                                    calendar.pendingRemoval = null
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        visible: calendar.editingReminder
                        implicitHeight: reminderForm.implicitHeight + 20
                        radius: 18
                        color: clock.settings.popupCardColor

                        ColumnLayout {
                            id: reminderForm
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 6

                            PopupText {
                                text: calendar.editingId === "" ? ColorSchemes.translate("calendar.newReminder") : ColorSchemes.translate("calendar.editReminder")
                                font: clock.settings.popupTitleFont
                            }
                            ReminderField {
                                id: titleField
                                placeholderText: ColorSchemes.translate("common.title")
                                Accessible.name: placeholderText
                                maximumLength: 160
                                onAccepted: calendar.saveReminder()
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                ReminderField {
                                    id: dateField
                                    placeholderText: ColorSchemes.translate("calendar.ddMmYyyy")
                                    Accessible.name: ColorSchemes.translate("calendar.reminderDateDayMonthAndYear")
                                    maximumLength: 10
                                    onAccepted: calendar.saveReminder()
                                }
                                ReminderField {
                                    id: timeField
                                    placeholderText: ColorSchemes.translate("format.hourMinutePlaceholder")
                                    Accessible.name: ColorSchemes.translate("calendar.reminderTime")
                                    maximumLength: 5
                                    onAccepted: calendar.saveReminder()
                                }
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 4

                                Item { Layout.fillWidth: true }
                                CalendarButton {
                                    text: ColorSchemes.translate("common.cancel")
                                    onClicked: calendar.closeReminderEditor()
                                }
                                CalendarButton {
                                    text: ColorSchemes.translate("common.save")
                                    tone: clock.settings.currentDayColor
                                    filled: true
                                    enabled: calendar.validReminder
                                    onClicked: calendar.saveReminder()
                                }
                            }
                        }
                    }

                    PopupText {
                        Layout.fillWidth: true
                        visible: calendar.remindersExpanded && clock.reminderStore.error !== ""
                        text: clock.reminderStore.error
                        color: clock.settings.reminderColor
                        wrapMode: Text.WordWrap
                    }

                    PopupText {
                        visible: calendar.holidaysExpanded
                        text: ColorSchemes.translate("calendar.brazilHolidays")
                        color: clock.settings.popupSecondaryColor
                        font: clock.settings.popupSmallFont
                    }

                    PopupText {
                        visible: calendar.holidaysExpanded && calendar.monthHolidays.length === 0
                        text: ColorSchemes.translate("calendar.noHolidaysThisMonth")
                        color: clock.settings.popupSecondaryColor
                        font: clock.settings.popupSmallFont
                    }

                    Repeater {
                        model: calendar.holidaysExpanded ? calendar.monthHolidays : []

                        delegate: CalendarButton {
                            id: holidayRow
                            required property var modelData
                            Layout.fillWidth: true
                            tone: clock.settings.holidayColor
                            Accessible.name: ColorSchemes.translate("calendar.day")
                                .arg(modelData.day).arg(ColorSchemes.translate(modelData.nameKey)).arg(ColorSchemes.translate(modelData.scopeKey))
                            contentItem: RowLayout {
                                spacing: 8

                                PopupText {
                                    Layout.preferredWidth: 24
                                    horizontalAlignment: Text.AlignHCenter
                                    text: holidayRow.modelData.day
                                    color: holidayRow.tone
                                }
                                PopupText {
                                    Layout.fillWidth: true
                                    text: ColorSchemes.translate(holidayRow.modelData.nameKey)
                                    elide: Text.ElideRight
                                }
                                PopupText {
                                    text: ColorSchemes.translate(holidayRow.modelData.scopeKey)
                                    color: clock.settings.popupSecondaryColor
                                    font: clock.settings.popupSmallFont
                                }
                            }
                            onClicked: calendar.selectDate(
                                new Date(calendar.year, modelData.month, modelData.day, 12))
                        }
                    }
                }
            }
        }
    }
}
