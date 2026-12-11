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

        // Optional world clocks, managed from Settings → Widgets → Clock.
        property var timeZones: ControlBus.clockTimeZones

        // Calendar behavior
        property bool showWeekNumbers: ControlBus.calendarShowWeekNumbers
        // -1 = locale default, 0 = Sunday, 1 = Monday
        property int firstDayOfWeek: ControlBus.calendarFirstDayOfWeek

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
    readonly property int weekNumberColumnWidth: settings.showWeekNumbers ? 26 : 0
    // Keep the header and date grid on the exact same fixed-width columns.
    readonly property int calendarGridWidth: weekNumberColumnWidth + (7 * cellWidth)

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
    property var publicHolidayEvents: String(ControlBus.calendarHolidayCacheCountry || "IN").toUpperCase() === String(ControlBus.calendarCountryCode || "IN").toUpperCase()
        ? (ControlBus.calendarHolidayCache || []) : []
    property var holidayRequests: ({})
    property bool holidayFeedLoading: false
    property int holidaySourceGeneration: 0
    property int holidayRequestFirstYear: 0
    property int holidayRequestLastYear: 0
    property int holidayQueuedYear: 0
    property bool holidayQueuedForce: false
    property bool eventPaneOpen: false
    property real eventPaneWidth: 0
    property bool eventFormOpen: false
    property bool holidayListOpen: false
    property real holidayListHeight: 0
    property bool upcomingListOpen: false
    property real upcomingListHeight: 0
    property string eventCategory: "event"
    property string calendarHolidayStatus: ""
    property bool holidayFetchFailed: false
    readonly property bool calendarSyncFailed: holidayFetchFailed
    readonly property var selectedDayEvents: eventsForDate(selectedKey)
    // Keep these lists as explicit snapshots. They are rebuilt together with
    // the calendar whenever any event source changes, so async feed results
    // also refresh an already-open Upcoming / Holidays viewport.
    property var upcomingEventRows: []
    property var monthHolidayRows: []
    // Public-holiday loading and error state.
    readonly property string calendarSyncBanner: {
        if (holidayFetchFailed)
            return ControlBus.isOnline ? qsTr("Public holiday dates are unavailable") : qsTr("No internet — showing saved holidays")
        if (ControlBus.calendarShowPublicHolidays
            && (Object.keys(holidayRequests).length > 0 || holidayFeedLoading)
            && monthHolidayRows.length === 0)
            return qsTr("Loading public holidays…")
        return ""
    }
    Behavior on eventPaneWidth { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
    Behavior on holidayListHeight { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
    Behavior on upcomingListHeight { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
    onEventPaneOpenChanged: eventPaneWidth = eventPaneOpen ? 280 : 0
    onHolidayListOpenChanged: updateHolidayListHeight()
    onUpcomingListOpenChanged: updateUpcomingListHeight()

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
        // Qt's weekday enum is Monday=1…Sunday=7; the calendar math uses Sunday=0.
        return ((Number(loc.firstDayOfWeek) % 7) + 7) % 7
    }

    readonly property int dayOfYear: {
        const start = Date.UTC(todayYear, 0, 0)
        const nowUtc = Date.UTC(todayYear, todayMonth, todayDay)
        return Math.round((nowUtc - start) / 86400000)
    }

    readonly property string monthYearText: {
        const loc = settings.locale.length > 0 ? Qt.locale(settings.locale) : Qt.locale()
        // Qt Quick's Locale API follows JavaScript Date indexing (0–11),
        // unlike the lower-level QLocale C++ API. Passing viewMonth + 1
        // shifted the title one month ahead of the grid and holiday list.
        return `${loc.standaloneMonthName(viewMonth, Locale.LongFormat)} ${viewYear}`
    }

    readonly property var todayDate: new Date(todayYear, todayMonth, todayDay)

    visible: ControlBus.clockEnabled
    implicitWidth: ControlBus.clockEnabled ? Math.max(64, Math.round(barContent.implicitWidth + 20)) : 0
    implicitHeight: ControlBus.clockEnabled ? 28 : 0

    Connections {
        target: ControlBus
        function onClock24HourChanged() { root.updateClock() }
        function onClockShowDateChanged() { root.updateClock() }
        function onClockTimeZonesChanged() { root.updateWorldClocks() }
        function onCalendarShowWeekNumbersChanged() { root.rebuildCalendar() }
        function onCalendarFirstDayOfWeekChanged() { root.rebuildCalendar() }
        function onCalendarEventsChanged() { root.rebuildCalendar() }
        function onCalendarHolidayCacheUpdatedMsChanged() {
            const selectedCountry = String(ControlBus.calendarCountryCode || "IN").toUpperCase()
            if (String(ControlBus.calendarHolidayCacheCountry || "IN").toUpperCase() !== selectedCountry)
                return
            const cached = ControlBus.calendarHolidayCache || []
            root.publicHolidayEvents = cached
            root.rebuildCalendar()
        }
        function onCalendarShowUpcomingEventsChanged() { root.rebuildCalendar() }
        function onCalendarShowPublicHolidaysChanged() {
            if (ControlBus.calendarShowPublicHolidays) {
                root.loadPublicHolidays(root.viewYear, true)
                root.loadPublicHolidays(root.viewYear + 1, true)
            } else {
                root.rebuildCalendar()
            }
        }
        function onCalendarCountryCodeChanged() {
            root.holidaySourceGeneration += 1
            root.holidayRequests = ({})
            root.holidayRequestFirstYear = 0
            root.holidayRequestLastYear = 0
            root.holidayQueuedYear = 0
            root.holidayQueuedForce = false
            root.publicHolidayEvents = String(ControlBus.calendarHolidayCacheCountry || "IN").toUpperCase() === String(ControlBus.calendarCountryCode || "IN").toUpperCase()
                ? (ControlBus.calendarHolidayCache || []) : []
            root.holidayFeedLoading = false
            root.calendarHolidayStatus = ""
            if (ControlBus.calendarShowPublicHolidays) {
                root.loadPublicHolidays(root.viewYear, true)
                root.loadPublicHolidays(root.viewYear + 1, true)
            }
        }
        function onOnlineStatusChanged() {
            if (!ControlBus.isOnline)
                return
            if (root.holidayFetchFailed) {
                root.holidayFetchFailed = false
                if (ControlBus.calendarShowPublicHolidays) {
                    root.loadPublicHolidays(root.viewYear, true)
                    root.loadPublicHolidays(root.viewYear + 1, true)
                }
            }
        }
    }

    Component.onCompleted: {
        syncToday(true)
        updateClock()
        rebuildCalendar()
        if (ControlBus.calendarShowPublicHolidays) {
            loadPublicHolidays(viewYear)
            loadPublicHolidays(viewYear + 1)
        }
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

    // Keep the displayed month in JavaScript's 0–11 convention everywhere.
    // Normalizing here prevents month rollover from drifting between the
    // header, grid, and holiday list when callers pass a boundary month.
    function setDisplayedMonth(year, monthIndex) {
        const normalized = new Date(Number(year), Number(monthIndex), 1)
        viewYear = normalized.getFullYear()
        viewMonth = normalized.getMonth()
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
            setDisplayedMonth(y, m)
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

    // Merge all sources once using normalized date + title as the display
    // identity. This removes cross-feed duplicates while preserving distinct
    // same-title meetings from one calendar source.
    function allCalendarEvents() {
        const sources = [
            ControlBus.calendarEvents || [],
            ControlBus.calendarShowPublicHolidays ? (publicHolidayEvents || []) : []
        ]
        const rows = []
        const seenIdentities = ({})
        const seenDisplaySources = ({})
        for (let sourceIndex = 0; sourceIndex < sources.length; sourceIndex++) {
            const source = sources[sourceIndex]
            for (let i = 0; i < source.length; i++) {
                const event = source[i]
                const date = String(event?.date || "")
                const title = String(event?.title || qsTr("Untitled event")).trim()
                if (!/^\d{4}-\d{2}-\d{2}$/.test(date) || !title)
                    continue
                const category = String(event.category || "event").toLowerCase()
                const sourceName = String(event.source || (sourceIndex === 0 ? "custom" : "holiday"))
                const normalizedTitle = title.toLowerCase().replace(/\s+/g, " ")
                const duplicateKey = `display|${date}|${normalizedTitle}`
                const identity = String(event.uid || event.id || `${sourceName}-${date}-${i}`)
                const identityKey = `event|${date}|${sourceName}|${identity}`
                if (seenIdentities[identityKey])
                    continue
                const sourcesForDisplay = seenDisplaySources[duplicateKey] || []
                // Collapse the same visible event across feeds, but preserve
                // legitimate same-title meetings inside one calendar source.
                if (sourcesForDisplay.length > 0 && sourcesForDisplay.indexOf(sourceName) === -1)
                    continue
                if (sourceName === "holiday" && sourcesForDisplay.indexOf(sourceName) !== -1)
                    continue
                seenIdentities[identityKey] = true
                if (sourcesForDisplay.indexOf(sourceName) === -1)
                    sourcesForDisplay.push(sourceName)
                seenDisplaySources[duplicateKey] = sourcesForDisplay
                rows.push({
                    id: String(event.id || `${sourceName}-${date}-${title}`),
                    date: date,
                    title: title,
                    description: String(event.description || ""),
                    category: category,
                    source: sourceName
                })
            }
        }
        rows.sort((a, b) => String(a.date).localeCompare(String(b.date))
            || String(a.title).localeCompare(String(b.title)))
        return rows
    }

    function eventsForDate(dateKey) {
        if (!dateKey)
            return []
        return allCalendarEvents().filter(event => event.date === dateKey)
    }

    function dateKeyDiffFromToday(dateKey) {
        // Whole days between a date-only key and today; UTC arithmetic keeps
        // DST from shifting the result across midnight
        const parts = String(dateKey).split("-").map(Number)
        const todayParts = todayKey.split("-").map(Number)
        if (parts.length !== 3 || todayParts.length !== 3)
            return 0
        return Math.round((Date.UTC(parts[0], parts[1] - 1, parts[2])
            - Date.UTC(todayParts[0], todayParts[1] - 1, todayParts[2])) / 86400000)
    }

    function relativeDayLabel(dateKey) {
        const diff = dateKeyDiffFromToday(dateKey)
        if (diff === 0)
            return qsTr("Today")
        if (diff === 1)
            return qsTr("Tomorrow")
        if (diff > 1 && diff <= 6) {
            const parts = String(dateKey).split("-").map(Number)
            const d = new Date(parts[0], parts[1] - 1, parts[2])
            const loc = settings.locale.length > 0 ? Qt.locale(settings.locale) : Qt.locale()
            return loc.standaloneDayName(d.getDay() === 0 ? 7 : d.getDay(), Locale.ShortFormat)
        }
        return ""
    }

    function buildUpcomingEvents() {
        return allCalendarEvents()
            .filter(event => event.date >= todayKey)
            .map(event => ({
                id: event.id,
                date: event.date,
                title: event.title,
                description: event.description,
                category: event.category,
                source: event.source,
                relText: relativeDayLabel(event.date)
            }))
            .slice(0, 5)
    }

    function buildMonthHolidayRows() {
        const monthPrefix = String(viewYear) + "-" +
            String(viewMonth + 1).padStart(2, "0") + "-"
        return allCalendarEvents().filter(event => {
            if (!event.date.startsWith(monthPrefix))
                return false
            return event.source === "holiday" || event.category === "holiday" || event.category === "festival"
        })
    }

    function updateHolidayListHeight() {
    if (!holidayListOpen) {
        holidayListHeight = 0
        return
    }

    holidayListHeight = monthHolidayRows.length > 0
        ? Math.min(176, monthHolidayRows.length * 34)
        : 36
    }

    function updateUpcomingListHeight() {
        if (!upcomingListOpen) {
            upcomingListHeight = 0
            return
        }
        upcomingListHeight = upcomingEventRows.length > 0
            ? Math.min(154, Math.max(44, upcomingEventRows.length * 31 + 4))
            : 44
    }

    function selectUpcomingEvent(event) {
        if (!event || !event.date)
            return
        const parts = String(event.date).split("-")
        if (parts.length !== 3)
            return
        selectedYear = Number(parts[0])
        selectedMonth = Number(parts[1]) - 1
        selectedDay = Number(parts[2])
        selectedKey = makeKey(selectedYear, selectedMonth, selectedDay)
        setDisplayedMonth(selectedYear, selectedMonth)
        eventPaneOpen = true
        eventFormOpen = false
        rebuildCalendar()
        loadPublicHolidays(viewYear)
    }

    // Every date that carries at least one event, sorted — the map the
    // upcoming chevrons step through
    function eventDays(): var {
        const days = []
        const events = allCalendarEvents()
        for (let i = 0; i < events.length; i++) {
            const key = events[i].date
            if (days.indexOf(key) === -1)
                days.push(key)
        }
        return days.sort()
    }

    function gotoEventDay(dateKey) {
        const parts = String(dateKey).split("-")
        if (parts.length !== 3)
            return
        selectedYear = Number(parts[0])
        selectedMonth = Number(parts[1]) - 1
        selectedDay = Number(parts[2])
        selectedKey = dateKey
        setDisplayedMonth(selectedYear, selectedMonth)
        eventPaneOpen = true
        eventFormOpen = false
        eventCategory = "event"
        rebuildCalendar()
        loadPublicHolidays(viewYear)
    }

    // Step to the next or previous day that has events, wrapping around at
    // the ends of the event map
    function stepEvent(offset: int) {
        const days = eventDays()
        if (days.length === 0)
            return
        const from = selectedKey && selectedKey.length > 0 ? selectedKey : todayKey
        let target = ""
        if (offset > 0) {
            for (let i = 0; i < days.length; i++) {
                if (days[i] > from) {
                    target = days[i]
                    break
                }
            }
            if (target === "")
                target = days[0]
        } else {
            for (let i = days.length - 1; i >= 0; i--) {
                if (days[i] < from) {
                    target = days[i]
                    break
                }
            }
            if (target === "")
                target = days[days.length - 1]
        }
        if (target !== from)
            gotoEventDay(target)
    }

    // Retry the public-holiday feed after a failed request.
    function retryCalendarSources() {
        if (holidayFetchFailed) {
            holidayFetchFailed = false
            if (ControlBus.calendarShowPublicHolidays) {
                loadPublicHolidays(viewYear, true)
                loadPublicHolidays(viewYear + 1, true)
            }
        }
    }

    // Load public holidays for the selected region, with a fallback when needed.
    function googleHolidayCalendarId(country) {
        const ids = {
            IN: "en.indian",
            US: "en.usa",
            GB: "en.uk",
            CA: "en.canadian",
            AU: "en.australian",
            NZ: "en.new_zealand",
            ZA: "en.sa",
            IE: "en.irish",
            JP: "en.japanese",
            SG: "en.singapore",
            AT: "en.austrian",
            BR: "en.brazilian",
            CN: "en.china",
            DK: "en.danish",
            NL: "en.dutch",
            FI: "en.finnish",
            FR: "en.french",
            DE: "en.german",
            GR: "en.greek",
            HK: "en.hong_kong",
            HU: "en.hungarian",
            IS: "en.is",
            ID: "en.indonesian",
            IR: "en.iranian",
            IT: "en.italian",
            MY: "en.malaysia",
            MX: "en.mexican",
            NO: "en.norwegian",
            PH: "en.philippines",
            PL: "en.polish",
            PT: "en.portuguese",
            RU: "en.russian",
            KR: "en.south_korea",
            ES: "en.spain",
            SE: "en.swedish",
            TW: "en.taiwan",
            TH: "en.thai",
            VN: "en.vietnamese",
            DZ: "en.dz",
            AR: "en.ar",
            GL: "en.gl",
            HT: "en.ht",
            IQ: "en.iq"
        }
        return ids[String(country || "").toUpperCase()] || ""
    }

    function googleHolidayCalendarUrl(country) {
        const calendarId = googleHolidayCalendarId(country)
        return calendarId.length > 0
            ? "https://calendar.google.com/calendar/ical/" + calendarId + "%23holiday%40group.v.calendar.google.com/public/basic.ics"
            : ""
    }

    function finishHolidayRequests(keys) {
        const nextPending = Object.assign({}, holidayRequests)
        for (let i = 0; i < keys.length; i++)
            delete nextPending[keys[i]]
        holidayRequests = nextPending
        holidayFeedLoading = false
        holidayRequestFirstYear = 0
        holidayRequestLastYear = 0
    }

    // If the user navigates outside the years covered by an in-flight request,
    // remember the latest requested year and fetch it as soon as this request
    // settles. This prevents a quick calendar navigation from leaving a blank
    // year simply because the previous network request was still running.
    function loadQueuedHolidayRequest() {
        if (holidayFeedLoading || holidayQueuedYear <= 0)
            return
        const nextYear = holidayQueuedYear
        const force = holidayQueuedForce
        holidayQueuedYear = 0
        holidayQueuedForce = false
        loadPublicHolidays(nextYear, force)
    }

    function applyPublicHolidayEvents(events, country, firstYear, lastYear) {
        const normalized = []
        const seen = Object.create(null)
        const incoming = Array.isArray(events) ? events : []
        for (let i = 0; i < incoming.length; i++) {
            const item = incoming[i]
            const date = String(item?.date || "").slice(0, 10)
            const title = String(item?.title || item?.name || "").trim()
            if (!/^\d{4}-\d{2}-\d{2}$/.test(date) || !title)
                continue
            const year = Number(date.slice(0, 4))
            if (year < firstYear || year > lastYear)
                continue
            const key = date + "|" + title.toLowerCase().replace(/\s+/g, " ")
            if (seen[key])
                continue
            seen[key] = true
            normalized.push({
                id: String(item.id || ("holiday-" + country.toLowerCase() + "-" + date + "-" + i)),
                date: date,
                title: title,
                description: item.estimated ? qsTr("Estimated date; may change.") : qsTr("Public holiday"),
                estimated: item.estimated === true,
                category: "holiday",
                source: "holiday"
            })
        }
        normalized.sort((a, b) => String(a.date).localeCompare(String(b.date)) || String(a.title).localeCompare(String(b.title)))
        if (normalized.length === 0)
            throw new Error("No usable public holiday entries were returned")

        const sameCountry = String(ControlBus.calendarHolidayCacheCountry || "IN").toUpperCase() === country
        const previous = sameCountry && Array.isArray(publicHolidayEvents) ? publicHolidayEvents : []
        const nextEvents = previous.filter(item => {
            const year = Number(String(item.date || "").slice(0, 4))
            return year < firstYear || year > lastYear
        }).concat(normalized)
        nextEvents.sort((a, b) => String(a.date).localeCompare(String(b.date)) || String(a.title).localeCompare(String(b.title)))

        publicHolidayEvents = nextEvents
        ControlBus.calendarHolidayCache = nextEvents
        ControlBus.calendarHolidayCacheCountry = country
        ControlBus.calendarHolidayCacheUpdatedMs = Date.now()
        ControlBus.scheduleSave()

        holidayFeedLoading = false
        calendarHolidayStatus = normalized.some(item => item.estimated) ? qsTr("Some holiday dates may change.") : ""
        holidayFetchFailed = false
        rebuildCalendar()
    }

    function loadPublicHolidays(year, force) {
        if (!ControlBus.calendarShowPublicHolidays) {
            rebuildCalendar()
            return
        }

        const country = String(ControlBus.calendarCountryCode || "IN").toUpperCase()
        if (!/^[A-Z]{2}$/.test(country))
            return

        const requestedYear = Math.max(1900, Math.min(2200, Number(year) || viewYear))
        const firstYear = Math.max(1900, requestedYear - 1)
        const lastYear = Math.min(2200, requestedYear + 2)
        const requestKeys = []
        for (let targetYear = firstYear; targetYear <= lastYear; targetYear++)
            requestKeys.push(country + ":" + targetYear)

        if (holidayFeedLoading) {
            if (firstYear < holidayRequestFirstYear || lastYear > holidayRequestLastYear) {
                holidayQueuedYear = requestedYear
                holidayQueuedForce = holidayQueuedForce || Boolean(force)
            } else if (holidayQueuedYear > 0) {
                holidayQueuedYear = 0
                holidayQueuedForce = false
            }
            return
        }
        if (requestKeys.some(key => holidayRequests[key]))
            return

        const cacheMatchesCountry = String(ControlBus.calendarHolidayCacheCountry || "IN").toUpperCase() === country
        const cacheAgeMs = Math.max(0, Date.now() - Number(ControlBus.calendarHolidayCacheUpdatedMs || 0))
        const cacheFresh = cacheMatchesCountry && cacheAgeMs < 12 * 60 * 60 * 1000
        const cachedYears = cacheMatchesCountry
            ? requestKeys.every(key => publicHolidayEvents.some(item => String(item.date || "").startsWith(key.slice(-4) + "-")))
            : false
        if (!force && cacheFresh && cachedYears) {
            rebuildCalendar()
            return
        }

        if (!ControlBus.isOnline) {
            calendarHolidayStatus = publicHolidayEvents.length > 0
                ? qsTr("Offline — showing saved holidays")
                : qsTr("No internet — public holidays are unavailable")
            holidayFetchFailed = publicHolidayEvents.length === 0
            rebuildCalendar()
            return
        }

        const generation = holidaySourceGeneration
        const pending = Object.assign({}, holidayRequests)
        for (let i = 0; i < requestKeys.length; i++)
            pending[requestKeys[i]] = true
        holidayRequests = pending
        holidayFeedLoading = true
        holidayFetchFailed = false
        holidayRequestFirstYear = firstYear
        holidayRequestLastYear = lastYear
        calendarHolidayStatus = qsTr("Loading public holidays…")
        const primaryUrl = googleHolidayCalendarUrl(country)

        function failToBackup() {
            if (generation !== holidaySourceGeneration)
                return
            calendarHolidayStatus = qsTr("Updating public holidays…")
            requestOpenWorkdaysFallback()
        }

        function requestOpenWorkdaysFallback() {
            const collected = []
            let pendingYears = requestKeys.length
            let anyRequestSucceeded = false
            let settled = false

            function settleYear() {
                pendingYears -= 1
                if (pendingYears > 0 || settled || generation !== holidaySourceGeneration)
                    return
                settled = true
                finishHolidayRequests(requestKeys)
                if (collected.length > 0) {
                    try {
                        applyPublicHolidayEvents(collected, country, firstYear, lastYear)
                        loadQueuedHolidayRequest()
                        return
                    } catch (error) { }
                }
                calendarHolidayStatus = anyRequestSucceeded
                    ? qsTr("No holiday dates are available for this region.")
                    : qsTr("Could not refresh public holidays. Try again later.")
                holidayFetchFailed = true
                rebuildCalendar()
                loadQueuedHolidayRequest()
            }

            for (let i = 0; i < requestKeys.length; i++) {
                const targetYear = firstYear + i
                const request = new XMLHttpRequest()
                let yearSettled = false
                function settleCurrentYear(success) {
                    if (yearSettled)
                        return
                    yearSettled = true
                    if (generation !== holidaySourceGeneration) {
                        settleYear()
                        return
                    }
                    if (success) {
                        try {
                            const payload = JSON.parse(String(request.responseText || "{}"))
                            if (String(payload.code || "").toUpperCase() !== country
                                || Number(payload.year) !== targetYear
                                || !Array.isArray(payload.holidays))
                                throw new Error("Invalid public holiday response")
                            anyRequestSucceeded = true
                            for (let j = 0; j < payload.holidays.length; j++) {
                                const item = payload.holidays[j]
                                const date = String(item?.date || "").slice(0, 10)
                                const name = String(item?.name || "").trim()
                                if (!/^\d{4}-\d{2}-\d{2}$/.test(date) || !name)
                                    continue
                                collected.push({
                                    id: "holiday-" + country.toLowerCase() + "-" + date + "-" + j,
                                    date: date,
                                    title: name,
                                    description: item.estimated ? qsTr("Estimated date; may change.") : qsTr("Public holiday"),
                                    estimated: item.estimated === true,
                                    category: "holiday",
                                    source: "holiday"
                                })
                            }
                        } catch (error) { }
                    }
                    settleYear()
                }
                request.onreadystatechange = function() {
                    if (request.readyState !== XMLHttpRequest.DONE || yearSettled)
                        return
                    settleCurrentYear(request.status >= 200 && request.status < 300)
                }
                request.onerror = function() { settleCurrentYear(false) }
                request.ontimeout = function() { settleCurrentYear(false) }
                request.timeout = 10000
                try {
                    request.open("GET", "https://openworkdays.com/api/v1/" + country.toLowerCase() + "/" + targetYear + ".json")
                    request.send()
                } catch (error) {
                    settleCurrentYear(false)
                }
            }
        }

        if (primaryUrl.length === 0) {
            failToBackup()
            return
        }

        const request = new XMLHttpRequest()
        let completed = false
        function googleFailed() {
            if (completed)
                return
            completed = true
            if (generation !== holidaySourceGeneration)
                return
            failToBackup()
        }
        request.onreadystatechange = function() {
            if (request.readyState !== XMLHttpRequest.DONE || completed)
                return
            if (generation !== holidaySourceGeneration) {
                completed = true
                return
            }
            if (request.status < 200 || request.status >= 300) {
                googleFailed()
                return
            }
            try {
                const icsText = String(request.responseText || "").replace(/^\uFEFF/, "")
                if (!icsText.toUpperCase().includes("BEGIN:VCALENDAR"))
                    throw new Error("Invalid public holiday response")
                const parsed = parseHolidayIcs(icsText, firstYear, lastYear)
                applyPublicHolidayEvents(parsed, country, firstYear, lastYear)
                finishHolidayRequests(requestKeys)
                completed = true
                loadQueuedHolidayRequest()
            } catch (error) {
                googleFailed()
            }
        }
        request.onerror = googleFailed
        request.ontimeout = googleFailed
        request.timeout = 9000
        try {
            request.open("GET", primaryUrl)
            request.send()
        } catch (error) {
            googleFailed()
        }
    }

    function unescapeIcs(value) {
        return String(value || "")
            .replace(/\\n/gi, "\n")
            .replace(/\\,/g, ",")
            .replace(/\\;/g, ";")
            .replace(/\\\\/g, "\\")
    }

    function icsDateKey(value) {
        const match = String(value || "").match(/(\d{4})(\d{2})(\d{2})/)
        return match ? `${match[1]}-${match[2]}-${match[3]}` : ""
    }

    function parseHolidayIcs(icsText, requestedFirstYear, requestedLastYear) {
        const firstYear = isFinite(Number(requestedFirstYear)) ? Number(requestedFirstYear) : Math.max(1900, viewYear - 1)
        const lastYear = isFinite(Number(requestedLastYear)) ? Number(requestedLastYear) : Math.min(2200, viewYear + 2)
        // RFC 5545 folded content lines continue after CRLF/LF plus one space or tab.
        const raw = String(icsText || "")
            .replace(/\r\n/g, "\n")
            .replace(/\r/g, "\n")
            .replace(/\n[ \t]/g, "")
        const lines = raw.split("\n")
        const parsed = []
        const recurrenceOverrides = []
        const seriesDurations = Object.create(null)
        const weekdayCodes = { SU: 0, MO: 1, TU: 2, WE: 3, TH: 4, FR: 5, SA: 6 }

        function dateNumber(key) {
            if (!/^\d{4}-\d{2}-\d{2}$/.test(String(key || "")))
                return NaN
            const parts = key.split("-").map(Number)
            const stamp = Date.UTC(parts[0], parts[1] - 1, parts[2])
            const check = new Date(stamp)
            return check.getUTCFullYear() === parts[0] && check.getUTCMonth() === parts[1] - 1 && check.getUTCDate() === parts[2]
                ? stamp : NaN
        }

        function addDays(key, amount) {
            const stamp = dateNumber(key)
            if (!isFinite(stamp))
                return ""
            const date = new Date(stamp + amount * 86400000)
            return root.makeKey(date.getUTCFullYear(), date.getUTCMonth(), date.getUTCDate())
        }

        function parseRule(ruleText) {
            const values = {}
            const chunks = String(ruleText || "").split(";")
            for (let i = 0; i < chunks.length; i++) {
                const pair = chunks[i].split("=")
                if (pair.length > 1)
                    values[String(pair[0]).toUpperCase()] = pair.slice(1).join("=").toUpperCase()
            }
            return values
        }

        function parseByDay(value) {
            const result = []
            const tokens = String(value || "").split(",")
            for (let i = 0; i < tokens.length; i++) {
                const match = tokens[i].match(/^([+-]?\d+)?(SU|MO|TU|WE|TH|FR|SA)$/)
                if (match)
                    result.push({ ordinal: match[1] ? Number(match[1]) : 0, weekday: weekdayCodes[match[2]] })
            }
            return result
        }

        function dayMatchesRule(year, month, day, ruleDay, monthLength) {
            const weekday = new Date(Date.UTC(year, month - 1, day)).getUTCDay()
            if (weekday !== ruleDay.weekday)
                return false
            if (!ruleDay.ordinal)
                return true
            const actualOrdinal = ruleDay.ordinal > 0
                ? Math.floor((day - 1) / 7) + 1
                : -(Math.floor((monthLength - day) / 7) + 1)
            return actualOrdinal === ruleDay.ordinal
        }

        function uniqueSorted(values) {
            const seen = ({})
            return values.filter(value => {
                if (seen[value]) return false
                seen[value] = true
                return true
            }).sort()
        }

        function selectSetPositions(values, positions) {
            if (positions.length === 0)
                return values
            const selected = []
            for (let i = 0; i < positions.length; i++) {
                const position = positions[i]
                const index = position > 0 ? position - 1 : values.length + position
                if (index >= 0 && index < values.length && selected.indexOf(values[index]) === -1)
                    selected.push(values[index])
            }
            return selected.sort()
        }

        function recurrenceDates(startKey, ruleText) {
            if (!ruleText)
                return [startKey]
            const rule = parseRule(ruleText)
            const frequency = rule.FREQ || ""
            if (!["DAILY", "WEEKLY", "MONTHLY", "YEARLY"].includes(frequency))
                return [startKey]

            const baseStamp = dateNumber(startKey)
            if (!isFinite(baseStamp))
                return []
            const base = startKey.split("-").map(Number)
            const baseYear = base[0], baseMonth = base[1], baseDay = base[2]
            const interval = Math.max(1, Math.min(366, Number(rule.INTERVAL) || 1))
            const countLimit = Math.max(0, Math.min(10000, Number(rule.COUNT) || 0))
            const untilKey = rule.UNTIL ? icsDateKey(rule.UNTIL) : ""
            const untilStamp = untilKey ? dateNumber(untilKey) : NaN
            const lastStamp = dateNumber(root.makeKey(lastYear, 11, 31))
            const byMonths = rule.BYMONTH ? rule.BYMONTH.split(",").map(Number).filter(v => v >= 1 && v <= 12) : []
            const byMonthDays = rule.BYMONTHDAY ? rule.BYMONTHDAY.split(",").map(Number).filter(v => v !== 0 && Math.abs(v) <= 31) : []
            const byDays = parseByDay(rule.BYDAY)
            const setPositions = rule.BYSETPOS ? rule.BYSETPOS.split(",").map(Number).filter(v => v !== 0 && Math.abs(v) <= 366) : []
            const results = []
            let occurrenceCount = 0
            let finished = false

            function dateMatchesSelectors(key, allowOrdinal) {
                const parts = key.split("-").map(Number)
                const year = parts[0], month = parts[1], day = parts[2]
                if (byMonths.length > 0 && byMonths.indexOf(month) === -1)
                    return false
                const monthLength = new Date(Date.UTC(year, month, 0)).getUTCDate()
                if (byMonthDays.length > 0 && !byMonthDays.some(value => day === (value > 0 ? value : monthLength + value + 1)))
                    return false
                if (byDays.length > 0 && !byDays.some(ruleDay => {
                    const dayRule = allowOrdinal ? ruleDay : { ordinal: 0, weekday: ruleDay.weekday }
                    return dayMatchesRule(year, month, day, dayRule, monthLength)
                }))
                    return false
                return true
            }

            function addCandidates(candidates) {
                const values = selectSetPositions(uniqueSorted(candidates), setPositions)
                for (let i = 0; i < values.length; i++) {
                    const key = values[i]
                    const stamp = dateNumber(key)
                    if (!isFinite(stamp) || stamp < baseStamp || (isFinite(untilStamp) && stamp > untilStamp))
                        continue
                    occurrenceCount++
                    if (countLimit > 0 && occurrenceCount > countLimit) {
                        finished = true
                        break
                    }
                    if (stamp <= lastStamp && Number(key.slice(0, 4)) >= firstYear)
                        results.push(key)
                    if (countLimit > 0 && occurrenceCount >= countLimit) {
                        finished = true
                        break
                    }
                }
            }

            if (frequency === "DAILY" || frequency === "WEEKLY") {
                const baseWeekday = new Date(baseStamp).getUTCDay()
                const weekStart = weekdayCodes[rule.WKST] === undefined ? 1 : weekdayCodes[rule.WKST]
                const baseWeekStartStamp = baseStamp - ((baseWeekday - weekStart + 7) % 7) * 86400000
                for (let stamp = baseStamp; stamp <= lastStamp && !finished; stamp += 86400000) {
                    if (isFinite(untilStamp) && stamp > untilStamp)
                        break
                    let activePeriod = false
                    if (frequency === "DAILY") {
                        const dayOffset = Math.round((stamp - baseStamp) / 86400000)
                        activePeriod = dayOffset % interval === 0
                    } else {
                        const weekOffset = Math.floor((stamp - baseWeekStartStamp) / (7 * 86400000))
                        const weekday = new Date(stamp).getUTCDay()
                        const wantedDays = byDays.length > 0 ? byDays.map(item => item.weekday) : [baseWeekday]
                        activePeriod = weekOffset % interval === 0 && wantedDays.indexOf(weekday) !== -1
                    }
                    if (!activePeriod)
                        continue
                    const date = new Date(stamp)
                    const key = root.makeKey(date.getUTCFullYear(), date.getUTCMonth(), date.getUTCDate())
                    if (!dateMatchesSelectors(key, false))
                        continue
                    occurrenceCount++
                    if (countLimit > 0 && occurrenceCount > countLimit) {
                        finished = true
                        break
                    }
                    if (Number(key.slice(0, 4)) >= firstYear)
                        results.push(key)
                    if (countLimit > 0 && occurrenceCount >= countLimit)
                        finished = true
                }
                return results
            }

            if (frequency === "MONTHLY") {
                const baseMonthIndex = baseYear * 12 + baseMonth - 1
                const lastMonthIndex = lastYear * 12 + 11
                for (let monthIndex = baseMonthIndex; monthIndex <= lastMonthIndex && !finished; monthIndex++) {
                    if ((monthIndex - baseMonthIndex) % interval !== 0)
                        continue
                    const year = Math.floor(monthIndex / 12)
                    const month = (monthIndex % 12) + 1
                    if (byMonths.length > 0 && byMonths.indexOf(month) === -1)
                        continue
                    const monthLength = new Date(Date.UTC(year, month, 0)).getUTCDate()
                    let days = []
                    if (byMonthDays.length > 0) {
                        for (let i = 0; i < byMonthDays.length; i++) {
                            const day = byMonthDays[i] > 0 ? byMonthDays[i] : monthLength + byMonthDays[i] + 1
                            if (day >= 1 && day <= monthLength)
                                days.push(day)
                        }
                    } else if (byDays.length > 0) {
                        for (let i = 0; i < byDays.length; i++) {
                            const ruleDay = byDays[i]
                            if (ruleDay.ordinal) {
                                const firstWeekday = new Date(Date.UTC(year, month - 1, 1)).getUTCDay()
                                const lastWeekday = new Date(Date.UTC(year, month, 0)).getUTCDay()
                                const day = ruleDay.ordinal > 0
                                    ? 1 + ((ruleDay.weekday - firstWeekday + 7) % 7) + (ruleDay.ordinal - 1) * 7
                                    : monthLength - ((lastWeekday - ruleDay.weekday + 7) % 7) - (Math.abs(ruleDay.ordinal) - 1) * 7
                                if (day >= 1 && day <= monthLength) days.push(day)
                            } else {
                                for (let day = 1; day <= monthLength; day++)
                                    if (new Date(Date.UTC(year, month - 1, day)).getUTCDay() === ruleDay.weekday) days.push(day)
                            }
                        }
                    } else if (baseDay <= monthLength) {
                        days.push(baseDay)
                    }
                    if (byMonthDays.length > 0 && byDays.length > 0)
                        days = days.filter(day => byDays.some(ruleDay => dayMatchesRule(year, month, day, ruleDay, monthLength)))
                    const candidates = uniqueSorted(days.map(day => root.makeKey(year, month - 1, day)))
                    addCandidates(candidates)
                }
                return results
            }

            // YEARLY: BYSETPOS applies to the complete year's candidate set.
            for (let year = baseYear; year <= lastYear && !finished; year++) {
                if ((year - baseYear) % interval !== 0)
                    continue
                const months = byMonths.length > 0 ? byMonths : [baseMonth]
                let yearCandidates = []
                for (let monthIndex = 0; monthIndex < months.length; monthIndex++) {
                    const month = months[monthIndex]
                    const monthLength = new Date(Date.UTC(year, month, 0)).getUTCDate()
                    let days = []
                    if (byMonthDays.length > 0) {
                        for (let i = 0; i < byMonthDays.length; i++) {
                            const day = byMonthDays[i] > 0 ? byMonthDays[i] : monthLength + byMonthDays[i] + 1
                            if (day >= 1 && day <= monthLength) days.push(day)
                        }
                    } else if (byDays.length > 0) {
                        for (let i = 0; i < byDays.length; i++) {
                            const ruleDay = byDays[i]
                            if (ruleDay.ordinal) {
                                const firstWeekday = new Date(Date.UTC(year, month - 1, 1)).getUTCDay()
                                const lastWeekday = new Date(Date.UTC(year, month, 0)).getUTCDay()
                                const day = ruleDay.ordinal > 0
                                    ? 1 + ((ruleDay.weekday - firstWeekday + 7) % 7) + (ruleDay.ordinal - 1) * 7
                                    : monthLength - ((lastWeekday - ruleDay.weekday + 7) % 7) - (Math.abs(ruleDay.ordinal) - 1) * 7
                                if (day >= 1 && day <= monthLength) days.push(day)
                            } else {
                                for (let day = 1; day <= monthLength; day++)
                                    if (new Date(Date.UTC(year, month - 1, day)).getUTCDay() === ruleDay.weekday) days.push(day)
                            }
                        }
                    } else if (baseDay <= monthLength) {
                        days.push(baseDay)
                    }
                    if (byMonthDays.length > 0 && byDays.length > 0)
                        days = days.filter(day => byDays.some(ruleDay => dayMatchesRule(year, month, day, ruleDay, monthLength)))
                    for (let i = 0; i < days.length; i++)
                        yearCandidates.push(root.makeKey(year, month - 1, days[i]))
                }
                addCandidates(uniqueSorted(yearCandidates))
            }
            return results
        }

        let inside = false
        let startDate = ""
        let endDate = ""
        let title = ""
        let description = ""
        let uid = ""
        let recurrenceId = ""
        let rrule = ""
        let status = ""
        let rdates = []
        let exdates = []

        function commit() {
            // Holiday feeds can emit separate VEVENTs for moved, edited or
            // cancelled instances of a recurring series. Keep those until the
            // master event is parsed so the original occurrence can be removed.
            if (recurrenceId) {
                recurrenceOverrides.push({
                    uid: uid,
                    recurrenceId: recurrenceId,
                    startDate: startDate,
                    endDate: endDate,
                    title: title,
                    description: description,
                    status: status
                })
                return
            }
            if (!startDate || !title || status === "CANCELLED")
                return
            let occurrenceStarts = recurrenceDates(startDate, rrule)
            for (let i = 0; i < rdates.length; i++) {
                if (occurrenceStarts.indexOf(rdates[i]) === -1)
                    occurrenceStarts.push(rdates[i])
            }
            occurrenceStarts = uniqueSorted(occurrenceStarts).filter(key => exdates.indexOf(key) === -1)

            const startStamp = dateNumber(startDate)
            const endStamp = endDate ? dateNumber(endDate) : NaN
            const durationDays = isFinite(startStamp) && isFinite(endStamp) && endStamp > startStamp
                ? Math.min(14, Math.max(1, Math.round((endStamp - startStamp) / 86400000)))
                : 1
            if (uid)
                seriesDurations[uid] = durationDays

            for (let i = 0; i < occurrenceStarts.length; i++) {
                const occurrence = occurrenceStarts[i]
                const occurrenceYear = Number(occurrence.slice(0, 4))
                if (occurrenceYear < firstYear || occurrenceYear > lastYear)
                    continue
                for (let dayOffset = 0; dayOffset < durationDays; dayOffset++) {
                    const key = addDays(occurrence, dayOffset)
                    if (!key)
                        continue
                    parsed.push({
                        id: "ical-" + (uid || startDate + title) + "-" + key,
                        uid: uid,
                        date: key,
                        title: title,
                        description: description,
                        category: "calendar",
                        source: "holiday"
                    })
                }
            }
        }

        for (let i = 0; i < lines.length; i++) {
            const line = lines[i].trimEnd()
            if (line === "BEGIN:VEVENT") {
                inside = true
                startDate = ""; endDate = ""; title = ""; description = ""; uid = ""; recurrenceId = ""; rrule = ""; status = ""
                rdates = []; exdates = []
                continue
            }
            if (line === "END:VEVENT") {
                if (inside) commit()
                inside = false
                continue
            }
            if (!inside)
                continue
            const colon = line.indexOf(":")
            if (colon < 0)
                continue
            const field = line.slice(0, colon).split(";")[0].toUpperCase()
            const value = line.slice(colon + 1)
            if (field === "DTSTART") startDate = icsDateKey(value)
            else if (field === "DTEND") endDate = icsDateKey(value)
            else if (field === "SUMMARY") title = unescapeIcs(value).trim()
            else if (field === "DESCRIPTION") description = unescapeIcs(value)
            else if (field === "UID") uid = value.trim()
            else if (field === "RECURRENCE-ID") recurrenceId = icsDateKey(value)
            else if (field === "RRULE") rrule = value
            else if (field === "STATUS") status = value.trim().toUpperCase()
            else if (field === "RDATE" || field === "EXDATE") {
                const values = value.split(",")
                const destination = field === "RDATE" ? rdates : exdates
                for (let j = 0; j < values.length; j++) {
                    const key = icsDateKey(values[j])
                    if (key && destination.indexOf(key) === -1)
                        destination.push(key)
                }
            }
        }
        // Remove each master-series occurrence replaced by an exception. A
        // cancelled override leaves a gap; a moved or edited override adds its
        // replacement at the new date with the override's metadata.
        const replacedOccurrences = Object.create(null)
        for (let i = 0; i < recurrenceOverrides.length; i++) {
            const override = recurrenceOverrides[i]
            const duration = seriesDurations[override.uid] || 1
            for (let day = 0; day < duration; day++) {
                const key = addDays(override.recurrenceId, day)
                if (key)
                    replacedOccurrences[`${override.uid}|${key}`] = true
            }
        }
        const merged = parsed.filter(event => !replacedOccurrences[`${event.uid}|${event.date}`])
        for (let i = 0; i < recurrenceOverrides.length; i++) {
            const override = recurrenceOverrides[i]
            if (override.status === "CANCELLED" || !override.startDate || !override.title)
                continue
            const startStamp = dateNumber(override.startDate)
            const endStamp = override.endDate ? dateNumber(override.endDate) : NaN
            const duration = isFinite(startStamp) && isFinite(endStamp) && endStamp > startStamp
                ? Math.min(14, Math.max(1, Math.round((endStamp - startStamp) / 86400000)))
                : (seriesDurations[override.uid] || 1)
            const year = Number(override.startDate.slice(0, 4))
            if (year < firstYear || year > lastYear)
                continue
            for (let day = 0; day < duration; day++) {
                const key = addDays(override.startDate, day)
                if (!key)
                    continue
                merged.push({
                    id: "ical-" + (override.uid || override.startDate + override.title) + "-" + key,
                    uid: override.uid,
                    date: key,
                    title: override.title,
                    description: override.description,
                    category: "calendar",
                    source: "holiday"
                })
            }
        }
        return merged.sort((a, b) => String(a.date).localeCompare(String(b.date))
            || String(a.title).localeCompare(String(b.title))).slice(0, 2000)
    }
    function addSelectedDayEvent(title, description, category) {
        if (!selectedKey || !String(title || "").trim())
            return
        ControlBus.addCalendarEvent(selectedKey, title, description, category || "event")
        eventFormOpen = false
        eventCategory = "event"
        rebuildCalendar()
    }

    function removePersonalEvent(eventId) {
        ControlBus.removeCalendarEvent(eventId)
        rebuildCalendar()
    }

    function isoWeekNumber(dateObj) {
        // Treat calendar dates as date-only values. UTC arithmetic avoids DST and
        // local-offset shifts from moving a date across midnight.
        const target = new Date(Date.UTC(dateObj.getFullYear(), dateObj.getMonth(), dateObj.getDate()))
        const dayNum = (target.getUTCDay() + 6) % 7
        target.setUTCDate(target.getUTCDate() - dayNum + 3)
        const firstThursday = new Date(Date.UTC(target.getUTCFullYear(), 0, 4))
        const firstDayNum = (firstThursday.getUTCDay() + 6) % 7
        firstThursday.setUTCDate(firstThursday.getUTCDate() - firstDayNum + 3)
        return 1 + Math.round((target.getTime() - firstThursday.getTime()) / 604800000)
    }

    function rebuildCalendar() {
        const loc = settings.locale.length > 0 ? Qt.locale(settings.locale) : Qt.locale()
        const firstDay = ((Number(resolvedFirstDayOfWeek) % 7) + 7) % 7

        const headers = []
        for (let i = 0; i < 7; i++) {
            const jsDay = (firstDay + i) % 7
            const qtDay = jsDay === 0 ? 7 : jsDay
            headers.push(loc.dayName(qtDay, Locale.ShortFormat).slice(0, 2))
        }
        weekdayHeaders = headers

        // Refresh event snapshots before rendering date cells and dropdowns.
        // Async feed results can arrive after a list has already been opened, so
        // resize its viewport as well as replacing its model.
        upcomingEventRows = buildUpcomingEvents()
        monthHolidayRows = buildMonthHolidayRows()
        updateUpcomingListHeight()
        updateHolidayListHeight()

        // Use UTC for date-only arithmetic so DST/local UTC offsets cannot
        // shift a day into the previous or next calendar column.
        const firstDayUtc = new Date(Date.UTC(viewYear, viewMonth, 1))
        const offset = (firstDayUtc.getUTCDay() - firstDay + 7) % 7
        const firstCellUtc = Date.UTC(viewYear, viewMonth, 1 - offset)

        const days = []
        const weeks = []
        for (let i = 0; i < 42; i++) {
            const d = new Date(firstCellUtc + i * 86400000)
            const y = d.getUTCFullYear()
            const m = d.getUTCMonth()
            const dayNum = d.getUTCDate()
            const key = makeKey(y, m, dayNum)

            if (i % 7 === 0)
                // isoWeekNumber reads local calendar fields, so pass a local date
                // constructed from the UTC date parts above.
                weeks.push(isoWeekNumber(new Date(y, m, dayNum)))

            const dayEvents = eventsForDate(key)
            days.push({
                year: y,
                month: m,
                day: dayNum,
                key: key,
                isCurrentMonth: (m === viewMonth && y === viewYear),
                isToday: (key === todayKey),
                isWeekend: (d.getUTCDay() === 0 || d.getUTCDay() === 6),
                eventCount: dayEvents.length,
                hasHoliday: dayEvents.some(item => item.source === "holiday"),
                hasFestival: dayEvents.some(item => item.category === "festival")
            })
        }
        weekNumbersList = weeks
        calendarDays = days
    }

    function stepMonth(delta) {
        setDisplayedMonth(viewYear, viewMonth + delta)
        rebuildCalendar()
        loadPublicHolidays(viewYear)
        if (viewMonth === 0) loadPublicHolidays(viewYear - 1)
        if (viewMonth === 11) loadPublicHolidays(viewYear + 1)
    }

    function jumpToToday() {
        syncToday(false)
        setDisplayedMonth(todayYear, todayMonth)
        selectedYear = todayYear
        selectedMonth = todayMonth
        selectedDay = todayDay
        selectedKey = todayKey
        eventPaneOpen = false
        eventFormOpen = false
        eventCategory = "event"
        rebuildCalendar()
        loadPublicHolidays(viewYear)
        loadPublicHolidays(viewYear + 1)
    }

    function selectDay(cell) {
        selectedYear = cell.year
        selectedMonth = cell.month
        selectedDay = cell.day
        selectedKey = cell.key
        eventPaneOpen = true
        eventFormOpen = false
        eventCategory = "event"
        if (!cell.isCurrentMonth) {
            setDisplayedMonth(cell.year, cell.month)
            rebuildCalendar()
            loadPublicHolidays(viewYear)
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
    function collapseCalendarDetails() {
        eventPaneOpen = false
        eventFormOpen = false
        eventCategory = "event"
    }

    function togglePopup() {
        if (calendarDrawer.shown) {
            collapseCalendarDetails()
            calendarDrawer.close()
        } else {
            popoutPanel?.close()
            updateClock()
            jumpToToday()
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
                    // QLocale weekday names are Monday=1…Sunday=7; JS uses Sunday=0.
                    text: (root.settings.locale.length > 0 ? Qt.locale(root.settings.locale) : Qt.locale())
                        .standaloneDayName(root.todayDate.getDay() === 0 ? 7 : root.todayDate.getDay())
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
                            // Qt Quick Locale month indices are zero-based, like JavaScript Date.
                            text: `${(root.settings.locale.length > 0 ? Qt.locale(root.settings.locale) : Qt.locale()).standaloneMonthName(root.todayMonth)} ${root.todayYear}`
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

        // Also collapse the selected-day details when the drawer closes from
        // focus loss or an outside click, not only from the clock button.
        onShownChanged: {
            if (!shown) {
                root.collapseCalendarDetails()
                root.holidayListOpen = false
                root.upcomingListOpen = false
            }
        }

        bar: root.bar
        edge: root.bar.edge
        anchorItem: root
        padding: 14
        fillet: 12
        title: qsTr("Calendar")

        RowLayout {
            spacing: 14

            ColumnLayout {
                id: calendarMain
                Layout.preferredWidth: root.calendarGridWidth
                Layout.minimumWidth: root.calendarGridWidth
                Layout.maximumWidth: root.calendarGridWidth
                spacing: 10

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

                    Layout.alignment: Qt.AlignTop
                    implicitWidth: Math.round(todayRow.implicitWidth + 16)
                    implicitHeight: 26
                    radius: 8
                    color: todayBtnMouse.containsMouse
                        ? Qt.alpha(root.settings.accentColor, 0.22)
                        : Qt.alpha(root.settings.accentColor, 0.14)
                    border.width: 1
                    border.color: Qt.alpha(root.settings.accentColor, 0.32)
                    scale: todayBtnMouse.pressed ? 0.93 : 1.0

                    Behavior on color { ColorAnimation { duration: 150 } }
                    Behavior on border.color { ColorAnimation { duration: 150 } }
                    Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

                    Row {
                        id: todayRow
                        anchors.centerIn: parent
                        spacing: 5

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 4
                            height: 4
                            radius: 2
                            color: root.settings.accentColor
                        }

                        Label {
                            anchors.verticalCenter: parent.verticalCenter
                            text: qsTr("Today")
                            font.family: root.settings.popupFont.family
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                            color: root.settings.accentColor
                        }
                    }

                    MouseArea {
                        id: todayBtnMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.jumpToToday()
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
                Layout.preferredWidth: root.calendarGridWidth
                Layout.minimumWidth: root.calendarGridWidth
                Layout.maximumWidth: root.calendarGridWidth
                spacing: 0

                Label {
                    visible: root.settings.showWeekNumbers
                    Layout.preferredWidth: root.weekNumberColumnWidth
                    Layout.minimumWidth: root.weekNumberColumnWidth
                    Layout.maximumWidth: root.weekNumberColumnWidth
                    text: "Wk"
                    color: root.settings.popupTertiaryTextColor
                    font: root.settings.popupFont
                    horizontalAlignment: Text.AlignHCenter
                }

                Repeater {
                    model: root.weekdayHeaders

                    delegate: Text {
                        required property string modelData

                        Layout.fillWidth: false
                        Layout.preferredWidth: root.cellWidth
                        Layout.minimumWidth: root.cellWidth
                        Layout.maximumWidth: root.cellWidth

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
                Layout.preferredWidth: root.calendarGridWidth
                Layout.minimumWidth: root.calendarGridWidth
                Layout.maximumWidth: root.calendarGridWidth
                spacing: 0

                Repeater {
                    model: root.calendarDays.length / 7

                    delegate: RowLayout {
                        id: weekRow

                        required property int index

                        Layout.fillWidth: true
                        Layout.preferredWidth: root.calendarGridWidth
                        Layout.minimumWidth: root.calendarGridWidth
                        Layout.maximumWidth: root.calendarGridWidth
                        spacing: 0

                        Label {
                            visible: root.settings.showWeekNumbers
                            Layout.preferredWidth: root.weekNumberColumnWidth
                            Layout.minimumWidth: root.weekNumberColumnWidth
                            Layout.maximumWidth: root.weekNumberColumnWidth
                            Layout.preferredHeight: root.cellHeight
                            text: String(root.weekNumbersList[weekRow.index] ?? "")
                            color: root.settings.popupTertiaryTextColor
                            font.family: root.settings.popupFont.family
                            font.pixelSize: 10
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }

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

                                Rectangle {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.bottom: parent.bottom
                                    anchors.bottomMargin: 2
                                    width: 4
                                    height: 4
                                    radius: 2
                                    visible: (dayCell.cell?.eventCount ?? 0) > 0
                                    color: dayCell.cell?.hasHoliday === true || dayCell.cell?.hasFestival === true
                                        ? root.theme.colors.success
                                        : root.settings.accentColor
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

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                visible: ControlBus.calendarShowUpcomingEvents && root.upcomingEventRows.length > 0
                color: root.theme.colors.divider
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 5
                visible: ControlBus.calendarShowUpcomingEvents

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32
                    radius: 8
                    color: upcomingToggleMouse.containsMouse ? root.theme.colors.control : "transparent"
                    border.width: root.upcomingListOpen ? 1 : 0
                    border.color: Qt.alpha(root.settings.accentColor, 0.24)
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        Label {
                            text: qsTr("UPCOMING")
                            color: root.settings.popupTertiaryTextColor
                            font.family: root.settings.popupFont.family
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                        }
                        Rectangle {
                            Layout.preferredWidth: Math.max(22, upcomingCount.implicitWidth + 12)
                            Layout.preferredHeight: 19
                            radius: 6
                            color: Qt.alpha(root.settings.accentColor, 0.14)
                            Label {
                                id: upcomingCount
                                anchors.centerIn: parent
                                text: String(root.upcomingEventRows.length)
                                color: root.settings.accentColor
                                font.family: root.settings.popupFont.family
                                font.pixelSize: 10
                            }
                        }
                        Item { Layout.fillWidth: true }

                        Label {
                            text: root.upcomingListOpen ? "expand_less" : "expand_more"
                            color: root.settings.popupTertiaryTextColor
                            font.family: root.settings.iconFont.family
                            font.pixelSize: 16
                        }
                    }
                    MouseArea {
                        id: upcomingToggleMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.upcomingListOpen = !root.upcomingListOpen
                    }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: root.upcomingListHeight
                    Layout.minimumHeight: root.upcomingListHeight
                    Layout.maximumHeight: root.upcomingListHeight
                    clip: true
                    visible: root.upcomingListOpen || root.upcomingListHeight > 0
                    opacity: root.upcomingListOpen ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                    ScrollView {
                        id: upcomingScroll
                        anchors.fill: parent
                        clip: true
                        contentWidth: availableWidth
                        ScrollBar.vertical.policy: ScrollBar.AsNeeded
                        ColumnLayout {
                            width: upcomingScroll.availableWidth
                            spacing: 2
                            Label {
                                Layout.fillWidth: true
                                visible: root.upcomingEventRows.length === 0
                                text: root.holidayFeedLoading
                                    ? qsTr("Loading public holidays…")
                                    : (ControlBus.calendarEvents.length === 0
                                        ? (root.calendarHolidayStatus.length > 0 ? root.calendarHolidayStatus : qsTr("No upcoming events. Add a personal event to get started."))
                                        : qsTr("No upcoming events"))
                                color: root.settings.popupTertiaryTextColor
                                font.family: root.settings.popupFont.family
                                font.pixelSize: 11
                                padding: 8
                            }
                            Repeater {
                                model: root.upcomingEventRows
                                delegate: Rectangle {
                                    id: upcomingRow
                                    required property var modelData
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 30
                                    radius: 8
                                    color: upcomingRowMouse.containsMouse ? root.theme.colors.control : "transparent"
                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 7
                                        anchors.rightMargin: 7
                                        spacing: 9
                                        Label {
                                            text: String(upcomingRow.modelData.relText || "").length > 0
                                                ? upcomingRow.modelData.relText
                                                : Qt.locale().toString(new Date(Number(upcomingRow.modelData.date.slice(0, 4)), Number(upcomingRow.modelData.date.slice(5, 7)) - 1, Number(upcomingRow.modelData.date.slice(8, 10))), "d MMM")
                                            color: root.settings.accentColor
                                            font.family: root.settings.popupFont.family
                                            font.pixelSize: 10
                                            font.weight: Font.DemiBold
                                        }
                                        Label {
                                            Layout.fillWidth: true
                                            text: upcomingRow.modelData.title
                                            color: root.settings.popupTextColor
                                            font.family: root.settings.popupFont.family
                                            font.pixelSize: 11
                                            elide: Text.ElideRight
                                        }
                                    }
                                    MouseArea {
                                        id: upcomingRowMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.selectUpcomingEvent(upcomingRow.modelData)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: root.theme.colors.divider
                opacity: 0.8
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6
                visible: ControlBus.calendarShowPublicHolidays

                Rectangle {
                    id: holidayListToggle
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32
                    radius: 8
                    color: holidayListToggleMouse.containsMouse
                        ? root.theme.colors.control
                        : "transparent"
                    border.width: root.holidayListOpen ? 1 : 0
                    border.color: Qt.alpha(root.settings.accentColor, 0.24)
                    Behavior on color { ColorAnimation { duration: 130 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        spacing: 7

                        Label {
                            text: qsTr("HOLIDAYS")
                            color: root.settings.popupTertiaryTextColor
                            font.family: root.settings.popupFont.family
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                        }

                        Rectangle {
                            Layout.preferredWidth: Math.max(22, holidayCountLabel.implicitWidth + 12)
                            Layout.preferredHeight: 19
                            radius: 6
                            color: Qt.alpha(root.settings.accentColor, 0.14)
                            border.width: 1
                            border.color: Qt.alpha(root.settings.accentColor, 0.22)
                            Label {
                                id: holidayCountLabel
                                anchors.centerIn: parent
                                text: String(root.monthHolidayRows.length)
                                color: root.settings.accentColor
                                font.family: root.settings.popupFont.family
                                font.pixelSize: 10
                                font.weight: Font.DemiBold
                            }
                        }

                        Item { Layout.fillWidth: true }

                        Label {
                            text: root.holidayListOpen ? "expand_less" : "expand_more"
                            color: holidayListToggleMouse.containsMouse
                                ? root.settings.accentColor
                                : root.settings.popupTertiaryTextColor
                            font.family: root.settings.iconFont.family
                            font.pixelSize: 16
                            Behavior on color { ColorAnimation { duration: 130 } }
                        }
                    }

                    MouseArea {
                        id: holidayListToggleMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.holidayListOpen = !root.holidayListOpen
                    }
                }

                Item {
                    id: holidayListViewport
                    Layout.fillWidth: true
                    Layout.preferredHeight: root.holidayListHeight
                    Layout.minimumHeight: root.holidayListHeight
                    Layout.maximumHeight: root.holidayListHeight
                    clip: true
                    visible: root.holidayListOpen || root.holidayListHeight > 0
                    opacity: root.holidayListOpen ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

                    ScrollView {
                        id: holidayListScroll
                        anchors.fill: parent
                        clip: true
                        contentWidth: availableWidth
                        ScrollBar.vertical.policy: ScrollBar.AsNeeded

                        ColumnLayout {
                            width: holidayListScroll.availableWidth
                            spacing: 2

                            Label {
                                Layout.fillWidth: true
                                visible: root.monthHolidayRows.length === 0
                                text: root.calendarHolidayStatus.length > 0
                                    ? root.calendarHolidayStatus
                                    : qsTr("No holidays this month")
                                color: root.settings.popupTertiaryTextColor
                                font.family: root.settings.popupFont.family
                                font.pixelSize: 11
                                wrapMode: Text.WordWrap
                                padding: 8
                            }

                            Repeater {
                                model: root.monthHolidayRows
                                delegate: Rectangle {
                                    id: holidayItem
                                    required property var modelData
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 32
                                    radius: 7
                                    color: holidayItemMouse.containsMouse ? root.theme.colors.control : "transparent"
                                    Behavior on color { ColorAnimation { duration: 120 } }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 7
                                        anchors.rightMargin: 7
                                        spacing: 8

                                        Label {
                                            text: Qt.locale().toString(new Date(
                                                Number(holidayItem.modelData.date.slice(0, 4)),
                                                Number(holidayItem.modelData.date.slice(5, 7)) - 1,
                                                Number(holidayItem.modelData.date.slice(8, 10))
                                            ), "d MMM")
                                            color: root.settings.accentColor
                                            font.family: root.settings.popupFont.family
                                            font.pixelSize: 10
                                            font.weight: Font.DemiBold
                                        }

                                        Label {
                                            Layout.fillWidth: true
                                            text: holidayItem.modelData.title
                                            color: root.settings.popupTextColor
                                            font.family: root.settings.popupFont.family
                                            font.pixelSize: 11
                                            elide: Text.ElideRight
                                        }

                                        Label {
                                            visible: holidayItem.modelData.category === "festival"
                                            text: "celebration"
                                            color: root.settings.popupTertiaryTextColor
                                            font.family: root.settings.iconFont.family
                                            font.pixelSize: 13
                                        }
                                    }

                                    MouseArea {
                                        id: holidayItemMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.selectUpcomingEvent(holidayItem.modelData)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Sync status — a failed or in-flight fetch is never silent,
            // and a failure always carries a way forward
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                visible: root.calendarSyncBanner.length > 0

                Label {
                    text: ControlBus.isOnline ? "sync_problem" : "cloud_off"
                    color: root.calendarSyncFailed ? root.theme.colors.warning : root.settings.accentColor
                    font.family: root.settings.iconFont.family
                    font.pixelSize: 14
                }

                Text {
                    Layout.fillWidth: true
                    text: root.calendarSyncBanner
                    color: root.calendarSyncFailed ? root.settings.popupSecondaryTextColor : root.settings.popupTertiaryTextColor
                    font.family: root.settings.popupFont.family
                    font.pixelSize: 10
                    wrapMode: Text.WordWrap
                }

                Rectangle {
                    visible: root.calendarSyncFailed
                    Layout.preferredWidth: Math.round(retryLbl.implicitWidth + 20)
                    Layout.preferredHeight: 22
                    radius: 11
                    color: retryMouse.containsMouse ? Qt.alpha(root.settings.accentColor, 0.22) : Qt.alpha(root.settings.accentColor, 0.14)
                    border.width: 1
                    border.color: Qt.alpha(root.settings.accentColor, 0.32)

                    Behavior on color { ColorAnimation { duration: 150 } }

                    Label {
                        id: retryLbl
                        anchors.centerIn: parent
                        text: qsTr("Retry")
                        color: root.settings.accentColor
                        font.family: root.settings.popupFont.family
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: retryMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.retryCalendarSources()
                    }
                }
            }
            } // calendarMain

            Rectangle {
                visible: root.eventPaneWidth > 1
                Layout.preferredWidth: visible ? 1 : 0
                Layout.fillHeight: true
                color: root.theme.colors.divider
                opacity: root.eventPaneOpen ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            }

            ScrollView {
                id: eventDetailsScroll
                visible: root.eventPaneWidth > 1
                implicitWidth: root.eventPaneWidth
                Layout.preferredWidth: root.eventPaneWidth
                Layout.minimumWidth: 0
                Layout.maximumWidth: 280
                Layout.preferredHeight: calendarMain.implicitHeight
                Layout.minimumHeight: calendarMain.implicitHeight
                Layout.maximumHeight: calendarMain.implicitHeight
                clip: true
                contentWidth: availableWidth
                ScrollBar.vertical.policy: ScrollBar.AsNeeded
                opacity: root.eventPaneOpen ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 210; easing.type: Easing.OutCubic } }

                ColumnLayout {
                    id: eventDetailsPane
                    width: eventDetailsScroll.availableWidth
                    spacing: 9

                Label {
                    Layout.fillWidth: true
                    text: Qt.locale().toString(new Date(root.selectedYear, root.selectedMonth, root.selectedDay), "dddd, d MMMM")
                    color: root.settings.popupTextColor
                    font.family: root.settings.popupFont.family
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
                Label {
                    text: qsTr("EVENTS")
                    color: root.settings.popupTertiaryTextColor
                    font.family: root.settings.popupFont.family
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    visible: root.selectedDayEvents.length > 0
                    Repeater {
                        model: root.selectedDayEvents
                        delegate: Rectangle {
                            id: eventCard
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: eventCardTextCol.implicitHeight + 18
                            radius: 10
                            color: root.theme.colors.card
                            border.width: 1
                            border.color: root.theme.colors.cardBorder

                            ColumnLayout {
                                id: eventCardTextCol
                                anchors.fill: parent
                                anchors.margins: 9
                                spacing: 4
                                RowLayout {
                                    Layout.fillWidth: true
                                    Label {
                                        Layout.fillWidth: true
                                        text: eventCard.modelData.title || qsTr("Untitled event")
                                        color: root.settings.popupTextColor
                                        font.family: root.settings.popupFont.family
                                        font.pixelSize: 12
                                        font.weight: Font.DemiBold
                                        wrapMode: Text.WordWrap
                                    }
                                    Label {
                                        visible: eventCard.modelData.source === "custom"
                                        text: "close"
                                        color: root.settings.popupTertiaryTextColor
                                        font.family: root.settings.iconFont.family
                                        font.pixelSize: 15
                                        TapHandler {
                                            onTapped: root.removePersonalEvent(eventCard.modelData.id)
                                        }
                                    }
                                }
                                Label {
                                    Layout.fillWidth: true
                                    visible: String(eventCard.modelData.description || "").length > 0
                                    text: eventCard.modelData.description || ""
                                    color: root.settings.popupSecondaryTextColor
                                    font.family: root.settings.popupFont.family
                                    font.pixelSize: 11
                                    wrapMode: Text.WordWrap
                                }
                                Label {
                                    text: eventCard.modelData.source === "holiday" ? qsTr("PUBLIC HOLIDAY")
                                        : eventCard.modelData.category === "festival" ? qsTr("PERSONAL FESTIVAL")
                                        : eventCard.modelData.category === "birthday" ? qsTr("BIRTHDAY") : qsTr("PERSONAL EVENT")
                                    color: eventCard.modelData.source === "holiday" ? root.theme.colors.success : root.settings.accentColor
                                    font.family: root.settings.popupFont.family
                                    font.pixelSize: 9
                                    font.weight: Font.DemiBold
                                }
                            }
                        }
                    }
                }

                Label {
                    Layout.fillWidth: true
                    visible: root.selectedDayEvents.length === 0
                    text: qsTr("Nothing scheduled for this day. Add a personal event.")
                    color: root.settings.popupSecondaryTextColor
                    font.family: root.settings.popupFont.family
                    font.pixelSize: 11
                    wrapMode: Text.WordWrap
                }

                Label {
                    Layout.fillWidth: true
                    visible: root.calendarHolidayStatus.length > 0
                    text: root.calendarHolidayStatus
                    color: root.settings.popupTertiaryTextColor
                    font.family: root.settings.popupFont.family
                    font.pixelSize: 10
                    wrapMode: Text.WordWrap
                }

                Rectangle { Layout.fillWidth: true; height: 1; color: root.theme.colors.divider }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 34
                    radius: 9
                    color: root.settings.accentColor
                    opacity: addEventMouse.containsMouse ? 0.94 : 1
                    Behavior on opacity { NumberAnimation { duration: 120 } }
                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 7
                        Label {
                            text: "add"
                            font.family: root.settings.iconFont.family
                            font.pixelSize: 16
                            color: root.settings.todayTextColor
                        }
                        Label {
                            text: root.eventFormOpen ? qsTr("Close event form") : qsTr("Add an event")
                            color: root.settings.todayTextColor
                            font.family: root.settings.popupFont.family
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }
                    }
                    MouseArea {
                        id: addEventMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.eventFormOpen = !root.eventFormOpen
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    visible: root.eventFormOpen
                    spacing: 7
                    TextField {
                        id: eventTitleField
                        Layout.fillWidth: true
                        implicitHeight: 34
                        placeholderText: qsTr("Event title")
                        color: root.settings.popupTextColor
                        font.family: root.settings.popupFont.family
                        font.pixelSize: 12
                        background: Rectangle {
                            radius: 8
                            color: root.settings.controlColor
                            border.width: 1
                            border.color: root.settings.controlBorderColor
                        }
                    }
                    TextArea {
                        id: eventDescriptionField
                        Layout.fillWidth: true
                        Layout.preferredHeight: 66
                        placeholderText: qsTr("Details (optional)")
                        color: root.settings.popupTextColor
                        font.family: root.settings.popupFont.family
                        font.pixelSize: 11
                        wrapMode: TextArea.Wrap
                        background: Rectangle {
                            radius: 8
                            color: root.settings.controlColor
                            border.width: 1
                            border.color: root.settings.controlBorderColor
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 5
                        Repeater {
                            model: [
                                { value: "event", label: qsTr("Event") },
                                { value: "festival", label: qsTr("Festival") },
                                { value: "birthday", label: qsTr("Birthday") }
                            ]
                            delegate: Rectangle {
                                id: eventCategoryChip
                                required property var modelData
                                Layout.fillWidth: true
                                Layout.preferredHeight: 28
                                radius: 8
                                color: root.eventCategory === modelData.value ? Qt.alpha(root.settings.accentColor, 0.18) : root.settings.controlColor
                                border.width: 1
                                border.color: root.eventCategory === modelData.value ? root.settings.accentColor : root.settings.controlBorderColor
                                Label {
                                    anchors.centerIn: parent
                                    text: eventCategoryChip.modelData.label
                                    color: root.eventCategory === eventCategoryChip.modelData.value ? root.settings.accentColor : root.settings.popupSecondaryTextColor
                                    font.family: root.settings.popupFont.family
                                    font.pixelSize: 10
                                    font.weight: root.eventCategory === eventCategoryChip.modelData.value ? Font.DemiBold : Font.Normal
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.eventCategory = eventCategoryChip.modelData.value
                                }
                            }
                        }
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 32
                        radius: 8
                        color: root.settings.controlColor
                        border.width: 1
                        border.color: root.settings.controlBorderColor
                        Label {
                            anchors.centerIn: parent
                            text: qsTr("Save event")
                            color: root.settings.popupTextColor
                            font.family: root.settings.popupFont.family
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (!eventTitleField.text.trim())
                                    return
                                root.addSelectedDayEvent(eventTitleField.text, eventDescriptionField.text, root.eventCategory)
                                eventTitleField.text = ""
                                eventDescriptionField.text = ""
                            }
                        }
                    }
                } // eventDetailsPane
            } // eventDetailsScroll
        }
    }
}

}
