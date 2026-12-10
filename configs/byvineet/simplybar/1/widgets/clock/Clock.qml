pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../../layouts"
import "../bus"

Item {
    id: root

    // ─────────────────────────────────────────
    // SETTINGS
    // ─────────────────────────────────────────
    component Settings: QtObject {
        required property Theme theme

        // Bar display (compact two-tone pill)
        property string dateFormat: "ddd, d MMM"
        property string timeFormat: ControlBus.clock24Hour ? "HH:mm" : "hh:mm AP"
        property string locale: ""
        property bool showDate: ControlBus.clockShowDate
        property bool showIcon: ControlBus.clockShowIcon

        // Optional world clocks, e.g.:
        // ["America/New_York", "Europe/London", { zone: "Asia/Tokyo", label: "Tokyo" }]
        property var timeZones: []

        // Calendar behavior
        property bool showWeekNumbers: false
        // -1 = locale default, 0 = Sunday, 1 = Monday, ... 6 = Saturday
        property int firstDayOfWeek: -1

        // Optional global hotkey (e.g. "alt+shift+c")
        property string hotkey: ""

        property color accentColor: theme.colors.accent
        property color todayTextColor: theme.colors.textOnAccent
        property color popupTextColor: theme.colors.text
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color popupTertiaryTextColor: theme.colors.textTertiary
        property color cardColor: theme.colors.card
        property color cardBorderColor: theme.colors.cardBorder
        property color controlColor: theme.colors.control
        property color controlBorderColor: theme.colors.controlBorder

        // One family everywhere — the theme's fonts, in this widget's sizes
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 12
        property font popupTitleFont
        popupTitleFont.family: theme.popup.font.family
        popupTitleFont.pixelSize: 13
        popupTitleFont.weight: Font.DemiBold
        property font iconFont
        iconFont.family: theme.popup.iconFont.family
        iconFont.weight: theme.popup.iconFont.weight
        iconFont.variableAxes: theme.popup.iconFont.variableAxes
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings { theme: root.theme }

    readonly property int cellWidth: settings.showWeekNumbers ? 34 : 38
    readonly property int cellHeight: 32

    // Live clock state
    property bool timeOnly: true
    property string barDateText: ""
    property string barTimeText: ""
    property string heroMainTimeText: ""
    property string heroSecondsText: ""
    property string heroPeriodText: ""
    property string heroDateText: ""
    property bool copiedNotice: false

    // Calendar state
    property int todayYear: 2026
    property int todayMonth: 0
    property int todayDay: 1
    property string todayKey: ""
    property int viewYear: 2026
    property int viewMonth: 0
    property string selectedKey: ""
    property int selectedYear: 2026
    property int selectedMonth: 0
    property int selectedDay: 1

    property var calendarDays: []
    property var weekNumbersList: []
    property var weekdayHeaders: []
    property var worldClockRows: []

    readonly property bool isViewingTodayMonth: viewYear === todayYear && viewMonth === todayMonth
    readonly property bool isTodaySelected: selectedKey === todayKey
    readonly property bool hasSecondsInBar: settings.timeFormat.indexOf("s") !== -1
    readonly property bool is12HourFormat: settings.timeFormat.indexOf("AP") !== -1
        || settings.timeFormat.indexOf("ap") !== -1
        || settings.timeFormat.indexOf("a") !== -1
    readonly property string worldTimePattern: is12HourFormat ? "h:mm AP" : "HH:mm"

    readonly property int resolvedFirstDayOfWeek: {
        if (settings.firstDayOfWeek >= 0 && settings.firstDayOfWeek <= 6)
            return settings.firstDayOfWeek
        const loc = settings.locale.length > 0 ? Qt.locale(settings.locale) : Qt.locale()
        return loc.firstDayOfWeek % 7
    }

    readonly property int dayOfYear: {
        const start = Date.UTC(todayYear, 0, 0)
        const nowUtc = Date.UTC(todayYear, todayMonth, todayDay)
        return Math.round((nowUtc - start) / 86400000)
    }

    readonly property string monthYearText: {
        const loc = settings.locale.length > 0 ? Qt.locale(settings.locale) : Qt.locale()
        return `${loc.standaloneMonthName(viewMonth)} ${viewYear}`
    }

    readonly property var todayDate: new Date(todayYear, todayMonth, todayDay)

    visible: ControlBus.clockEnabled
    implicitWidth: ControlBus.clockEnabled ? Math.max(64, Math.round(barContent.implicitWidth + 20)) : 0
    implicitHeight: ControlBus.clockEnabled ? 28 : 0

    Connections {
        target: ControlBus
        function onClock24HourChanged() { root.updateClock() }
        function onClockShowDateChanged() { root.updateClock() }
    }

    Component.onCompleted: {
        syncToday(true)
        updateClock()
        rebuildCalendar()
    }

    // The shared popout panel (layouts/Popout.qml) on the bar
    property real popoutConnectorGap: 9
    property real popoutCornerRadius: theme.popup.radius
    readonly property var popoutPanel: bar.popout ?? null
    readonly property bool popoutPinned: popoutPanel?.pinnedWidget === root
    // Holds the shared hover panel back while the calendar drawer shows
    readonly property bool suppressPopout: calendarDrawer.shown

    TimeZones {
        id: timeZones
    }

    function formatDateTime(zone, pattern, loc) {
        const formatted = timeZones.format(zone, pattern, loc)
        if (formatted && formatted.length > 0)
            return formatted
        if (!zone || zone === "" || zone === "local") {
            const qLoc = loc && loc.length > 0 ? Qt.locale(loc) : Qt.locale()
            return qLoc.toString(new Date(), pattern)
        }
        return ""
    }

    function makeKey(y, m, d) {
        const mm = m + 1 < 10 ? "0" + (m + 1) : String(m + 1)
        const dd = d < 10 ? "0" + d : String(d)
        return `${y}-${mm}-${dd}`
    }

    function syncToday(resetView) {
        const now = new Date()
        const y = now.getFullYear()
        const m = now.getMonth()
        const d = now.getDate()
        const key = makeKey(y, m, d)
        const changed = key !== todayKey

        todayYear = y
        todayMonth = m
        todayDay = d
        todayKey = key

        if (resetView || (changed && selectedKey === "")) {
            viewYear = y
            viewMonth = m
            selectedYear = y
            selectedMonth = m
            selectedDay = d
            selectedKey = key
        }
        return changed
    }

    function updateClock() {
        const loc = settings.locale
        const dateChanged = syncToday(false)
        if (dateChanged)
            rebuildCalendar()

        barDateText = settings.showDate
            ? formatDateTime("", settings.dateFormat, loc)
            : ""
        barTimeText = formatDateTime("", settings.timeFormat, loc)

        const now = new Date()
        const h24 = now.getHours()
        const mStr = now.getMinutes() < 10 ? "0" + now.getMinutes() : String(now.getMinutes())
        const h12 = (h24 % 12) === 0 ? 12 : (h24 % 12)
        const h24Str = h24 < 10 ? "0" + h24 : String(h24)

        heroMainTimeText = is12HourFormat ? `${h12}:${mStr}` : `${h24Str}:${mStr}`
        heroSecondsText = ":" + formatDateTime("", "ss", "C")
        heroPeriodText = is12HourFormat
            ? (formatDateTime("", "AP", loc) || (h24 >= 12 ? "PM" : "AM")).toUpperCase()
            : ""
        heroDateText = formatDateTime("", "dddd, d MMMM yyyy", loc)
        updateWorldClocks()
    }

    function updateWorldClocks() {
        const zones = settings.timeZones
        if (!zones || zones.length === 0) {
            worldClockRows = []
            return
        }

        const localStamp = formatDateTime("", "yyyy-MM-dd HH:mm", "C")
        const localParts = parseStamp(localStamp)
        const rows = []

        for (let i = 0; i < zones.length; i++) {
            const entry = zones[i]
            const zone = typeof entry === "string" ? entry : (entry?.zone ?? "")
            if (!zone) continue

            const fallbackLabel = zone.indexOf("/") !== -1
                ? zone.split("/").pop().replace(/_/g, " ")
                : zone
            const label = (typeof entry === "object" && entry?.label) ? entry.label : fallbackLabel

            const timeText = formatDateTime(zone, worldTimePattern, settings.locale)
            const targetStamp = formatDateTime(zone, "yyyy-MM-dd HH:mm", "C")
            const targetParts = parseStamp(targetStamp)

            const diffMin = Math.round((targetParts.utcMs - localParts.utcMs) / 60000)
            let dayRel = "Today"
            if (targetParts.dateKey > localParts.dateKey) dayRel = "Tomorrow"
            else if (targetParts.dateKey < localParts.dateKey) dayRel = "Yesterday"

            let offsetStr = "Same time"
            if (diffMin !== 0) {
                const sign = diffMin > 0 ? "+" : "-"
                const absMin = Math.abs(diffMin)
                const hrs = Math.floor(absMin / 60)
                const mins = absMin % 60
                offsetStr = mins > 0 ? `${sign}${hrs}h ${mins}m` : `${sign}${hrs}h`
            }

            rows.push({
                zone: zone,
                label: label,
                timeText: timeText,
                metaText: `${dayRel} · ${offsetStr}`,
                copyText: `${label}: ${timeText} (${dayRel})`
            })
        }
        worldClockRows = rows
    }

    function parseStamp(stamp) {
        const dateKey = stamp.slice(0, 10)
        const y = parseInt(stamp.slice(0, 4), 10) || 2026
        const m = (parseInt(stamp.slice(5, 7), 10) || 1) - 1
        const d = parseInt(stamp.slice(8, 10), 10) || 1
        const hh = parseInt(stamp.slice(11, 13), 10) || 0
        const mm = parseInt(stamp.slice(14, 16), 10) || 0
        return {
            dateKey: dateKey,
            utcMs: Date.UTC(y, m, d, hh, mm)
        }
    }

    function isoWeekNumber(dateObj) {
        const target = new Date(dateObj.getFullYear(), dateObj.getMonth(), dateObj.getDate())
        const dayNum = (target.getDay() + 6) % 7
        target.setDate(target.getDate() - dayNum + 3)
        const firstThursday = new Date(target.getFullYear(), 0, 4)
        const firstDayNum = (firstThursday.getDay() + 6) % 7
        firstThursday.setDate(firstThursday.getDate() - firstDayNum + 3)
        return 1 + Math.round((target - firstThursday) / 604800000)
    }

    function rebuildCalendar() {
        const loc = settings.locale.length > 0 ? Qt.locale(settings.locale) : Qt.locale()
        const firstDay = resolvedFirstDayOfWeek

        const headers = []
        for (let i = 0; i < 7; i++) {
            const qtDay = ((firstDay + i) % 7) === 0 ? 7 : ((firstDay + i) % 7)
            headers.push(loc.dayName(qtDay, Locale.ShortFormat).slice(0, 2))
        }
        weekdayHeaders = headers

        const firstOfMonth = new Date(viewYear, viewMonth, 1)
        const offset = (firstOfMonth.getDay() - firstDay + 7) % 7
        const startDate = new Date(viewYear, viewMonth, 1 - offset)

        const days = []
        const weeks = []
        for (let i = 0; i < 42; i++) {
            const d = new Date(startDate.getFullYear(), startDate.getMonth(), startDate.getDate() + i)
            const y = d.getFullYear()
            const m = d.getMonth()
            const dayNum = d.getDate()
            const key = makeKey(y, m, dayNum)

            if (i % 7 === 0)
                weeks.push(isoWeekNumber(d))

            days.push({
                year: y,
                month: m,
                day: dayNum,
                key: key,
                isCurrentMonth: (m === viewMonth && y === viewYear),
                isToday: (key === todayKey),
                isWeekend: (d.getDay() === 0 || d.getDay() === 6)
            })
        }
        weekNumbersList = weeks
        calendarDays = days
    }

    function stepMonth(delta) {
        const next = new Date(viewYear, viewMonth + delta, 1)
        viewYear = next.getFullYear()
        viewMonth = next.getMonth()
        rebuildCalendar()
    }

    function jumpToToday() {
        syncToday(false)
        viewYear = todayYear
        viewMonth = todayMonth
        selectedYear = todayYear
        selectedMonth = todayMonth
        selectedDay = todayDay
        selectedKey = todayKey
        rebuildCalendar()
    }

    function selectDay(cell) {
        selectedYear = cell.year
        selectedMonth = cell.month
        selectedDay = cell.day
        selectedKey = cell.key
        if (!cell.isCurrentMonth) {
            viewYear = cell.year
            viewMonth = cell.month
            rebuildCalendar()
        }
    }

    function copyToClipboard(text) {
        clipboardHelper.text = text
        clipboardHelper.selectAll()
        clipboardHelper.copy()
        copiedNotice = true
        copiedTimer.restart()
    }

    // Click / hotkey: grow the full calendar out of the bar under the
    // clock's island (layouts/YasbIslandDrawer.qml) — hover keeps the compact
    // date card in the shared popout panel
    function togglePopup() {
        if (calendarDrawer.shown)
            calendarDrawer.close()
        else {
            popoutPanel?.close()
            updateClock()
            calendarDrawer.open(true)
        }
        updateClock()
    }

    TextEdit {
        id: clipboardHelper
        visible: false
    }

    Timer {
        id: copiedTimer
        interval: 1400
        onTriggered: root.copiedNotice = false
    }

    Timer {
        id: tickTimer
        interval: (calendarDrawer.shown || root.hasSecondsInBar) ? 1000 : 10000
        running: true
        repeat: true
        onTriggered: root.updateClock()
    }

    Hotkey {
        keys: root.settings.hotkey
        onActivated: root.togglePopup()
    }

    // ─────────────────────────────────────────
    // BAR TRIGGER PILL (28px height, 10px radius)
    // ─────────────────────────────────────────
    Rectangle {
        id: barPill
        anchors.verticalCenter: parent.verticalCenter
        width: root.width
        height: 28
        radius: 12
        color: "transparent"
        border.width: 0
        scale: barMouse.pressed ? 0.96 : 1.0

        Behavior on color { ColorAnimation { duration: 150 } }
        Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

        Row {
            id: barContent
            anchors.centerIn: parent
            spacing: 7

            Label {
                visible: root.settings.showIcon
                anchors.verticalCenter: parent.verticalCenter
                text: "schedule"
                font.family: root.theme.bar.iconFont.family
                font.pixelSize: 13
                color: calendarDrawer.shown ? root.settings.accentColor : root.theme.colors.textSecondary

                Behavior on color { ColorAnimation { duration: 150 } }
            }

            Label {
                id: barDateLabel
                visible: !root.timeOnly && root.settings.showDate && root.barDateText.length > 0
                anchors.verticalCenter: parent.verticalCenter
                text: root.barDateText
                font.family: root.theme.bar.font.family
                font.pixelSize: root.theme.bar.font.pixelSize
                font.weight: Font.Medium
                font.letterSpacing: root.theme.bar.font.letterSpacing
                color: root.theme.colors.textSecondary
            }

            Rectangle {
                visible: barDateLabel.visible && root.barTimeText.length > 0
                anchors.verticalCenter: parent.verticalCenter
                width: 3
                height: 3
                radius: 2
                color: calendarDrawer.shown
                    ? Qt.alpha(root.settings.accentColor, 0.85)
                    : Qt.alpha(root.theme.colors.textTertiary, 0.70)

                Behavior on color { ColorAnimation { duration: 150 } }
            }

            Label {
                id: barTimeLabel
                anchors.verticalCenter: parent.verticalCenter
                text: root.barTimeText
                font.family: root.theme.bar.font.family
                font.pixelSize: root.theme.bar.font.pixelSize
                font.weight: Font.DemiBold
                font.letterSpacing: root.theme.bar.font.letterSpacing
                color: root.theme.colors.text
            }

            // Live Pomodoro / Timer / Stopwatch badge synced via ControlBus
            Row {
                visible: ControlBus.activeTimerText !== ""
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 3
                    height: 3
                    radius: 2
                    color: Qt.alpha(root.theme.colors.textTertiary, 0.70)
                }

                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: ControlBus.activeTimerKind === "pomodoro" ? "timer"
                        : ControlBus.activeTimerKind === "stopwatch" ? "stopwatch"
                        : "hourglass_top"
                    font.family: root.theme.bar.iconFont.family
                    font.pixelSize: 13
                    color: ControlBus.activeTimerRunning ? root.settings.accentColor : root.theme.colors.textSecondary
                }

                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: ControlBus.activeTimerText
                    font.family: root.theme.bar.font.family
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    color: ControlBus.activeTimerRunning ? root.settings.accentColor : root.theme.colors.textSecondary
                }
            }
        }

        MouseArea {
            id: barMouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            cursorShape: Qt.PointingHandCursor
            onClicked: function(mouse) {
                if (mouse.button === Qt.RightButton) {
                    if (ControlBus.activeTimerText !== "")
                        ControlBus.toggleActiveTimer()
                } else if (mouse.button === Qt.MiddleButton) {
                    const clip = (!root.timeOnly && root.barDateText.length > 0)
                        ? `${root.barDateText} · ${root.barTimeText}`
                        : root.barTimeText
                    root.copyToClipboard(clip)
                } else {
                    root.togglePopup()
                }
            }
        }
    }

    // ─────────────────────────────────────────
    // THE POPOUTS — the bar's shared panel (layouts/Popout.qml), like
    // every other widget: the hover panel carries the compact date,
    // the click-pinned full panel carries the calendar.
    // ─────────────────────────────────────────
    property Component popout: Component {
        Item {
            id: clockHoverPopout
            implicitWidth: 150
            implicitHeight: 60

            ColumnLayout {
                id: clockHoverLayout
                anchors.fill: parent
                spacing: 6

                Component.onCompleted: root.updateClock()

                Text {
                    text: Qt.locale().standaloneDayName(root.todayDate.getDay())
                    color: root.settings.popupSecondaryTextColor
                    font: root.settings.popupFont
                }

                RowLayout {
                    spacing: 10

                    Text {
                        text: root.todayDay
                        color: root.settings.accentColor
                        font.family: root.settings.popupFont.family
                        font.pixelSize: 34
                        font.weight: Font.DemiBold
                    }

                    ColumnLayout {
                        spacing: 0

                        Text {
                            text: `${Qt.locale().standaloneMonthName(root.todayMonth)} ${root.todayYear}`
                            color: root.settings.popupTextColor
                            font: root.settings.popupTitleFont
                        }

                        Text {
                            text: qsTr("Day %1 · week %2").arg(root.dayOfYear).arg(root.isoWeekNumber(root.todayDate))
                            color: root.settings.popupTertiaryTextColor
                            font: root.settings.popupFont
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    visible: root.worldClockRows.length > 0
                    color: root.theme.colors.divider
                }

                // World clocks, one line each
                Repeater {
                    model: root.worldClockRows

                    delegate: RowLayout {
                        id: zoneRow

                        required property var modelData

                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            Layout.fillWidth: true
                            text: zoneRow.modelData.label
                            elide: Text.ElideRight
                            color: root.settings.popupSecondaryTextColor
                            font: root.settings.popupFont
                        }

                        Text {
                            text: zoneRow.modelData.timeText
                            color: root.settings.popupTextColor
                            font.family: root.settings.popupFont.family
                            font.pixelSize: root.settings.popupFont.pixelSize
                            font.weight: Font.DemiBold
                        }
                    }
                }
            }
        }
    }

    // The full calendar a click grows out of the bar, straight under the
    // clock's island (layouts/YasbIslandDrawer.qml): the same contents the
    // pinned panel used to carry, with the drawer's curves and spring
    YasbIslandDrawer {
        id: calendarDrawer

        bar: root.bar
        edge: root.bar.edge
        anchorItem: root
        padding: 14
        fillet: 12
        title: qsTr("Calendar")

        ColumnLayout {
            spacing: 10

            Component.onCompleted: {
                root.updateClock()
                root.jumpToToday()
            }

            // ── HERO CLOCK HEADER ──────────────────────────
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Item {
                    Layout.fillWidth: true
                    implicitHeight: heroCol.implicitHeight

                    ColumnLayout {
                        id: heroCol

                        anchors.fill: parent
                        spacing: 2

                        RowLayout {
                            spacing: 4

                            Label {
                                Layout.alignment: Qt.AlignBaseline
                                text: root.heroMainTimeText
                                font.family: root.settings.popupFont.family
                                font.pixelSize: 28
                                font.weight: Font.DemiBold
                                color: root.settings.popupTextColor
                            }

                            Label {
                                Layout.alignment: Qt.AlignBaseline
                                Layout.preferredWidth: 24
                                text: root.heroSecondsText
                                font.family: root.settings.popupFont.family
                                font.pixelSize: 14
                                font.weight: Font.Medium
                                color: root.settings.popupTertiaryTextColor
                            }

                            Rectangle {
                                visible: root.is12HourFormat && root.heroPeriodText.length > 0
                                Layout.alignment: Qt.AlignVCenter
                                Layout.leftMargin: 2
                                implicitWidth: Math.round(periodLabel.implicitWidth + 12)
                                implicitHeight: 20
                                radius: 6
                                color: Qt.alpha(root.settings.accentColor, 0.14)
                                border.width: 1
                                border.color: Qt.alpha(root.settings.accentColor, 0.28)

                                Label {
                                    id: periodLabel
                                    anchors.centerIn: parent
                                    text: root.heroPeriodText
                                    font.family: root.settings.popupFont.family
                                    font.pixelSize: 10
                                    font.weight: Font.DemiBold
                                    color: root.settings.accentColor
                                }
                            }
                        }

                        Label {
                            Layout.fillWidth: true
                            text: root.heroDateText
                            elide: Text.ElideRight
                            font.family: root.settings.popupFont.family
                            font.pixelSize: 12
                            color: root.settings.popupSecondaryTextColor
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.copyToClipboard(`${root.heroDateText}, ${root.heroMainTimeText}${root.heroSecondsText} ${root.heroPeriodText}`.trim())
                    }
                }

                // The "Today" reset pill
                Rectangle {
                    id: todayBtn

                    readonly property bool actionable: !root.isViewingTodayMonth || !root.isTodaySelected

                    Layout.alignment: Qt.AlignTop
                    implicitWidth: Math.round(todayRow.implicitWidth + 16)
                    implicitHeight: 26
                    radius: 8
                    color: root.copiedNotice
                        ? Qt.alpha(root.theme.colors.success, 0.16)
                        : (actionable
                            ? (todayBtnMouse.containsMouse
                                ? Qt.alpha(root.settings.accentColor, 0.22)
                                : Qt.alpha(root.settings.accentColor, 0.14))
                            : (todayBtnMouse.containsMouse ? root.theme.colors.hover : root.theme.colors.control))
                    border.width: 1
                    border.color: root.copiedNotice
                        ? Qt.alpha(root.theme.colors.success, 0.36)
                        : (actionable
                            ? Qt.alpha(root.settings.accentColor, 0.32)
                            : root.settings.controlBorderColor)
                    scale: todayBtnMouse.pressed ? 0.93 : 1.0

                    Behavior on color { ColorAnimation { duration: 150 } }
                    Behavior on border.color { ColorAnimation { duration: 150 } }
                    Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

                    Row {
                        id: todayRow
                        anchors.centerIn: parent
                        spacing: 5

                        Rectangle {
                            visible: todayBtn.actionable && !root.copiedNotice
                            anchors.verticalCenter: parent.verticalCenter
                            width: 4
                            height: 4
                            radius: 2
                            color: root.settings.accentColor
                        }

                        Label {
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.copiedNotice
                                ? qsTr("Copied")
                                : (todayBtn.actionable ? qsTr("Today") : `Wk ${root.isoWeekNumber(root.todayDate)}`)
                            font.family: root.settings.popupFont.family
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                            color: root.copiedNotice
                                ? root.theme.colors.success
                                : (todayBtn.actionable ? root.settings.accentColor : root.settings.popupSecondaryTextColor)
                        }
                    }

                    MouseArea {
                        id: todayBtnMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (root.copiedNotice)
                                return
                            root.copyToClipboard(`${Qt.locale().toString(root.todayDate, "dddd, d MMMM yyyy")} · W${root.isoWeekNumber(root.todayDate)}`)
                        }
                    }
                }
            }

            // ── MONTH HEADER + NAVIGATION ─────────────────
            RowLayout {
                Layout.fillWidth: true
                spacing: 4

                Text {
                    Layout.fillWidth: true
                    text: root.monthYearText
                    color: root.settings.popupTextColor
                    font: root.settings.popupTitleFont
                }

                Repeater {
                    model: [{ glyph: "chevron_left", offset: -1 }, { glyph: "chevron_right", offset: 1 }]

                    delegate: Label {
                        id: step

                        required property var modelData

                        text: modelData.glyph
                        color: stepHover.hovered ? root.settings.accentColor : root.settings.popupSecondaryTextColor
                        font.family: root.settings.iconFont.family
                        font.pixelSize: 12
                        leftPadding: 8
                        rightPadding: 8

                        Behavior on color { ColorAnimation { duration: 150 } }

                        HoverHandler {
                            id: stepHover
                            cursorShape: Qt.PointingHandCursor
                        }
                        TapHandler {
                            onTapped: root.stepMonth(step.modelData.offset)
                        }
                    }
                }
            }

            // ── WEEKDAY HEADERS ───────────────────────────
            RowLayout {
                Layout.fillWidth: true
                spacing: 0

                Repeater {
                    model: root.weekdayHeaders

                    delegate: Text {
                        required property string modelData

                        Layout.fillWidth: true
                        Layout.preferredWidth: root.cellWidth

                        text: modelData
                        color: root.settings.popupTertiaryTextColor
                        font: root.settings.popupFont
                        horizontalAlignment: Text.AlignHCenter
                    }
                }
            }

            // ── THE MONTH GRID ─────────────────────────────
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                Repeater {
                    model: root.calendarDays.length / 7

                    delegate: RowLayout {
                        id: weekRow

                        required property int index

                        Layout.fillWidth: true
                        spacing: 0

                        Repeater {
                            model: 7

                            delegate: Item {
                                id: dayCell

                                required property int index

                                readonly property var cell: root.calendarDays[weekRow.index * 7 + dayCell.index] ?? null

                                Layout.preferredWidth: root.cellWidth
                                Layout.preferredHeight: root.cellHeight

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 26
                                    height: 26
                                    radius: 13
                                    color: dayCell.cell?.isToday === true
                                        ? root.settings.accentColor
                                        : (dayCell.cell?.key === root.selectedKey
                                            ? Qt.alpha(root.settings.accentColor, root.theme.dark ? 0.16 : 0.12)
                                            : "transparent")
                                    border.width: dayCell.cell?.key === root.selectedKey && dayCell.cell?.isToday !== true ? 1 : 0
                                    border.color: Qt.alpha(root.settings.accentColor, 0.30)
                                }

                                Label {
                                    anchors.centerIn: parent
                                    text: dayCell.cell ? dayCell.cell.day : ""
                                    color: dayCell.cell?.isToday === true
                                        ? root.settings.todayTextColor
                                        : dayCell.cell?.isCurrentMonth === true
                                            ? root.settings.popupTextColor
                                            : root.settings.popupTertiaryTextColor
                                    font.family: root.settings.popupFont.family
                                    font.pixelSize: 12
                                    font.weight: dayCell.cell?.isToday === true ? Font.DemiBold : Font.Normal
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (dayCell.cell)
                                            root.selectDay(dayCell.cell)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ── WORLD CLOCKS ──────────────────────────────
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                visible: root.worldClockRows.length > 0
                color: root.theme.colors.divider
            }

            Repeater {
                model: root.worldClockRows

                delegate: RowLayout {
                    id: worldRow

                    required property var modelData

                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        Layout.fillWidth: true
                        text: worldRow.modelData.label
                        elide: Text.ElideRight
                        color: root.settings.popupSecondaryTextColor
                        font: root.settings.popupFont
                    }

                    Text {
                        text: worldRow.modelData.metaText
                        color: root.settings.popupTertiaryTextColor
                        font: root.settings.popupFont
                    }

                    Text {
                        text: worldRow.modelData.timeText
                        color: root.settings.popupTextColor
                        font.family: root.settings.popupFont.family
                        font.pixelSize: root.settings.popupFont.pixelSize
                        font.weight: Font.DemiBold
                    }
                }
            }
        }
    }
}
