pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Themes
import "../../layouts"
import "../bus"

Item {
    id: root

    // SETTINGS
    component Settings: QtObject {
        required property Theme theme

        // Bar display (compact two-tone pill)
        property string dateFormat: ControlBus.prefs.clockDateStyle
        property string timeFormat: (ControlBus.clock24Hour ? "HH:mm" : "hh:mm") + (ControlBus.prefs.clockSeconds ? ":ss" : "") + (ControlBus.clock24Hour ? "" : " AP")
        property string locale: ""
        property bool showDate: ControlBus.prefs.clockDisplay !== "time"
        property bool showTime: ControlBus.prefs.clockDisplay !== "date"
        property bool showIcon: ControlBus.clockShowIcon

        // Optional world clocks, managed from Settings → Widgets → Clock.
        property var timeZones: ControlBus.clockTimeZones

        // Calendar behavior
        property bool showWeekNumbers: ControlBus.calendarShowWeekNumbers
        // -1 = locale default, 0 = Sunday, 1 = Monday
        property int firstDayOfWeek: ControlBus.calendarFirstDayOfWeek

        // Optional global hotkey (e.g. "alt+shift+c")
        property string hotkey: ControlBus.clockHotkey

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
    readonly property int cellHeight: 40
    readonly property int weekNumberColumnWidth: settings.showWeekNumbers ? 26 : 0
    // Keep the header and date grid on the exact same fixed-width columns.
    readonly property int calendarGridWidth: weekNumberColumnWidth + (7 * cellWidth)

    // Live clock state
    property string barDateText: ""
    property string barTimeText: ""
    property string heroMainTimeText: ""
    property string heroSecondsText: ""
    property string heroPeriodText: ""
    property string heroDateText: ""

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
    property string calendarPage: "day"
    property bool eventFormOpen: false
    property string eventCategory: "event"
    property string calendarHolidayStatus: ""
    property bool holidayFetchFailed: false
    readonly property bool calendarSyncFailed: holidayFetchFailed
    readonly property var selectedDayEvents: eventsForDate(selectedKey)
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
        return `${loc.standaloneMonthName(viewMonth, Locale.LongFormat)} ${viewYear}`
    }

    readonly property var todayDate: new Date(todayYear, todayMonth, todayDay)

    visible: ControlBus.clockEnabled
    implicitWidth: ControlBus.clockEnabled ? Math.max(64, Math.round(barContent.implicitWidth + 20)) : 0
    implicitHeight: ControlBus.clockEnabled ? 28 : 0

    Connections {
        target: ControlBus
        function onClock24HourChanged() { root.updateClock() }
        function onPrefsChanged() {
            Qt.callLater(root.updateClock)
            // Turning seconds on must not wait for the next minute
            tickTimer.interval = tickTimer.nextInterval()
            tickTimer.restart()
        }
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
    property real popoutCornerRadius: theme.popup.radius
    readonly property var popoutPanel: bar.popout ?? null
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
                metaText: `${dayRel} · ${offsetStr}`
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

    function allCalendarEvents() {
        const sources = [
            ControlBus.calendarEvents || [],
            ControlBus.calendarShowPublicHolidays ? (publicHolidayEvents || []) : [],
            ControlBus.notesTodoSyncCalendar ? (ControlBus.syncedTodoEvents || []) : []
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
        calendarPage = "day"
        eventFormOpen = false
        rebuildCalendar()
        loadPublicHolidays(viewYear)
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
                    } catch (error) { console.warn("Clock:", error) }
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
                request.timeout = 10000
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
                        } catch (error) { console.warn("Clock:", error) }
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
        request.timeout = 10000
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

        upcomingEventRows = buildUpcomingEvents()
        monthHolidayRows = buildMonthHolidayRows()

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
        calendarPage = "day"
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
        calendarPage = "day"
        eventFormOpen = false
        eventCategory = "event"
        if (!cell.isCurrentMonth) {
            setDisplayedMonth(cell.year, cell.month)
            rebuildCalendar()
            loadPublicHolidays(viewYear)
        }
    }

    function collapseCalendarDetails() {
        calendarPage = "day"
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

    // QML's XMLHttpRequest has no working timeout: give up on a holiday request that never answers
    Timer {
        interval: 30000
        running: root.holidayFeedLoading
        onTriggered: {
            root.holidaySourceGeneration += 1
            root.finishHolidayRequests(Object.keys(root.holidayRequests))
            root.calendarHolidayStatus = qsTr("Could not refresh public holidays. Try again later.")
            root.holidayFetchFailed = true
            root.rebuildCalendar()
            root.loadQueuedHolidayRequest()
        }
    }

    Timer {
        id: tickTimer
        function nextInterval(): int {
            if (calendarDrawer.shown || root.hasSecondsInBar)
                return 1000
            const now = new Date()
            return Math.max(1000, (60 - now.getSeconds()) * 1000 - now.getMilliseconds() + 50)
        }
        interval: nextInterval()
        running: true
        repeat: false
        onTriggered: {
            root.updateClock()
            interval = nextInterval()
            restart()
        }
    }

    SbHotkey {
        action: "clockHotkey"
        keys: ControlBus.clockEnabled ? ControlBus.clockHotkey.trim() : ""
        onActivated: root.togglePopup()
    }

    // BAR TRIGGER PILL (28px height, 10px radius)
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: root.width
        height: 28
        radius: 12
        color: "transparent"
        border.width: 0
        scale: barMouse.pressed ? 0.96 : 1.0

        Behavior on color { ColorAnimation { duration: ControlBus.motionHoverDuration } }
        Behavior on scale { NumberAnimation { duration: ControlBus.motionPressDuration; easing.type: Easing.OutCubic } }

        Row {
            id: barContent
            anchors.centerIn: parent
            spacing: 7

            Label {
                visible: root.settings.showIcon
                anchors.verticalCenter: parent.verticalCenter
                text: "schedule"
                font.family: root.theme.bar.iconFont.family
                font.pixelSize: root.theme.bar.iconFont.pixelSize - 3
                color: calendarDrawer.shown ? root.settings.accentColor : root.theme.colors.textSecondary

                Behavior on color { ColorAnimation { duration: ControlBus.ms(150) } }
            }

            Label {
                id: barDateLabel
                visible: root.settings.showDate && root.barDateText.length > 0
                anchors.verticalCenter: parent.verticalCenter
                text: root.barDateText
                font.family: root.theme.bar.font.family
                font.pixelSize: root.theme.bar.font.pixelSize
                font.weight: Font.Medium
                font.letterSpacing: root.theme.bar.font.letterSpacing
                color: root.theme.colors.textSecondary
            }

            Rectangle {
                visible: ControlBus.prefs.clockSeparator && root.settings.showTime && barDateLabel.visible && root.barTimeText.length > 0
                anchors.verticalCenter: parent.verticalCenter
                width: 3
                height: 3
                radius: 2
                color: calendarDrawer.shown
                    ? Qt.alpha(root.settings.accentColor, 0.85)
                    : Qt.alpha(root.theme.colors.textTertiary, 0.70)

                Behavior on color { ColorAnimation { duration: ControlBus.ms(150) } }
            }

            Label {
                visible: root.settings.showTime
                anchors.verticalCenter: parent.verticalCenter
                text: root.barTimeText
                font.family: root.theme.bar.font.family
                font.pixelSize: root.theme.bar.font.pixelSize
                font.weight: Font.DemiBold
                font.letterSpacing: root.theme.bar.font.letterSpacing
                color: ControlBus.prefs.clockAccentTime ? root.settings.accentColor : root.theme.colors.text
            }

            // Live Pomodoro / Timer / Stopwatch badge synced via ControlBus
            Row {
                visible: ControlBus.prefs.clockShowTimer && ControlBus.activeTimerText !== ""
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
                    font.pixelSize: root.theme.bar.font.pixelSize - 1
                    font.weight: Font.DemiBold
                    color: ControlBus.activeTimerRunning ? root.settings.accentColor : root.theme.colors.textSecondary
                }
            }
        }

        MouseArea {
            id: barMouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: function(mouse) {
                if (mouse.button === Qt.RightButton) {
                    if (ControlBus.prefs.clockShowTimer && ControlBus.activeTimerText !== "")
                        ControlBus.toggleActiveTimer()
                } else {
                    root.togglePopup()
                }
            }
        }
    }

    // The popup's pieces, in the same card style as the weather and battery popups
    component CalendarCard: Rectangle {
        radius: 12
        color: root.theme.colors.card
        border.width: 1
        border.color: root.theme.colors.cardBorder
    }

    component CalendarButton: Rectangle {
        id: button

        property string text
        property bool icon: false
        property bool checked: false
        signal clicked()

        implicitWidth: Math.max(26, buttonLabel.implicitWidth + (icon ? 8 : 18))
        implicitHeight: 26
        radius: 8
        color: checked ? root.settings.accentColor
            : buttonMouse.containsMouse ? root.theme.colors.controlHover : root.theme.colors.control
        Behavior on color { ColorAnimation { duration: ControlBus.ms(120) } }

        Text {
            id: buttonLabel
            anchors.centerIn: parent
            text: button.text
            color: button.checked ? root.settings.todayTextColor : root.settings.popupTextColor
            font.family: button.icon ? root.settings.iconFont.family : root.settings.popupFont.family
            font.pixelSize: button.icon ? 14 : ControlBus.fs(11)
            font.weight: button.icon ? Font.Normal : Font.DemiBold
        }

        MouseArea {
            id: buttonMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: button.clicked()
        }
    }

    component CalendarRow: Rectangle {
        id: entry

        property string title
        property string detail
        property string value
        property color marker: "transparent"
        property bool removable: false
        signal clicked()
        signal removed()

        implicitHeight: 42
        radius: 10
        color: entryMouse.containsMouse ? root.theme.colors.hover : root.theme.colors.card

        MouseArea {
            id: entryMouse
            anchors.fill: parent
            hoverEnabled: true
            onClicked: entry.clicked()
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 8
            spacing: 8

            Rectangle {
                visible: entry.marker.a > 0
                implicitWidth: 3
                implicitHeight: 22
                radius: 2
                color: entry.marker
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Text {
                    Layout.fillWidth: true
                    text: entry.title
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: root.settings.popupTextColor
                    font.family: root.settings.popupFont.family
                    font.pixelSize: ControlBus.fs(12)
                }
                Text {
                    Layout.fillWidth: true
                    text: entry.detail
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: root.settings.popupTertiaryTextColor
                    font.family: root.settings.popupFont.family
                    font.pixelSize: ControlBus.fs(10)
                }
            }

            Text {
                visible: text !== ""
                text: entry.value
                color: root.settings.popupTextColor
                font.family: root.settings.popupFont.family
                font.pixelSize: ControlBus.fs(14)
                font.weight: Font.DemiBold
                font.features: ({ "tnum": 1 })
            }

            CalendarButton {
                visible: entry.removable
                text: "close"
                icon: true
                onClicked: entry.removed()
            }
        }
    }

    // THE POPOUTS — the bar's shared panel (layouts/Popout.qml), like
    // every other widget: the hover panel carries the compact date,
    // the click-pinned full panel carries the calendar.
    property Component popout: Component {
        Item {
            implicitWidth: 150
            implicitHeight: 60

            ColumnLayout {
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
                        font.pixelSize: ControlBus.fs(34)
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

    IslandDrawer {
        id: calendarDrawer

        // Also collapse the selected-day details when the drawer closes from
        // focus loss or an outside click, not only from the clock button.
        onShownChanged: {
            if (!shown) {
                root.collapseCalendarDetails()
            }
        }

        bar: root.bar
        edge: root.bar.edge
        anchorItem: root
        padding: 14
        fillet: 12
        title: qsTr("Calendar")

        RowLayout {
            spacing: 8

            // LEFT — the month
            CalendarCard {
                Layout.preferredWidth: root.calendarGridWidth + 16
                Layout.preferredHeight: 320

                ColumnLayout {
                    x: 8
                    y: 8
                    width: root.calendarGridWidth
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        Text {
                            Layout.fillWidth: true
                            Layout.leftMargin: 6
                            text: root.monthYearText
                            color: root.settings.popupTextColor
                            font: root.settings.popupTitleFont
                        }

                        CalendarButton {
                            text: qsTr("Today")
                            onClicked: root.jumpToToday()
                        }

                        Repeater {
                            model: [{ glyph: "chevron_left", offset: -1 }, { glyph: "chevron_right", offset: 1 }]
                            delegate: CalendarButton {
                                required property var modelData
                                text: modelData.glyph
                                icon: true
                                onClicked: root.stepMonth(modelData.offset)
                            }
                        }
                    }

                    Row {
                        Label {
                            visible: root.settings.showWeekNumbers
                            width: root.weekNumberColumnWidth
                            text: qsTr("Wk")
                            color: root.settings.popupTertiaryTextColor
                            font.family: root.settings.popupFont.family
                            font.pixelSize: ControlBus.fs(11)
                            horizontalAlignment: Text.AlignHCenter
                        }
                        Repeater {
                            model: root.weekdayHeaders
                            delegate: Text {
                                required property string modelData
                                width: root.cellWidth
                                text: modelData
                                color: root.settings.popupTertiaryTextColor
                                font.family: root.settings.popupFont.family
                                font.pixelSize: ControlBus.fs(11)
                                horizontalAlignment: Text.AlignHCenter
                            }
                        }
                    }

                    Column {
                        Repeater {
                            model: root.calendarDays.length / 7

                            delegate: Row {
                                id: weekRow
                                required property int index

                                Label {
                                    visible: root.settings.showWeekNumbers
                                    width: root.weekNumberColumnWidth
                                    height: root.cellHeight
                                    text: String(root.weekNumbersList[weekRow.index] ?? "")
                                    color: root.settings.popupTertiaryTextColor
                                    font.family: root.settings.popupFont.family
                                    font.pixelSize: ControlBus.fs(10)
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                }

                                Repeater {
                                    model: 7

                                    delegate: Item {
                                        id: dayCell
                                        required property int index
                                        readonly property var cell: root.calendarDays[weekRow.index * 7 + dayCell.index] ?? null
                                        readonly property bool today: cell?.isToday === true
                                        readonly property bool selected: cell?.key === root.selectedKey

                                        width: root.cellWidth
                                        height: root.cellHeight

                                        Rectangle {
                                            anchors.centerIn: parent
                                            width: 32
                                            height: 32
                                            radius: 10
                                            color: dayCell.today ? root.settings.accentColor
                                                : dayMouse.containsMouse ? root.theme.colors.hover : "transparent"
                                            border.width: dayCell.selected && !dayCell.today ? 1 : 0
                                            border.color: root.settings.accentColor
                                            Behavior on color { ColorAnimation { duration: ControlBus.ms(120) } }
                                        }

                                        Label {
                                            anchors.centerIn: parent
                                            text: dayCell.cell ? dayCell.cell.day : ""
                                            color: dayCell.today ? root.settings.todayTextColor
                                                : dayCell.cell?.isCurrentMonth === true
                                                    ? root.settings.popupTextColor
                                                    : root.settings.popupTertiaryTextColor
                                            font.family: root.settings.popupFont.family
                                            font.pixelSize: ControlBus.fs(12)
                                            font.weight: dayCell.today ? Font.DemiBold : Font.Normal
                                        }

                                        Rectangle {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            anchors.bottom: parent.bottom
                                            anchors.bottomMargin: 4
                                            width: 4
                                            height: 4
                                            radius: 2
                                            visible: (dayCell.cell?.eventCount ?? 0) > 0
                                            color: dayCell.today ? root.settings.todayTextColor
                                                : dayCell.cell?.hasHoliday === true || dayCell.cell?.hasFestival === true
                                                    ? root.theme.colors.success : root.settings.accentColor
                                        }

                                        MouseArea {
                                            id: dayMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: if (dayCell.cell) root.selectDay(dayCell.cell)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // RIGHT — time, then one list at a time
            ColumnLayout {
                Layout.preferredWidth: 300
                Layout.maximumWidth: 300
                Layout.preferredHeight: 320
                Layout.maximumHeight: 320
                spacing: 8

                CalendarCard {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 76

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        anchors.topMargin: 8
                        anchors.bottomMargin: 8
                        spacing: 0

                        RowLayout {
                            spacing: 4

                            Label {
                                Layout.alignment: Qt.AlignBaseline
                                text: root.heroMainTimeText
                                color: root.settings.popupTextColor
                                font.family: root.settings.popupFont.family
                                font.pixelSize: ControlBus.fs(28)
                                font.weight: Font.DemiBold
                                font.features: ({ "tnum": 1 })
                            }
                            Label {
                                Layout.alignment: Qt.AlignBaseline
                                text: root.heroSecondsText
                                color: root.settings.popupTertiaryTextColor
                                font.family: root.settings.popupFont.family
                                font.pixelSize: ControlBus.fs(14)
                                font.features: ({ "tnum": 1 })
                            }
                            Label {
                                Layout.alignment: Qt.AlignBaseline
                                visible: root.is12HourFormat
                                text: root.heroPeriodText
                                color: root.settings.popupSecondaryTextColor
                                font.family: root.settings.popupFont.family
                                font.pixelSize: ControlBus.fs(12)
                                font.weight: Font.DemiBold
                            }
                        }

                        Label {
                            Layout.fillWidth: true
                            text: root.heroDateText
                            elide: Text.ElideRight
                            color: root.settings.popupSecondaryTextColor
                            font.family: root.settings.popupFont.family
                            font.pixelSize: ControlBus.fs(12)
                        }
                    }
                }

                Rectangle {
                    id: tabs

                    readonly property var pages: [
                        { id: "day", name: qsTr("Day"), shown: true },
                        { id: "upcoming", name: qsTr("Upcoming"), shown: ControlBus.calendarShowUpcomingEvents },
                        { id: "holidays", name: qsTr("Holidays"), shown: ControlBus.calendarShowPublicHolidays },
                        { id: "clocks", name: qsTr("Clocks"), shown: root.worldClockRows.length > 0 }
                    ].filter(page => page.shown)
                    // Falls back to the day when the open tab is turned off
                    readonly property int current: Math.max(0, pages.findIndex(page => page.id === root.calendarPage))
                    readonly property string page: pages[current].id
                    readonly property real segment: (width - 6) / pages.length

                    Layout.fillWidth: true
                    Layout.preferredHeight: 30
                    radius: 10
                    color: root.theme.colors.card
                    border.width: 1
                    border.color: root.theme.colors.cardBorder

                    SbSlidingHighlight {
                        x: 3 + tabs.current * tabs.segment
                        y: 3
                        width: tabs.segment
                        height: 24
                        radius: 8
                        color: root.settings.accentColor
                        border.width: 0
                    }

                    Row {
                        x: 3
                        y: 3
                        Repeater {
                            model: tabs.pages
                            delegate: Text {
                                id: tab
                                required property var modelData
                                width: tabs.segment
                                height: 24
                                text: modelData.name
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                color: tabs.page === modelData.id ? root.settings.todayTextColor : root.settings.popupSecondaryTextColor
                                font.family: root.settings.popupFont.family
                                font.pixelSize: ControlBus.fs(11)
                                font.weight: Font.DemiBold

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.calendarPage = tab.modelData.id
                                }
                            }
                        }
                    }
                }

                CalendarCard {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true

                    // SELECTED DAY
                    ScrollView {
                        id: dayScroll
                        anchors.fill: parent
                        anchors.margins: 8
                        visible: tabs.page === "day"
                        clip: true
                        contentWidth: availableWidth

                        ColumnLayout {
                            width: dayScroll.availableWidth
                            spacing: 6

                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    Layout.fillWidth: true
                                    Layout.leftMargin: 4
                                    text: Qt.locale().toString(new Date(root.selectedYear, root.selectedMonth, root.selectedDay), "dddd, d MMMM")
                                    color: root.settings.popupTextColor
                                    font: root.settings.popupTitleFont
                                    elide: Text.ElideRight
                                }
                                CalendarButton {
                                    text: root.eventFormOpen ? "close" : "add"
                                    icon: true
                                    onClicked: root.eventFormOpen = !root.eventFormOpen
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                visible: root.eventFormOpen
                                spacing: 6

                                TextField {
                                    id: eventTitleField
                                    Layout.fillWidth: true
                                    implicitHeight: 32
                                    placeholderText: qsTr("Event title")
                                    color: root.settings.popupTextColor
                                    font.family: root.settings.popupFont.family
                                    font.pixelSize: ControlBus.fs(12)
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
                                    Layout.preferredHeight: 52
                                    placeholderText: qsTr("Details (optional)")
                                    color: root.settings.popupTextColor
                                    font.family: root.settings.popupFont.family
                                    font.pixelSize: ControlBus.fs(11)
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
                                    spacing: 4
                                    Repeater {
                                        model: [
                                            { value: "event", label: qsTr("Event") },
                                            { value: "festival", label: qsTr("Festival") },
                                            { value: "birthday", label: qsTr("Birthday") }
                                        ]
                                        delegate: CalendarButton {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            text: modelData.label
                                            checked: root.eventCategory === modelData.value
                                            onClicked: root.eventCategory = modelData.value
                                        }
                                    }
                                }
                                CalendarButton {
                                    Layout.fillWidth: true
                                    text: qsTr("Save event")
                                    checked: true
                                    onClicked: {
                                        if (!eventTitleField.text.trim())
                                            return
                                        root.addSelectedDayEvent(eventTitleField.text, eventDescriptionField.text, root.eventCategory)
                                        eventTitleField.text = ""
                                        eventDescriptionField.text = ""
                                    }
                                }
                            }

                            Repeater {
                                model: root.selectedDayEvents
                                delegate: CalendarRow {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    title: modelData.title || qsTr("Untitled event")
                                    detail: modelData.description || (modelData.source === "holiday" ? qsTr("Public holiday")
                                        : modelData.category === "festival" ? qsTr("Festival")
                                        : modelData.category === "birthday" ? qsTr("Birthday") : qsTr("Personal event"))
                                    marker: modelData.source === "holiday" ? root.theme.colors.success : root.settings.accentColor
                                    removable: modelData.source === "custom"
                                    onRemoved: root.removePersonalEvent(modelData.id)
                                }
                            }

                            SbEmptyState {
                                Layout.fillWidth: true
                                Layout.topMargin: 16
                                visible: root.selectedDayEvents.length === 0 && !root.eventFormOpen
                                glyph: "event_available"
                                title: qsTr("Nothing scheduled")
                                color: root.settings.popupSecondaryTextColor
                            }
                        }
                    }

                    // UPCOMING AND HOLIDAYS share one list
                    ListView {
                        id: eventList
                        anchors.fill: parent
                        anchors.margins: 8
                        visible: tabs.page === "upcoming" || tabs.page === "holidays"
                        clip: true
                        spacing: 4
                        boundsBehavior: Flickable.StopAtBounds
                        model: tabs.page === "holidays" ? root.monthHolidayRows : root.upcomingEventRows

                        delegate: CalendarRow {
                            required property var modelData
                            width: eventList.width
                            title: modelData.title
                            detail: String(modelData.relText || "").length > 0 ? modelData.relText
                                : Qt.locale().toString(new Date(Number(modelData.date.slice(0, 4)),
                                    Number(modelData.date.slice(5, 7)) - 1, Number(modelData.date.slice(8, 10))), "d MMM")
                            marker: modelData.source === "holiday" ? root.theme.colors.success : root.settings.accentColor
                            onClicked: {
                                root.selectUpcomingEvent(modelData)
                                root.calendarPage = "day"
                            }
                        }
                    }

                    SbEmptyState {
                        anchors.centerIn: parent
                        width: parent.width - 24
                        visible: eventList.visible && eventList.count === 0
                        glyph: "event_busy"
                        title: root.calendarHolidayStatus.length > 0 ? root.calendarHolidayStatus
                            : tabs.page === "holidays" ? qsTr("No holidays this month") : qsTr("No upcoming events")
                        color: root.settings.popupSecondaryTextColor
                    }

                    // WORLD CLOCKS
                    ListView {
                        id: clockList
                        anchors.fill: parent
                        anchors.margins: 8
                        visible: tabs.page === "clocks"
                        clip: true
                        spacing: 4
                        boundsBehavior: Flickable.StopAtBounds
                        model: root.worldClockRows

                        delegate: CalendarRow {
                            required property var modelData
                            width: clockList.width
                            title: modelData.label
                            detail: modelData.metaText
                            value: modelData.timeText
                        }
                    }
                }

                // A failed or loading holiday fetch is never silent
                RowLayout {
                    Layout.fillWidth: true
                    visible: root.calendarSyncBanner.length > 0
                    spacing: 8

                    Text {
                        Layout.fillWidth: true
                        text: root.calendarSyncBanner
                        color: root.calendarSyncFailed ? root.theme.colors.warning : root.settings.popupTertiaryTextColor
                        font.family: root.settings.popupFont.family
                        font.pixelSize: ControlBus.fs(10)
                        wrapMode: Text.WordWrap
                    }
                    CalendarButton {
                        visible: root.calendarSyncFailed
                        text: qsTr("Retry")
                        onClicked: root.retryCalendarSources()
                    }
                }
            }
        }
    }

}
