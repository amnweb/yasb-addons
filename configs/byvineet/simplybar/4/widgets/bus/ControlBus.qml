pragma Singleton

import QtQuick
import Yasb
import Yasb.Common

// ControlBus — shared state, cross-bar signaling, and user-settings persistence (DataFolder).
QtObject {
    id: bus

    readonly property DataFolder dataFolder: DataFolder {}

    readonly property string projectName: "SimplyBar"
    readonly property string projectVersion: "4.0.0"
    readonly property int currentConfigVersion: 10

    // Cross-bar runtime state
    property bool ccOpen: false
    property bool notesTodoOpen: false
    property bool onboardingOpen: false
    property bool settingsOpen: false

    // Shared live timer badge for the Clock bar widget
    // activeTimerKind: "" | "pomodoro" | "timer" | "stopwatch"
    property string activeTimerKind: ""
    property string activeTimerText: ""
    property bool activeTimerRunning: false

    // Shared music accent color
    property color mediaAccent: "transparent"
    property bool hasMediaAccent: false

    // Shared Matugen Material You palette
    property var matugenPalette: null

    // Centralized persistent user settings
    readonly property string settingsFilePath: {
        try {
            return dataFolder.file("user-settings.json")
        } catch (e) {
            return ""
        }
    }

    property bool settingsLoaded: false
    property bool isFirstLaunch: false

    // Onboarding
    property bool onboardingCompleted: false

    // Appearance
    property string themeMode: "wallpaper"   // "wallpaper" | "dark" | "light"
    property string customAccent: ""         // "" = auto (wallpaper or Windows accent), or "#RRGGBB"
    property real surfaceOpacity: 0.70       // 0.45 .. 0.95
    property int barRadius: 18               // 8 .. 24
    property int barPadding: 12
    property int barSpacing: 6
    property int barRailHeight: 5
    property bool barShowBorder: true
    property int popupRadius: 18
    property int barFontSize: 13
    property int popupFontSize: 13
    property int barIconSize: 16

    // Media
    property bool mediaEnabled: true
    property bool mediaDynamicAccent: true
    property bool mediaShowDepthColor: true
    property bool mediaShowVisualizer: true
    property string mediaVisualizerPreset: "bars"   // "bars" | "mirror" | "waves" | "dots" | "none"
    property int mediaVisualizerSensitivity: 74
    property bool mediaShowLyrics: true
    property string mediaLyricsClientId: ""
    // Positive values delay the lyric playhead relative to the track (milliseconds).
    property int mediaLyricsOffsetMs: 350
    property string mediaLyricsLayout: "horizontal"   // "horizontal" | "vertical"

    // Weather
    property bool weatherEnabled: true
    property string weatherCity: ""
    property real weatherLat: 0
    property real weatherLon: 0
    property string weatherUnits: "metric"   // "metric" | "imperial"
    property bool weatherShowLocation: false
    // Last successful custom-city forecast, used while offline or during refresh.
    property string weatherCacheKey: ""
    property var weatherCacheData: ({})

    // Widgets visibility & options
    function detectSystem24Hour(): bool {
        const fmt = Qt.locale().timeFormat(Locale.ShortFormat)
        return fmt.toLowerCase().indexOf("ap") === -1 && fmt.indexOf("a") === -1
    }

    property bool clockEnabled: true
    property bool clockShowDate: true
    property bool clockShowIcon: false
    property bool clock24Hour: detectSystem24Hour()
    property bool batteryEnabled: true
    property bool batteryAlertsEnabled: true
    property int batteryLowThreshold: 20
    property int batteryCriticalThreshold: 10
    property string batteryLowAlertTitle: "Low battery"
    property string batteryLowAlertMessage: "Battery is at %1%. Consider connecting your charger."
    property string batteryCriticalAlertTitle: "Battery critically low"
    property string batteryCriticalAlertMessage: "Battery is at %1%. Connect your charger now."
    property bool systrayEnabled: true
    property bool controlCenterPillEnabled: true
    property bool controlCenterEnabled: true
    property string controlCenterHotkey: "alt+shift+c"
    property string clockHotkey: ""
    property string weatherHotkey: ""
    property string batteryHotkey: ""
    property string wallpapersHotkey: "alt+e"
    property bool controlCenterOpenOnHover: true
    property string controlCenterEdgeScreen: "all"   // "all" | "primary" | "none"
    property bool controlCenterSourceSelector: true
    property string controlCenterDndMode: "priority"
    property bool controlCenterStayOpen: false
    property int controlCenterWidth: 350
    property int controlCenterHeight: 0
    property bool controlCenterShowUserCard: true
    property bool controlCenterShowUserAvatar: true
    property bool controlCenterShowUserName: true
    property bool controlCenterShowUserEmail: true
    property var controlCenterQuickTiles: ["nightLight", "theme", "microphone", "dnd", "snip"]
    property var controlCenterMutedApps: []
    property int controlCenterMaxNotifs: 25
    property bool notesTodoEnabled: true
    property string notesTodoHotkey: "alt+shift+n"
    property bool notesTodoOpenOnHover: true
    property string notesTodoEdgeScreen: "all"       // "all" | "primary" | "none"

    // Active Window (optional bar pill)
    property bool activeWindowEnabled: false
    property bool activeWindowShowIcon: true
    property int activeWindowMaxWidth: 200

    // Performance Monitor (left edge, bottom half)
    property bool performanceEnabled: true
    property string performanceEdgeScreen: "all"     // "all" | "primary" | "none"
    property int performanceIntervalMs: 1500
    property bool notesTodoSyncCalendar: true
    property string notesTodoDefaultTab: "remember"
    property int notesTodoWidth: 350
    property int notesTodoHeight: 0
    property var syncedTodoEvents: []
    property var clockTimeZones: []
    property bool calendarShowWeekNumbers: false
    property int calendarFirstDayOfWeek: -1 // -1 = locale, 0 = Sunday, 1 = Monday
    property bool calendarShowPublicHolidays: true
    property bool calendarShowUpcomingEvents: true
    property string calendarCountryCode: "IN"
    property var calendarEvents: []
    // Cached public-holiday entries for offline viewing.
    property var calendarHolidayCache: []
    property string calendarHolidayCacheCountry: "IN"
    property double calendarHolidayCacheUpdatedMs: 0
    property bool wallpapersEnabled: true
    property bool wallpapersShowInBar: true
    property string wallpaperFolder: ""      // "" = default %USERPROFILE%/Pictures/Wallpapers
    property string wallpaperTransition: "random"
    property int wallpaperTransitionDuration: 800

    // Behavior / Hot Corners
    property bool hotCornersEnabled: true
    property bool hotCornersShowOsd: true
    property bool hotCornersInvertWheel: false
    property int hotCornersVolumeStep: 2
    property int hotCornersBrightnessStep: 5
    property string hotCornersLeftAction: "brightness"  // brightness | volume | off
    property string hotCornersRightAction: "volume"     // brightness | volume | off
    property int hotCornersWidth: 10
    property int hotCornersHeight: 12

    property var barWidgetPositions: ({})

    // Shared connectivity
    // One source of truth for every widget, so offline states never depend
    // on each widget noticing on its own. OnlineStatus owns the probe.
    readonly property bool isOnline: (OnlineStatus.primary?.kind ?? "none") !== "none"
        && OnlineStatus.primary?.connectivity === "internet"
    signal onlineStatusChanged()
    onIsOnlineChanged: onlineStatusChanged()

    // Shared motion tokens
    // One motion language for every panel that grows out of the bar or a
    // screen edge: an overshooting spatial curve for the reveal, a quick
    // flat fade for the contents, and exits at 70% of the enter tempo on a
    // settle curve. Widgets and drawers reference these so hover cards,
    // the calendar drawer and the Control Center all move as one family.
    readonly property int motionSpatialDuration: 320
    readonly property list<real> motionSpatialCurve: [0.22, 1.08, 0.36, 1, 1, 1]
    readonly property int motionFadeDuration: 180
    readonly property list<real> motionFadeInCurve: [0.2, 0, 0, 1, 1, 1]
    readonly property list<real> motionFadeOutCurve: [0.3, 0, 0.8, 0.15, 1, 1]
    readonly property real motionExitScale: 0.68
    // Feedback tempo shared across the bar: hover fades and press scales.
    readonly property int motionHoverDuration: 150
    readonly property int motionPressDuration: 110

    // Registered themes so appearance changes update all bars immediately
    property var registeredThemes: []

    function registerTheme(targetTheme: var): void {
        if (!targetTheme)
            return
        for (let i = registeredThemes.length - 1; i >= 0; i--) {
            if (!registeredThemes[i])
                registeredThemes.splice(i, 1)
            else if (registeredThemes[i] === targetTheme) {
                applyAppearanceToTheme(targetTheme)
                return
            }
        }
        registeredThemes.push(targetTheme)
        applyAppearanceToTheme(targetTheme)
    }

    function unregisterTheme(targetTheme: var): void {
        if (!targetTheme)
            return
        for (let i = registeredThemes.length - 1; i >= 0; i--) {
            if (!registeredThemes[i] || registeredThemes[i] === targetTheme)
                registeredThemes.splice(i, 1)
        }
    }

    function applyAppearanceAll(): void {
        for (let i = registeredThemes.length - 1; i >= 0; i--) {
            const t = registeredThemes[i]
            if (!t || !t.colors) {
                registeredThemes.splice(i, 1)
                continue
            }
            try {
                applyAppearanceToTheme(t)
            } catch (e) {
                registeredThemes.splice(i, 1)
            }
        }
    }

    Component.onCompleted: loadSettings()

    property Timer saveTimer: Timer {
        interval: 250
        onTriggered: bus.saveSettingsNow()
    }


    function ensureLyricsClientId(): string {
        if (mediaLyricsClientId.length > 0)
            return mediaLyricsClientId
        mediaLyricsClientId = "simplybar-" + Date.now().toString(36) + "-" + Math.random().toString(36).slice(2, 10)
        scheduleSave()
        return mediaLyricsClientId
    }

    function scheduleSave(): void {
        if (settingsLoaded)
            saveTimer.restart()
    }

    function serializeSettings(): string {
        return JSON.stringify({
            configVersion: currentConfigVersion,
            onboardingCompleted: onboardingCompleted,
            themeMode: themeMode,
            customAccent: customAccent,
            surfaceOpacity: surfaceOpacity,
            barRadius: barRadius,
            barPadding: barPadding,
            barSpacing: barSpacing,
            barRailHeight: barRailHeight,
            barShowBorder: barShowBorder,
            popupRadius: popupRadius,
            barFontSize: barFontSize,
            popupFontSize: popupFontSize,
            barIconSize: barIconSize,
            mediaEnabled: mediaEnabled,
            mediaDynamicAccent: mediaDynamicAccent,
            mediaShowDepthColor: mediaShowDepthColor,
            mediaShowVisualizer: mediaShowVisualizer,
            mediaVisualizerPreset: mediaVisualizerPreset,
            mediaVisualizerSensitivity: mediaVisualizerSensitivity,
            mediaShowLyrics: mediaShowLyrics,
            mediaLyricsClientId: mediaLyricsClientId,
            mediaLyricsOffsetMs: mediaLyricsOffsetMs,
            mediaLyricsLayout: mediaLyricsLayout,
            weatherEnabled: weatherEnabled,
            weatherCity: weatherCity,
            weatherLat: weatherLat,
            weatherLon: weatherLon,
            weatherUnits: weatherUnits,
            weatherShowLocation: weatherShowLocation,
            weatherCacheKey: weatherCacheKey,
            weatherCacheData: weatherCacheData,
            clockEnabled: clockEnabled,
            clockShowDate: clockShowDate,
            clockShowIcon: clockShowIcon,
            clock24Hour: clock24Hour,
            batteryEnabled: batteryEnabled,
            batteryAlertsEnabled: batteryAlertsEnabled,
            batteryLowThreshold: batteryLowThreshold,
            batteryCriticalThreshold: batteryCriticalThreshold,
            batteryLowAlertTitle: batteryLowAlertTitle,
            batteryLowAlertMessage: batteryLowAlertMessage,
            batteryCriticalAlertTitle: batteryCriticalAlertTitle,
            batteryCriticalAlertMessage: batteryCriticalAlertMessage,
            systrayEnabled: systrayEnabled,
            clockTimeZones: clockTimeZones,
            calendarShowWeekNumbers: calendarShowWeekNumbers,
            calendarFirstDayOfWeek: calendarFirstDayOfWeek,
            calendarShowPublicHolidays: calendarShowPublicHolidays,
            calendarShowUpcomingEvents: calendarShowUpcomingEvents,
            calendarCountryCode: calendarCountryCode,
            calendarEvents: calendarEvents,
            calendarHolidayCache: calendarHolidayCache.slice(0, 1000),
            calendarHolidayCacheCountry: calendarHolidayCacheCountry,
            calendarHolidayCacheUpdatedMs: calendarHolidayCacheUpdatedMs,
            controlCenterPillEnabled: controlCenterPillEnabled,
            controlCenterEnabled: controlCenterEnabled,
            controlCenterHotkey: controlCenterHotkey,
            clockHotkey: clockHotkey,
            weatherHotkey: weatherHotkey,
            batteryHotkey: batteryHotkey,
            wallpapersHotkey: wallpapersHotkey,
            controlCenterOpenOnHover: controlCenterOpenOnHover,
            controlCenterEdgeScreen: controlCenterEdgeScreen,
            controlCenterSourceSelector: controlCenterSourceSelector,
            controlCenterDndMode: controlCenterDndMode,
            controlCenterStayOpen: controlCenterStayOpen,
            controlCenterWidth: controlCenterWidth,
            controlCenterHeight: controlCenterHeight,
            controlCenterShowUserCard: controlCenterShowUserCard,
            controlCenterShowUserAvatar: controlCenterShowUserAvatar,
            controlCenterShowUserName: controlCenterShowUserName,
            controlCenterShowUserEmail: controlCenterShowUserEmail,
            controlCenterQuickTiles: controlCenterQuickTiles,
            controlCenterMutedApps: controlCenterMutedApps,
            controlCenterMaxNotifs: controlCenterMaxNotifs,
            notesTodoEnabled: notesTodoEnabled,
            notesTodoHotkey: notesTodoHotkey,
            notesTodoOpenOnHover: notesTodoOpenOnHover,
            notesTodoEdgeScreen: notesTodoEdgeScreen,
            activeWindowEnabled: activeWindowEnabled,
            activeWindowShowIcon: activeWindowShowIcon,
            activeWindowMaxWidth: activeWindowMaxWidth,
            performanceEnabled: performanceEnabled,
            performanceEdgeScreen: performanceEdgeScreen,
            performanceIntervalMs: performanceIntervalMs,
            notesTodoSyncCalendar: notesTodoSyncCalendar,
            notesTodoDefaultTab: notesTodoDefaultTab,
            notesTodoWidth: notesTodoWidth,
            notesTodoHeight: notesTodoHeight,
            wallpapersEnabled: wallpapersEnabled,
            wallpapersShowInBar: wallpapersShowInBar,
            wallpaperFolder: wallpaperFolder,
            wallpaperTransition: wallpaperTransition,
            wallpaperTransitionDuration: wallpaperTransitionDuration,
            hotCornersEnabled: hotCornersEnabled,
            hotCornersShowOsd: hotCornersShowOsd,
            hotCornersInvertWheel: hotCornersInvertWheel,
            hotCornersVolumeStep: hotCornersVolumeStep,
            hotCornersBrightnessStep: hotCornersBrightnessStep,
            hotCornersLeftAction: hotCornersLeftAction,
            hotCornersRightAction: hotCornersRightAction,
            hotCornersWidth: hotCornersWidth,
            hotCornersHeight: hotCornersHeight,
            barWidgetPositions: barWidgetPositions
        }, null, 2)
    }

    function saveSettingsNow(): void {
        if (settingsFilePath === "")
            return
        try {
            FileStore.write(settingsFilePath, serializeSettings())
        } catch (e) {
            console.warn("ControlBus: failed to save user-settings.json:", e)
        }
    }

    function migrateSettings(data: var): var {
        if (!data || typeof data !== "object")
            return ({ configVersion: currentConfigVersion })
        const ver = typeof data.configVersion === "number" ? data.configVersion : 0
        if (ver < 2)
            data.configVersion = 2
        // v3 added bar widget positions.
        if (ver < 3) {
            data.configVersion = 3
            if (typeof data.barWidgetPositions !== "object" || data.barWidgetPositions === null)
                data.barWidgetPositions = {}
        }
        if (ver < 4)
            data.configVersion = 4
        // v5 retires the persisted Control Center composition preferences.
        if (ver < 5)
            data.configVersion = 5
        // v6 normalized the previous customization build.
        if (ver < 6)
            data.configVersion = 6
        // v7 keeps widget visibility and panel placement only.
        if (ver < 7)
            data.configVersion = 7
        // v8 adds lyric timing.
        if (ver < 8)
            data.configVersion = 8
        if (ver < 9)
            data.configVersion = 9
        // v10 persists a normalized India public-holiday snapshot for offline use.
        if (ver < 10)
            data.configVersion = 10
        return data
    }

    function loadSettings(): void {
        if (settingsFilePath === "") {
            settingsLoaded = true
            isFirstLaunch = true
            return
        }
        try {
            const raw = FileStore.read(settingsFilePath)
            if (!raw || String(raw).trim().length === 0) {
                isFirstLaunch = true
                onboardingCompleted = false
                settingsLoaded = true
                saveSettingsNow()
                return
            }
            const sourceData = JSON.parse(String(raw))
            const sourceVersion = typeof sourceData.configVersion === "number" ? sourceData.configVersion : 0
            const parsed = migrateSettings(sourceData)
            if (typeof parsed.onboardingCompleted === "boolean")
                onboardingCompleted = parsed.onboardingCompleted
            if (parsed.themeMode === "wallpaper" || parsed.themeMode === "dark" || parsed.themeMode === "light")
                themeMode = parsed.themeMode
            if (typeof parsed.customAccent === "string")
                customAccent = parsed.customAccent
            if (typeof parsed.surfaceOpacity === "number")
                surfaceOpacity = Math.max(0.45, Math.min(0.95, parsed.surfaceOpacity))
            if (typeof parsed.barRadius === "number")
                barRadius = Math.max(8, Math.min(24, Math.round(parsed.barRadius)))
            if (typeof parsed.barPadding === "number") barPadding = Math.max(4, Math.min(24, Math.round(parsed.barPadding)))
            if (typeof parsed.barSpacing === "number") barSpacing = Math.max(2, Math.min(16, Math.round(parsed.barSpacing)))
            if (typeof parsed.barRailHeight === "number") barRailHeight = Math.max(0, Math.min(8, Math.round(parsed.barRailHeight)))
            if (typeof parsed.barShowBorder === "boolean") barShowBorder = parsed.barShowBorder
            if (typeof parsed.popupRadius === "number") popupRadius = Math.max(10, Math.min(24, Math.round(parsed.popupRadius)))
            if (typeof parsed.barFontSize === "number") barFontSize = Math.max(11, Math.min(16, Math.round(parsed.barFontSize)))
            if (typeof parsed.popupFontSize === "number") popupFontSize = Math.max(11, Math.min(16, Math.round(parsed.popupFontSize)))
            if (typeof parsed.barIconSize === "number") barIconSize = Math.max(13, Math.min(20, Math.round(parsed.barIconSize)))

            if (typeof parsed.mediaEnabled === "boolean") mediaEnabled = parsed.mediaEnabled
            if (typeof parsed.mediaDynamicAccent === "boolean") mediaDynamicAccent = parsed.mediaDynamicAccent
            if (typeof parsed.mediaShowDepthColor === "boolean") mediaShowDepthColor = parsed.mediaShowDepthColor
            if (typeof parsed.mediaShowVisualizer === "boolean") mediaShowVisualizer = parsed.mediaShowVisualizer
            if (["bars", "mirror", "waves", "dots", "none"].indexOf(parsed.mediaVisualizerPreset) !== -1) mediaVisualizerPreset = parsed.mediaVisualizerPreset
            if (typeof parsed.mediaVisualizerSensitivity === "number") mediaVisualizerSensitivity = Math.max(20, Math.min(150, Math.round(parsed.mediaVisualizerSensitivity)))
            if (typeof parsed.mediaShowLyrics === "boolean") mediaShowLyrics = parsed.mediaShowLyrics
            if (typeof parsed.mediaLyricsClientId === "string") mediaLyricsClientId = parsed.mediaLyricsClientId
            if (typeof parsed.mediaLyricsOffsetMs === "number") mediaLyricsOffsetMs = Math.max(-1000, Math.min(1000, Math.round(parsed.mediaLyricsOffsetMs)))
            if (parsed.mediaLyricsLayout === "horizontal" || parsed.mediaLyricsLayout === "vertical") mediaLyricsLayout = parsed.mediaLyricsLayout

            if (typeof parsed.weatherEnabled === "boolean") weatherEnabled = parsed.weatherEnabled
            if (typeof parsed.weatherCity === "string") weatherCity = parsed.weatherCity
            if (typeof parsed.weatherLat === "number") weatherLat = parsed.weatherLat
            if (typeof parsed.weatherLon === "number") weatherLon = parsed.weatherLon
            if (parsed.weatherUnits === "metric" || parsed.weatherUnits === "imperial")
                weatherUnits = parsed.weatherUnits
            if (typeof parsed.weatherShowLocation === "boolean") weatherShowLocation = parsed.weatherShowLocation
            if (typeof parsed.weatherCacheKey === "string") weatherCacheKey = parsed.weatherCacheKey
            if (parsed.weatherCacheData && typeof parsed.weatherCacheData === "object") weatherCacheData = parsed.weatherCacheData

            if (typeof parsed.clockEnabled === "boolean") clockEnabled = parsed.clockEnabled
            if (typeof parsed.clockShowDate === "boolean") clockShowDate = parsed.clockShowDate
            if (typeof parsed.clockShowIcon === "boolean") clockShowIcon = parsed.clockShowIcon
            if (typeof parsed.clock24Hour === "boolean") clock24Hour = parsed.clock24Hour
            if (typeof parsed.batteryEnabled === "boolean") batteryEnabled = parsed.batteryEnabled
            if (typeof parsed.batteryAlertsEnabled === "boolean") batteryAlertsEnabled = parsed.batteryAlertsEnabled
            if (typeof parsed.batteryLowThreshold === "number") batteryLowThreshold = Math.max(2, Math.min(100, Math.round(parsed.batteryLowThreshold)))
            if (typeof parsed.batteryCriticalThreshold === "number") batteryCriticalThreshold = Math.max(1, Math.min(99, Math.round(parsed.batteryCriticalThreshold)))
            if (batteryCriticalThreshold >= batteryLowThreshold) batteryCriticalThreshold = Math.max(1, batteryLowThreshold - 1)
            if (typeof parsed.batteryLowAlertTitle === "string") batteryLowAlertTitle = parsed.batteryLowAlertTitle.slice(0, 120)
            if (typeof parsed.batteryLowAlertMessage === "string") batteryLowAlertMessage = parsed.batteryLowAlertMessage.slice(0, 240)
            if (typeof parsed.batteryCriticalAlertTitle === "string") batteryCriticalAlertTitle = parsed.batteryCriticalAlertTitle.slice(0, 120)
            if (typeof parsed.batteryCriticalAlertMessage === "string") batteryCriticalAlertMessage = parsed.batteryCriticalAlertMessage.slice(0, 240)
            if (typeof parsed.systrayEnabled === "boolean") systrayEnabled = parsed.systrayEnabled
            if (Array.isArray(parsed.clockTimeZones)) clockTimeZones = parsed.clockTimeZones.slice(0, 8)
            if (typeof parsed.calendarShowWeekNumbers === "boolean") calendarShowWeekNumbers = parsed.calendarShowWeekNumbers
            if (typeof parsed.calendarFirstDayOfWeek === "number") calendarFirstDayOfWeek = Math.max(-1, Math.min(1, Math.round(parsed.calendarFirstDayOfWeek)))
            if (typeof parsed.calendarShowPublicHolidays === "boolean") calendarShowPublicHolidays = parsed.calendarShowPublicHolidays
            if (typeof parsed.calendarShowUpcomingEvents === "boolean") calendarShowUpcomingEvents = parsed.calendarShowUpcomingEvents
            if (typeof parsed.calendarCountryCode === "string") calendarCountryCode = parsed.calendarCountryCode.toUpperCase().slice(0, 2)
            if (Array.isArray(parsed.calendarEvents)) calendarEvents = parsed.calendarEvents.slice(0, 500)
            const savedHolidayCache = Array.isArray(parsed.calendarHolidayCache)
                ? parsed.calendarHolidayCache
                : (Array.isArray(parsed.calendarIndiaHolidayCache) ? parsed.calendarIndiaHolidayCache : [])
            calendarHolidayCache = savedHolidayCache
                .filter(item => item && typeof item === "object"
                    && /^\d{4}-\d{2}-\d{2}$/.test(String(item.date || ""))
                    && typeof item.title === "string" && item.title.trim().length > 0)
                .slice(0, 1000)
                .map(item => ({
                    id: String(item.id || ("holiday-cache-" + item.date + "-" + item.title)).slice(0, 240),
                    date: String(item.date),
                    title: String(item.title).slice(0, 180),
                    description: item.estimated === true ? qsTr("Estimated date; may change.") : qsTr("Public holiday"),
                    estimated: item.estimated === true,
                    category: "holiday",
                    source: "holiday"
                }))
            if (typeof parsed.calendarHolidayCacheCountry === "string")
                calendarHolidayCacheCountry = parsed.calendarHolidayCacheCountry.toUpperCase().slice(0, 2)
            else if (Array.isArray(parsed.calendarIndiaHolidayCache))
                calendarHolidayCacheCountry = "IN"
            if (typeof parsed.calendarHolidayCacheUpdatedMs === "number")
                calendarHolidayCacheUpdatedMs = Math.max(0, parsed.calendarHolidayCacheUpdatedMs)
            else if (typeof parsed.calendarIndiaHolidayCacheUpdatedMs === "number")
                calendarHolidayCacheUpdatedMs = Math.max(0, parsed.calendarIndiaHolidayCacheUpdatedMs)
            else
                calendarHolidayCacheUpdatedMs = 0
            if (typeof parsed.controlCenterPillEnabled === "boolean") controlCenterPillEnabled = parsed.controlCenterPillEnabled
            if (typeof parsed.controlCenterEnabled === "boolean") controlCenterEnabled = parsed.controlCenterEnabled
            if (typeof parsed.controlCenterHotkey === "string" && parsed.controlCenterHotkey.trim() !== "") controlCenterHotkey = parsed.controlCenterHotkey.trim().toLowerCase().slice(0, 40)
            if (typeof parsed.clockHotkey === "string") clockHotkey = parsed.clockHotkey.trim().toLowerCase().slice(0, 40)
            if (typeof parsed.weatherHotkey === "string") weatherHotkey = parsed.weatherHotkey.trim().toLowerCase().slice(0, 40)
            if (typeof parsed.batteryHotkey === "string") batteryHotkey = parsed.batteryHotkey.trim().toLowerCase().slice(0, 40)
            if (typeof parsed.wallpapersHotkey === "string" && parsed.wallpapersHotkey.trim() !== "") wallpapersHotkey = parsed.wallpapersHotkey.trim().toLowerCase().slice(0, 40)
            if (typeof parsed.controlCenterOpenOnHover === "boolean") controlCenterOpenOnHover = parsed.controlCenterOpenOnHover
            if (["all", "primary", "none"].indexOf(parsed.controlCenterEdgeScreen) !== -1) controlCenterEdgeScreen = parsed.controlCenterEdgeScreen
            if (typeof parsed.controlCenterSourceSelector === "boolean") controlCenterSourceSelector = parsed.controlCenterSourceSelector
            if (parsed.controlCenterDndMode === "priority" || parsed.controlCenterDndMode === "alarms") controlCenterDndMode = parsed.controlCenterDndMode
            if (typeof parsed.controlCenterStayOpen === "boolean") controlCenterStayOpen = parsed.controlCenterStayOpen
            if (typeof parsed.controlCenterWidth === "number") controlCenterWidth = Math.max(320, Math.min(440, Math.round(parsed.controlCenterWidth)))
            if (typeof parsed.controlCenterHeight === "number") controlCenterHeight = parsed.controlCenterHeight <= 0 ? 0 : Math.max(360, Math.min(1400, Math.round(parsed.controlCenterHeight)))
            if (typeof parsed.controlCenterShowUserCard === "boolean") controlCenterShowUserCard = parsed.controlCenterShowUserCard
            if (typeof parsed.controlCenterShowUserAvatar === "boolean") controlCenterShowUserAvatar = parsed.controlCenterShowUserAvatar
            if (typeof parsed.controlCenterShowUserName === "boolean") controlCenterShowUserName = parsed.controlCenterShowUserName
            if (typeof parsed.controlCenterShowUserEmail === "boolean") controlCenterShowUserEmail = parsed.controlCenterShowUserEmail
            if (Array.isArray(parsed.controlCenterQuickTiles)) {
                const validTiles = ["nightLight", "theme", "microphone", "dnd", "snip"]
                const cleaned = []
                for (let i = 0; i < parsed.controlCenterQuickTiles.length; i++) {
                    const id = String(parsed.controlCenterQuickTiles[i])
                    if (validTiles.includes(id) && !cleaned.includes(id))
                        cleaned.push(id)
                }
                controlCenterQuickTiles = cleaned
            }
            if (Array.isArray(parsed.controlCenterMutedApps))
                controlCenterMutedApps = parsed.controlCenterMutedApps.map(a => String(a || "").trim().toLowerCase()).filter(a => a.length > 0).slice(0, 100)
            if (typeof parsed.controlCenterMaxNotifs === "number")
                controlCenterMaxNotifs = parsed.controlCenterMaxNotifs <= 0 ? 0 : Math.max(5, Math.min(50, Math.round(parsed.controlCenterMaxNotifs)))
            if (typeof parsed.notesTodoEnabled === "boolean") notesTodoEnabled = parsed.notesTodoEnabled
            if (typeof parsed.notesTodoHotkey === "string" && parsed.notesTodoHotkey.trim() !== "") notesTodoHotkey = parsed.notesTodoHotkey.trim().toLowerCase().slice(0, 40)
            if (typeof parsed.notesTodoOpenOnHover === "boolean") notesTodoOpenOnHover = parsed.notesTodoOpenOnHover
            if (["all", "primary", "none"].indexOf(parsed.notesTodoEdgeScreen) !== -1) notesTodoEdgeScreen = parsed.notesTodoEdgeScreen
            if (typeof parsed.activeWindowEnabled === "boolean") activeWindowEnabled = parsed.activeWindowEnabled
            if (typeof parsed.activeWindowShowIcon === "boolean") activeWindowShowIcon = parsed.activeWindowShowIcon
            if (typeof parsed.activeWindowMaxWidth === "number") activeWindowMaxWidth = Math.max(120, Math.min(340, Math.round(parsed.activeWindowMaxWidth)))
            if (typeof parsed.performanceEnabled === "boolean") performanceEnabled = parsed.performanceEnabled
            if (["all", "primary", "none"].indexOf(parsed.performanceEdgeScreen) !== -1) performanceEdgeScreen = parsed.performanceEdgeScreen
            if (typeof parsed.performanceIntervalMs === "number") performanceIntervalMs = Math.max(800, Math.min(5000, Math.round(parsed.performanceIntervalMs)))
            if (typeof parsed.notesTodoSyncCalendar === "boolean") notesTodoSyncCalendar = parsed.notesTodoSyncCalendar
            if (["remember", "notes", "todo"].includes(parsed.notesTodoDefaultTab)) notesTodoDefaultTab = parsed.notesTodoDefaultTab
            if (typeof parsed.notesTodoWidth === "number") notesTodoWidth = Math.max(320, Math.min(440, Math.round(parsed.notesTodoWidth)))
            if (typeof parsed.notesTodoHeight === "number") notesTodoHeight = parsed.notesTodoHeight <= 0 ? 0 : Math.max(360, Math.min(1400, Math.round(parsed.notesTodoHeight)))
            if (typeof parsed.wallpapersEnabled === "boolean") wallpapersEnabled = parsed.wallpapersEnabled
            if (typeof parsed.wallpapersShowInBar === "boolean") wallpapersShowInBar = parsed.wallpapersShowInBar
            if (typeof parsed.wallpaperFolder === "string") wallpaperFolder = parsed.wallpaperFolder
            if (["random", "circle", "circle_top", "diamond", "split", "sweep", "zoom", "hyperspeed"].includes(parsed.wallpaperTransition))
                wallpaperTransition = parsed.wallpaperTransition
            if (typeof parsed.wallpaperTransitionDuration === "number")
                wallpaperTransitionDuration = Math.max(200, Math.min(2000, Math.round(parsed.wallpaperTransitionDuration)))

            if (typeof parsed.hotCornersEnabled === "boolean") hotCornersEnabled = parsed.hotCornersEnabled
            if (typeof parsed.hotCornersShowOsd === "boolean") hotCornersShowOsd = parsed.hotCornersShowOsd
            if (typeof parsed.hotCornersInvertWheel === "boolean") hotCornersInvertWheel = parsed.hotCornersInvertWheel
            if (typeof parsed.hotCornersVolumeStep === "number") hotCornersVolumeStep = Math.max(1, Math.min(15, parsed.hotCornersVolumeStep))
            if (typeof parsed.hotCornersBrightnessStep === "number") hotCornersBrightnessStep = Math.max(1, Math.min(20, parsed.hotCornersBrightnessStep))
            if (["brightness", "volume", "off"].includes(parsed.hotCornersLeftAction)) hotCornersLeftAction = parsed.hotCornersLeftAction
            if (["brightness", "volume", "off"].includes(parsed.hotCornersRightAction)) hotCornersRightAction = parsed.hotCornersRightAction
            if (typeof parsed.hotCornersWidth === "number") hotCornersWidth = Math.max(8, Math.min(32, Math.round(parsed.hotCornersWidth)))
            if (typeof parsed.hotCornersHeight === "number") hotCornersHeight = Math.max(8, Math.min(32, Math.round(parsed.hotCornersHeight)))

            if (parsed.barWidgetPositions && typeof parsed.barWidgetPositions === "object") {
                const positions = {}
                for (const widget in parsed.barWidgetPositions) {
                    const slotName = String(parsed.barWidgetPositions[widget])
                    if (["left", "center", "right"].includes(slotName))
                        positions[widget] = slotName
                }
                barWidgetPositions = positions
            }

            isFirstLaunch = !onboardingCompleted
            settingsLoaded = true
            if (parsed.configVersion !== sourceVersion)
                saveSettingsNow()
        } catch (e) {
            console.warn("ControlBus: failed to parse user-settings.json, using defaults:", e)
            isFirstLaunch = true
            settingsLoaded = true
        }
    }

    function completeOnboarding(): void {
        onboardingCompleted = true
        isFirstLaunch = false
        onboardingOpen = false
        saveSettingsNow()
    }

    function resetToDefaults(keepOnboarding: bool): void {
        onboardingCompleted = keepOnboarding
        themeMode = "wallpaper"
        customAccent = ""
        surfaceOpacity = 0.70
        barRadius = 18
        barPadding = 12
        barSpacing = 6
        barRailHeight = 5
        barShowBorder = true
        popupRadius = 18
        barFontSize = 13
        popupFontSize = 13
        barIconSize = 16
        mediaEnabled = true
        mediaDynamicAccent = true
        mediaShowDepthColor = true
        mediaShowVisualizer = true
        mediaVisualizerPreset = "bars"
        mediaVisualizerSensitivity = 74
        mediaShowLyrics = true
        mediaLyricsOffsetMs = 350
        mediaLyricsLayout = "horizontal"
        weatherEnabled = true
        weatherCity = ""
        weatherLat = 0
        weatherLon = 0
        weatherUnits = "metric"
        weatherShowLocation = false
        weatherCacheKey = ""
        weatherCacheData = ({})
        clockEnabled = true
        clockShowDate = true
        clockShowIcon = false
        clock24Hour = detectSystem24Hour()
        batteryEnabled = true
        batteryAlertsEnabled = true
        batteryLowThreshold = 20
        batteryCriticalThreshold = 10
        batteryLowAlertTitle = "Low battery"
        batteryLowAlertMessage = "Battery is at %1%. Consider connecting your charger."
        batteryCriticalAlertTitle = "Battery critically low"
        batteryCriticalAlertMessage = "Battery is at %1%. Connect your charger now."
        systrayEnabled = true
        clockTimeZones = []
        calendarShowWeekNumbers = false
        calendarFirstDayOfWeek = -1
        calendarShowPublicHolidays = true
        calendarShowUpcomingEvents = true
        calendarCountryCode = "IN"
        calendarEvents = []
        calendarHolidayCache = []
        calendarHolidayCacheCountry = "IN"
        calendarHolidayCacheUpdatedMs = 0
        controlCenterPillEnabled = true
        controlCenterEnabled = true
        controlCenterHotkey = "alt+shift+c"
        clockHotkey = ""
        weatherHotkey = ""
        batteryHotkey = ""
        wallpapersHotkey = "alt+e"
        controlCenterOpenOnHover = true
        controlCenterEdgeScreen = "all"
        controlCenterSourceSelector = true
        controlCenterDndMode = "priority"
        controlCenterStayOpen = false
        controlCenterWidth = 350
        controlCenterHeight = 0
        controlCenterShowUserCard = true
        controlCenterShowUserAvatar = true
        controlCenterShowUserName = true
        controlCenterShowUserEmail = true
        controlCenterQuickTiles = ["nightLight", "theme", "microphone", "dnd", "snip"]
        controlCenterMutedApps = []
        controlCenterMaxNotifs = 25
        notesTodoEnabled = true
        notesTodoHotkey = "alt+shift+n"
        notesTodoOpenOnHover = true
        notesTodoEdgeScreen = "all"
        activeWindowEnabled = false
        activeWindowShowIcon = true
        activeWindowMaxWidth = 200
        performanceEnabled = true
        performanceEdgeScreen = "all"
        performanceIntervalMs = 1500
        notesTodoSyncCalendar = true
        notesTodoDefaultTab = "remember"
        notesTodoWidth = 360
        notesTodoHeight = 0
        wallpapersEnabled = true
        wallpapersShowInBar = false
        wallpaperFolder = ""
        hotCornersEnabled = true
        hotCornersShowOsd = true
        hotCornersInvertWheel = false
        hotCornersVolumeStep = 2
        hotCornersBrightnessStep = 5
        hotCornersLeftAction = "brightness"
        hotCornersRightAction = "volume"
        hotCornersWidth = 10
        hotCornersHeight = 12
        barWidgetPositions = ({})
        saveSettingsNow()
        applyAppearanceAll()
    }

    function setSetting(key: string, value: var): void {
        bus[key] = value
        scheduleSave()
        if (key === "themeMode" || key === "customAccent" || key === "surfaceOpacity"
            || key === "popupRadius" || key === "barFontSize" || key === "popupFontSize" || key === "barIconSize")
            applyAppearanceAll()
    }

    function toggleQuickTile(tileId: string): void {
        const arr = (controlCenterQuickTiles || []).slice()
        const idx = arr.indexOf(tileId)
        if (idx >= 0)
            arr.splice(idx, 1)
        else
            arr.push(tileId)
        controlCenterQuickTiles = arr
        scheduleSave()
    }

    function moveQuickTile(tileId: string, delta: int): void {
        const arr = (controlCenterQuickTiles || []).slice()
        const idx = arr.indexOf(tileId)
        const next = idx + delta
        if (idx < 0 || next < 0 || next >= arr.length)
            return
        const tmp = arr[idx]
        arr[idx] = arr[next]
        arr[next] = tmp
        controlCenterQuickTiles = arr
        scheduleSave()
    }

    function muteNotifApp(appName: string): void {
        const key = String(appName || "").trim().toLowerCase()
        if (!key)
            return
        const arr = (controlCenterMutedApps || []).slice()
        if (!arr.includes(key)) {
            arr.push(key)
            controlCenterMutedApps = arr
            scheduleSave()
        }
    }

    function unmuteNotifApp(appName: string): void {
        const key = String(appName || "").trim().toLowerCase()
        controlCenterMutedApps = (controlCenterMutedApps || []).filter(a => a !== key)
        scheduleSave()
    }

    function setBatteryLowThreshold(value: int): void {
        const parsed = Number(value)
        if (!isFinite(parsed))
            return
        batteryLowThreshold = Math.max(2, Math.min(100, Math.round(parsed)))
        if (batteryCriticalThreshold >= batteryLowThreshold)
            batteryCriticalThreshold = Math.max(1, batteryLowThreshold - 1)
        scheduleSave()
    }

    function setBatteryCriticalThreshold(value: int): void {
        const parsed = Number(value)
        if (!isFinite(parsed))
            return
        batteryCriticalThreshold = Math.max(1, Math.min(batteryLowThreshold - 1, Math.round(parsed)))
        scheduleSave()
    }

    function addClockTimeZone(zone: string, label: string): void {
        const value = String(zone || "").trim()
        if (!value || clockTimeZones.length >= 8)
            return
        for (let i = 0; i < clockTimeZones.length; i++) {
            const entry = clockTimeZones[i]
            const existing = typeof entry === "string" ? entry : entry.zone
            if (existing === value)
                return
        }
        const cleanLabel = String(label || "").trim()
        const next = clockTimeZones.slice()
        next.push({ zone: value, label: cleanLabel || value.split("/").pop().replace(/_/g, " ") })
        clockTimeZones = next
        scheduleSave()
    }

    function removeClockTimeZone(index: int): void {
        if (index < 0 || index >= clockTimeZones.length)
            return
        const next = clockTimeZones.slice()
        next.splice(index, 1)
        clockTimeZones = next
        scheduleSave()
    }

    function addCalendarEvent(dateKey: string, title: string, description: string, category: string): void {
        const eventTitle = String(title || "").trim()
        if (!/^\d{4}-\d{2}-\d{2}$/.test(dateKey) || !eventTitle)
            return
        const next = calendarEvents.slice()
        next.push({
            id: String(Date.now()) + "-" + String(next.length),
            date: dateKey,
            title: eventTitle.slice(0, 120),
            description: String(description || "").trim().slice(0, 1000),
            category: String(category || "event").slice(0, 24)
        })
        calendarEvents = next.slice(-500)
        scheduleSave()
    }

    function removeCalendarEvent(eventId: string): void {
        const next = calendarEvents.filter(item => String(item.id) !== String(eventId))
        if (next.length !== calendarEvents.length) {
            calendarEvents = next
            scheduleSave()
        }
    }

    function setWeatherLocation(city: string, lat: real, lon: real): void {
        // Clear the old city's snapshot and update coordinates before changing
        // the label; Weather handles the location signal and one refresh request.
        weatherCacheKey = ""
        weatherCacheData = ({})
        weatherLat = lat
        weatherLon = lon
        weatherCity = String(city || "").trim()
        saveSettingsNow()
        weatherLocationChanged()
        // Also handles selecting the same city with updated coordinates.
        weatherRefreshRequested()
    }

    // Appearance & Matugen Theme Engine
    function pickMatugenTone(palette: var, token: string, isDark: bool): string {
        const entry = palette ? palette[token] : null
        if (!entry) return ""
        const modeObj = isDark ? entry.dark : entry.light
        return (modeObj && modeObj.color) ? String(modeObj.color) : ""
    }

    function applyAppearanceToTheme(targetTheme: var): void {
        if (!targetTheme || !targetTheme.colors)
            return
        const isDark = themeMode === "dark" ? true
            : themeMode === "light" ? false
            : !!targetTheme.dark
        const hasValidCustomAccent = /^#[0-9A-Fa-f]{6}$/.test(customAccent)

        if (themeMode === "wallpaper" && matugenPalette) {
            applyMatugenToTheme(targetTheme, matugenPalette, isDark)
            if (hasValidCustomAccent) {
                targetTheme.colors.accent = customAccent
                targetTheme.colors.selected = Qt.alpha(customAccent, isDark ? 0.22 : 0.16)
            }
            if (targetTheme.bar) {
                targetTheme.bar.font.pixelSize = barFontSize
                targetTheme.bar.iconFont.pixelSize = barIconSize
            }
            if (targetTheme.popup) {
                targetTheme.popup.background = Qt.alpha(targetTheme.colors.background, surfaceOpacity)
                targetTheme.popup.radius = popupRadius
                targetTheme.popup.font.pixelSize = popupFontSize
            }
            if (targetTheme.menu) {
                targetTheme.menu.background = targetTheme.popup.background
                targetTheme.menu.font.pixelSize = popupFontSize
            }
            return
        }

        // Standard Dark or Light theme (or Wallpaper mode before Matugen finishes)
        const c = targetTheme.colors
        const accentHex = hasValidCustomAccent ? customAccent : targetTheme.system.accent
        c.accent = accentHex
        c.success = isDark ? "#4ADE80" : "#16A34A"
        c.warning = isDark ? "#FBBF24" : "#D97706"
        c.critical = isDark ? "#FB7185" : "#E11D48"

        c.text = isDark ? "#F8FAFC" : Qt.alpha("#0F172A", 0.95)
        c.textSecondary = isDark ? Qt.alpha("#F8FAFC", 0.72) : Qt.alpha("#0F172A", 0.62)
        c.textTertiary = isDark ? Qt.alpha("#F8FAFC", 0.48) : Qt.alpha("#0F172A", 0.42)
        c.textDisabled = isDark ? Qt.alpha("#F8FAFC", 0.32) : Qt.alpha("#0F172A", 0.28)
        c.textOnAccent = isDark ? "#0F172A" : "#FFFFFF"

        c.background = isDark ? "#11151D" : "#F2F4F7"
        c.backgroundSecondary = isDark ? Qt.alpha("#FFFFFF", 0.055) : Qt.alpha("#000000", 0.045)
        c.card = isDark ? Qt.alpha("#FFFFFF", 0.065) : Qt.alpha("#FFFFFF", 0.72)
        c.cardBorder = isDark ? Qt.alpha("#FFFFFF", 0.10) : Qt.alpha("#000000", 0.075)
        c.border = isDark ? Qt.alpha("#FFFFFF", 0.16) : Qt.alpha("#000000", 0.11)
        c.divider = isDark ? Qt.alpha("#FFFFFF", 0.085) : Qt.alpha("#000000", 0.07)

        c.hover = isDark ? Qt.alpha("#FFFFFF", 0.09) : Qt.alpha("#000000", 0.05)
        c.pressed = isDark ? Qt.alpha("#FFFFFF", 0.055) : Qt.alpha("#000000", 0.035)
        c.selected = Qt.alpha(c.accent, isDark ? 0.22 : 0.16)

        c.control = isDark ? Qt.alpha("#FFFFFF", 0.075) : Qt.alpha("#FFFFFF", 0.82)
        c.controlHover = isDark ? Qt.alpha("#FFFFFF", 0.12) : Qt.alpha("#F8FAFC", 0.94)
        c.controlPressed = isDark ? Qt.alpha("#FFFFFF", 0.055) : Qt.alpha("#F1F5F9", 0.78)
        c.controlBorder = isDark ? Qt.alpha("#FFFFFF", 0.11) : Qt.alpha("#000000", 0.09)

        if (targetTheme.bar) {
            targetTheme.bar.font.pixelSize = barFontSize
            targetTheme.bar.iconFont.pixelSize = barIconSize
        }
        if (targetTheme.popup) {
            targetTheme.popup.background = Qt.alpha(c.background, surfaceOpacity)
            targetTheme.popup.radius = popupRadius
            targetTheme.popup.font.pixelSize = popupFontSize
        }
        if (targetTheme.menu) {
            targetTheme.menu.background = targetTheme.popup.background
            targetTheme.menu.font.pixelSize = popupFontSize
        }
    }

    function applyMatugenToTheme(targetTheme: var, palette: var, forceDark: var): void {
        if (!targetTheme || !targetTheme.colors || !palette)
            return
        if (themeMode !== "wallpaper")
            return
        const isDark = (typeof forceDark === "boolean") ? forceDark : !!targetTheme.dark
        const c = targetTheme.colors
        const primary = pickMatugenTone(palette, "primary", isDark)
        const onPrimary = pickMatugenTone(palette, "on_primary", isDark)
        const surface = pickMatugenTone(palette, "surface", isDark)
        const onSurface = pickMatugenTone(palette, "on_surface", isDark)
        const onSurfaceVar = pickMatugenTone(palette, "on_surface_variant", isDark)
        const surfHigh = pickMatugenTone(palette, "surface_container_high", isDark)
        const surfHighest = pickMatugenTone(palette, "surface_container_highest", isDark)
        const surfLow = pickMatugenTone(palette, "surface_container_low", isDark)
        const surfLowest = pickMatugenTone(palette, "surface_container_lowest", isDark)
        const surfContainer = pickMatugenTone(palette, "surface_container", isDark)
        const outline = pickMatugenTone(palette, "outline", isDark)
        const outlineVar = pickMatugenTone(palette, "outline_variant", isDark)
        const errorColor = pickMatugenTone(palette, "error", isDark)

        if (!/^#[0-9A-Fa-f]{6}$/.test(primary) || !/^#[0-9A-Fa-f]{6}$/.test(surface))
            return

        c.accent = /^#[0-9A-Fa-f]{6}$/.test(customAccent) ? customAccent : primary
        if (onPrimary) c.textOnAccent = onPrimary
        c.background = surface

        if (onSurface) {
            c.text = onSurface
            c.textDisabled = Qt.alpha(onSurface, isDark ? 0.36 : 0.30)
            c.hover = Qt.alpha(onSurface, isDark ? 0.09 : 0.06)
            c.pressed = Qt.alpha(onSurface, isDark ? 0.055 : 0.04)
        }
        if (onSurfaceVar) {
            c.textSecondary = Qt.alpha(onSurfaceVar, isDark ? 0.88 : 0.80)
            c.textTertiary = Qt.alpha(onSurfaceVar, isDark ? 0.64 : 0.56)
        }
        if (surfHigh) {
            c.backgroundSecondary = Qt.alpha(surfHigh, isDark ? 0.48 : 0.55)
            if (isDark) c.card = Qt.alpha(surfHigh, 0.52)
        }
        if (!isDark && surfLowest) {
            c.card = Qt.alpha(surfLowest, 0.72)
        }
        if (outlineVar) {
            c.cardBorder = Qt.alpha(outlineVar, isDark ? 0.38 : 0.30)
            c.divider = Qt.alpha(outlineVar, isDark ? 0.28 : 0.22)
        }
        if (outline) {
            c.border = Qt.alpha(outline, isDark ? 0.28 : 0.22)
            c.controlBorder = Qt.alpha(outline, isDark ? 0.24 : 0.18)
        }
        c.selected = Qt.alpha(c.accent, isDark ? 0.22 : 0.16)

        if (isDark && surfHighest) {
            c.control = Qt.alpha(surfHighest, 0.55)
            c.controlHover = Qt.alpha(surfHighest, 0.78)
        } else if (!isDark) {
            if (surfLowest) c.control = Qt.alpha(surfLowest, 0.82)
            if (surfLow) c.controlHover = Qt.alpha(surfLow, 0.94)
        }
        if (surfContainer) {
            c.controlPressed = Qt.alpha(surfContainer, isDark ? 0.65 : 0.78)
        }
        if (errorColor) {
            c.critical = errorColor
        }
        if (targetTheme.bar) {
            targetTheme.bar.font.pixelSize = barFontSize
            targetTheme.bar.iconFont.pixelSize = barIconSize
        }
        if (targetTheme.popup) {
            targetTheme.popup.background = Qt.alpha(c.background, surfaceOpacity)
            targetTheme.popup.radius = popupRadius
            targetTheme.popup.font.pixelSize = popupFontSize
        }
        if (targetTheme.menu) {
            targetTheme.menu.background = targetTheme.popup.background
            targetTheme.menu.font.pixelSize = popupFontSize
        }
    }

    // Centralized hardware monitor references (owned by ControlCenter Item)
    property var sharedNetwork: null
    property var sharedWifi: null
    property var sharedBluetooth: null
    property var sharedSpeakers: null

    function registerMonitors(net: var, w: var, bt: var, spk: var): void {
        if (sharedNetwork === null && net) sharedNetwork = net
        if (sharedWifi === null && w) sharedWifi = w
        if (sharedBluetooth === null && bt) sharedBluetooth = bt
        if (sharedSpeakers === null && spk) sharedSpeakers = spk
    }

    function unregisterMonitors(net: var, w: var, bt: var, spk: var): void {
        if (sharedNetwork === net) sharedNetwork = null
        if (sharedWifi === w) sharedWifi = null
        if (sharedBluetooth === bt) sharedBluetooth = null
        if (sharedSpeakers === spk) sharedSpeakers = null
    }

    property Timer wifiBurstTimer: Timer {
        property int remaining: 0
        interval: 350
        repeat: true
        onTriggered: {
            if (bus.sharedWifi)
                bus.sharedWifi.scan()
            remaining--
            if (remaining <= 0 || (bus.sharedNetwork?.primary?.kind === "wifi"))
                stop()
        }
        function startBurst(): void {
            remaining = 6
            if (bus.sharedWifi)
                bus.sharedWifi.scan()
            restart()
        }
    }

    property Timer btBurstTimer: Timer {
        property int remaining: 0
        interval: 350
        repeat: true
        onTriggered: {
            if (bus.sharedBluetooth)
                bus.sharedBluetooth.scan()
            remaining--
            if (remaining <= 0 || ((bus.sharedBluetooth?.connected?.length ?? 0) > 0))
                stop()
        }
        function startBurst(): void {
            remaining = 8
            if (bus.sharedBluetooth)
                bus.sharedBluetooth.scan()
            restart()
        }
    }

    // Optimistic radio states (-1 = idle, 0 = off, 1 = on)
    property int wifiPendingState: -1
    property int btPendingState: -1

    property Timer wifiPendingTimer: Timer {
        interval: 2500
        onTriggered: bus.wifiPendingState = -1
    }

    property Timer btPendingTimer: Timer {
        interval: 2500
        onTriggered: bus.btPendingState = -1
    }

    function setWifiPending(targetOn: bool): void {
        wifiPendingState = targetOn ? 1 : 0
        wifiPendingTimer.restart()
    }

    function clearWifiPendingIfMatched(actualOn: bool): void {
        if (wifiPendingState !== -1 && (wifiPendingState === 1) === actualOn) {
            wifiPendingState = -1
            wifiPendingTimer.stop()
        }
    }

    function setBtPending(targetOn: bool): void {
        btPendingState = targetOn ? 1 : 0
        btPendingTimer.restart()
    }

    function clearBtPendingIfMatched(actualOn: bool): void {
        if (btPendingState !== -1 && (btPendingState === 1) === actualOn) {
            btPendingState = -1
            btPendingTimer.stop()
        }
    }

    // Cross-component signals
    signal toggleRequested(string screen)
    signal openRequested(string screen)
    signal releaseRequested(string screen)
    signal timerToggleRequested()
    signal openOnboardingRequested()
    signal openSettingsRequested(string page)
    signal weatherRefreshRequested()
    signal weatherLocationChanged()
    signal wifiRefreshRequested()
    signal btRefreshRequested()
    signal toggleNotesTodoRequested(string screen)
    signal openNotesTodoRequested(string screen)

    function toggleActiveTimer(): void { timerToggleRequested() }
    function toggle(screen: string): void { toggleRequested(screen) }
    function open(screen: string): void { openRequested(screen) }
    function release(screen: string): void { releaseRequested(screen) }
    property var targetScreenRect: null

    function setTargetScreen(scr: var): void {
        if (!scr)
            return
        if (scr.width > 0 && scr.height > 0) {
            targetScreenRect = {
                virtualX: scr.virtualX || 0,
                virtualY: scr.virtualY || 0,
                width: scr.width,
                height: scr.height
            }
        }
    }

    function resolveScreenRect(fallbackScreen: var): var {
        if (targetScreenRect && targetScreenRect.width > 0 && targetScreenRect.height > 0)
            return targetScreenRect
        if (fallbackScreen && fallbackScreen.width > 0 && fallbackScreen.height > 0) {
            return {
                virtualX: fallbackScreen.virtualX || 0,
                virtualY: fallbackScreen.virtualY || 0,
                width: fallbackScreen.width,
                height: fallbackScreen.height
            }
        }
        return { virtualX: 0, virtualY: 0, width: 1920, height: 1080 }
    }

    function edgeTriggerActive(mode: string, scr: var): bool {
        if (mode === "none")
            return false
        if (mode === "primary") {
            const screens = Qt.application.screens
            const primary = (screens && screens.length > 0) ? screens[0] : null
            if (!primary || !scr)
                return true
            return scr.name === primary.name
        }
        return true
    }

    function openOnboardingOn(scr: var): void { setTargetScreen(scr); openOnboardingRequested() }
    function openSettings(page: string): void { openSettingsRequested(page || "general") }
    function openSettingsOn(page: string, scr: var): void { setTargetScreen(scr); openSettingsRequested(page || "general") }
    function requestWifiRefresh(): void { wifiBurstTimer.startBurst(); wifiRefreshRequested() }
    function requestBtRefresh(): void { btBurstTimer.startBurst(); btRefreshRequested() }
    function toggleNotesTodo(screen: string): void { toggleNotesTodoRequested(screen || "") }

    // Single-instance window host election across multi-monitor bars
    property var _windowHosts: []
    property var primaryWindowHost: null

    function registerWindowHost(host: var): void {
        if (!host)
            return
        const next = []
        for (let i = 0; i < _windowHosts.length; i++) {
            if (_windowHosts[i])
                next.push(_windowHosts[i])
        }
        if (next.indexOf(host) === -1)
            next.push(host)
        _windowHosts = next
        primaryWindowHost = next.length > 0 ? next[0] : null
    }

    function unregisterWindowHost(host: var): void {
        const next = []
        for (let i = 0; i < _windowHosts.length; i++) {
            if (_windowHosts[i] && _windowHosts[i] !== host)
                next.push(_windowHosts[i])
        }
        _windowHosts = next
        primaryWindowHost = next.length > 0 ? next[0] : null
    }
}
