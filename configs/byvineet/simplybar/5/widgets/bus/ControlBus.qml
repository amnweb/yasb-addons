pragma Singleton

import QtQuick
import Yasb
import Yasb.Common

// ControlBus — shared state, cross-bar signaling, and user-settings persistence (DataFolder).
QtObject {
    id: bus

    readonly property DataFolder dataFolder: DataFolder {}

    readonly property string projectName: "SimplyBar"
    readonly property string projectVersion: "5.0.0"
    readonly property int currentConfigVersion: 12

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
    // Set when an unreadable file could not be backed up, so it is never overwritten
    property bool saveBlocked: false
    // Shared by every bar, so each battery alert is sent once
    property int lastLowBatteryAlert: 0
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
    property int settingsWidth: 0
    property int settingsHeight: 0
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
    property string mediaHotkey: ""
    property string workspacesHotkey: ""
    property string systrayHotkey: ""
    property string statusPillHotkey: ""
    property string activeWindowHotkey: ""
    property string performanceHotkey: ""
    property string hotCornersHotkey: ""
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
    readonly property var quickTileIds: ["nightLight", "theme", "microphone", "dnd", "snip", "mute", "keepAwake", "lock",
        "taskManager", "record", "cast", "airplane", "hotspot", "batterySaver"]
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
    property int performanceWidth: 350
    property int performanceHeight: 0      // 0 = fit the content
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
    function detectSystemCountryCode(): string {
        const name = String(Qt.locale().name || "")
        const match = name.match(/[_-]([A-Za-z]{2})(?:$|[^A-Za-z])/)
        return match ? match[1].toUpperCase() : "IN"
    }

    property string calendarCountryCode: detectSystemCountryCode()
    property var calendarEvents: []
    // Cached public-holiday entries for offline viewing.
    property var calendarHolidayCache: []
    property string calendarHolidayCacheCountry: detectSystemCountryCode()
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
    property string hotCornersLeftShiftAction: "media"
    property string hotCornersRightShiftAction: "device"
    property bool hotCornersPauseFullscreen: true
    // Session only: the Keep awake quick tile
    property bool keepAwake: false
    property int hotCornersVolumeStep: 2
    property int hotCornersBrightnessStep: 5
    property string hotCornersLeftAction: "brightness"  // brightness | volume | off
    property string hotCornersRightAction: "volume"     // brightness | volume | off
    property int hotCornersWidth: 10
    property int hotCornersHeight: 12

    property var barWidgetPositions: ({})
    property var barWidgetOrder: []
    property var barWidgetGroups: []    // lists of widget ids drawn as one pill
    property var ccHeaderButtons: ["arrange", "settings", "power"]

    // Side by side, the sliders' position places both sections, so keep the pair adjacent
    function keepPairTogether(sections: var): var {
        if (prefs.ccSliderStyle !== "vertical" || !prefs.ccSideBySide)
            return Array.from(sections)
        const list = Array.from(sections).filter(id => id !== "connectivity")
        list.splice(list.indexOf("sliders"), 0, "connectivity")
        return list
    }

    function setSections(order: var, hidden: var): void {
        setPref("ccShowMedia", !hidden.includes("media"))
        setSetting("controlCenterOrder", Object.assign({}, controlCenterOrder, { sections: keepPairTogether(order) }))
        setSetting("controlCenterHiddenSections", Array.from(hidden))
    }

    // Look and widget-part preferences. A saved value is used only if its type matches.
    readonly property var prefDefaults: ({
        edgeHandles: true, motionScale: 1.0, reduceMotion: false, fontFamily: "Google Sans",
        weatherIcon: true, weatherTemp: true,
        clockSeparator: true, clockDisplay: "both", clockDateStyle: "ddd, d MMM", clockSeconds: false, clockShowTimer: true,
        weatherUnitLetter: false, mediaHidePaused: false, batteryHideFull: false, pillVolumeText: false, activeWindowAppName: false, activeWindowPreview: true,
        clockAccentTime: false, weatherAccentIcon: false, batteryAccentIcon: false, mediaRing: true, pillSpacing: 0,
        trayIconSize: 0, trayPerRow: 5,
        perfShowCpu: true, perfShowGpu: true, perfShowRam: true, perfShowNet: true, perfShowSession: true,
        perfGraphs: true, perfGraphStyle: "area", perfGraphHeight: 92, perfSamples: 32, perfPercent: true,
        perfSubtext: true, perfLoadColors: true, perfCores: true, perfDefaultTab: "last",
        batteryIcon: true, batteryPercent: true,
        pillNetwork: true, pillBluetooth: true, pillVolume: true,
        mediaArtwork: true, mediaTitle: true, mediaArtist: true, mediaTitleWidth: 150,
        wmBackend: "auto",
        ccSliderStyle: "vertical", ccSideBySide: true, ccDensity: "comfortable", pillOrder: ["network", "bluetooth", "volume"], ccTileSize: "medium", ccHeaderText: "date", ccHeaderCustom: "",
        ccShowMedia: true, ccMediaStyle: "compact", ccMediaProgress: true, ccMediaTimes: true, ccMediaAccent: true, ccMediaArtwork: true, ccMediaArtist: true, ccMediaControls: true, ccMediaHideEmpty: true,
        ksEnabled: true, ksLabel: "number", ksIcons: true, ksIconSize: 14, ksMaxIcons: 4,
        ksHideEmpty: false, ksHideOffline: true, ksScroll: true, ksReverse: false, ksLayoutButton: true
    })
    property var prefs: prefDefaults

    // Popup and drawer text sizes are written for 13 px and follow the "Popup text size" setting
    function fs(base: int): int {
        return Math.round(base * popupFontSize / 13)
    }

    // Every animation length goes through this
    function ms(base: int): int {
        return prefs.reduceMotion ? 0 : Math.round(base * prefs.motionScale)
    }

    // Settings as they were before the saved file was read, for per-card reset
    property var factory: ({})

    function resetKeys(keys: var): void {
        const nextPrefs = Object.assign({}, prefs)
        for (const key of keys) {
            if (key in prefDefaults)
                nextPrefs[key] = prefDefaults[key]
            else if (key in factory)
                bus[key] = factory[key]
        }
        prefs = nextPrefs
        scheduleSave()
        applyAppearanceAll()
    }

    function mergedPrefs(saved: var): var {
        const result = Object.assign({}, prefDefaults)
        for (const key in prefDefaults)
            if (typeof saved?.[key] === typeof prefDefaults[key])
                result[key] = saved[key]
        return result
    }

    function setPref(key: string, value: var): void {
        const next = Object.assign({}, prefs)
        next[key] = value
        prefs = next
        scheduleSave()
        if (key === "fontFamily")
            applyAppearanceAll()
    }

    // Arrange mode: drag widgets on the bar and items in the Control Center
    property bool arrangeMode: false
    // Set while a dragged section hovers where it would join its neighbour
    property bool arrangeJoinHover: false

    // Puts the sliders beside Wi-Fi and Bluetooth
    // The block lands where the section it was dropped on is
    function arrangeJoin(dragged: string): void {
        const other = dragged === "sliders" ? "connectivity" : "sliders"
        const list = controlCenterOrder.sections.filter(id => id !== dragged)
        list.splice(list.indexOf(other) + (dragged === "sliders" ? 1 : 0), 0, dragged)
        controlCenterOrder = Object.assign({}, controlCenterOrder, { sections: list })
        setPref("ccSliderStyle", "vertical")
        setPref("ccSideBySide", true)
    }
    readonly property var controlCenterOrderDefaults: ({
        sections: ["connectivity", "sliders", "toggles", "media", "utilities", "notifications"],
        connectivity: ["wifi", "bluetooth"],
        sliders: ["brightness", "volume", "mixer"],
        utilities: ["pomodoro", "timer", "stopwatch"],
        header: ["settings", "power"]
    })
    property var controlCenterOrder: controlCenterOrderDefaults
    property var controlCenterHiddenSections: []

    // Saved ids first, then any the save doesn't know yet
    function normalizedOrder(saved: var): var {
        const result = {}
        for (const group in controlCenterOrderDefaults) {
            const valid = controlCenterOrderDefaults[group]
            const kept = Array.isArray(saved?.[group]) ? saved[group].filter((id, i, all) => valid.includes(id) && all.indexOf(id) === i) : []
            result[group] = kept.concat(valid.filter(id => !kept.includes(id)))
        }
        return result
    }

    function arrangeMove(group: string, id: string, before: string): void {
        const list = Array.from((group === "tiles" ? controlCenterQuickTiles : controlCenterOrder[group]) ?? [])
        const from = list.indexOf(id)
        if (from < 0 || id === before)
            return
        list.splice(from, 1)
        const to = list.indexOf(before)
        list.splice(to < 0 ? list.length : to, 0, id)
        if (group === "tiles") {
            controlCenterQuickTiles = list
        } else {
            const next = Object.assign({}, controlCenterOrder)
            next[group] = group === "sections" ? keepPairTogether(list) : list
            controlCenterOrder = next
        }
        scheduleSave()
    }

    function toggleSection(id: string): void {
        const list = Array.from(controlCenterHiddenSections)
        const at = list.indexOf(id)
        if (at < 0)
            list.push(id)
        else
            list.splice(at, 1)
        controlCenterHiddenSections = list
        scheduleSave()
    }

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
    readonly property int motionSpatialDuration: ms(320)
    readonly property list<real> motionSpatialCurve: [0.22, 1.08, 0.36, 1, 1, 1]
    readonly property int motionFadeDuration: ms(180)
    readonly property list<real> motionFadeInCurve: [0.2, 0, 0, 1, 1, 1]
    readonly property list<real> motionFadeOutCurve: [0.3, 0, 0.8, 0.15, 1, 1]
    readonly property real motionExitScale: 0.68
    // Feedback tempo shared across the bar: hover fades and press scales.
    readonly property int motionHoverDuration: ms(150)
    readonly property int motionPressDuration: ms(110)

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

    readonly property var hotkeyLabels: ({
        controlCenterHotkey: qsTr("Control Center"), clockHotkey: qsTr("Clock"), weatherHotkey: qsTr("Weather"),
        batteryHotkey: qsTr("Battery"), wallpapersHotkey: qsTr("Wallpapers"), notesTodoHotkey: qsTr("Notes & Todo"),
        mediaHotkey: qsTr("Media"), workspacesHotkey: qsTr("Workspaces"), systrayHotkey: qsTr("System Tray"),
        statusPillHotkey: qsTr("Connectivity"), activeWindowHotkey: qsTr("Active Window"),
        performanceHotkey: qsTr("Performance"), hotCornersHotkey: qsTr("Hot Corners")
    })

    // Name of the other action using this combination, or ""
    function hotkeyOwner(action: string, keys: string): string {
        const aliases = { control: "ctrl", windows: "win", super: "win", meta: "win" }
        const canonical = text => String(text || "").toLowerCase().split("+")
            .map(p => p.trim()).map(p => aliases[p] ?? p).sort().join("+")
        const wanted = canonical(keys)
        if (wanted === "")
            return ""
        const other = Object.keys(hotkeyLabels).find(k => k !== action && canonical(bus[k]) === wanted)
        return other ? hotkeyLabels[other] : ""
    }

    function scheduleSave(): void {
        if (settingsLoaded)
            saveTimer.restart()
    }

    // Every saved setting and how a stored value is checked. The default is the
    // property's own declaration; "same" only requires the same type.
    readonly property var schema: ({
        onboardingCompleted: ["same"],
        themeMode: ["enum", ["wallpaper", "dark", "light"]],
        customAccent: ["same"],
        surfaceOpacity: ["num", 0.45, 0.95],
        barRadius: ["int", 8, 24],
        barPadding: ["int", 4, 24],
        barSpacing: ["int", 2, 16],
        barRailHeight: ["int", 0, 8],
        barShowBorder: ["same"],
        popupRadius: ["int", 10, 24],
        barFontSize: ["int", 11, 16],
        popupFontSize: ["int", 11, 16],
        barIconSize: ["int", 13, 20],
        mediaEnabled: ["same"],
        mediaDynamicAccent: ["same"],
        mediaShowDepthColor: ["same"],
        mediaShowVisualizer: ["same"],
        mediaVisualizerPreset: ["enum", ["bars", "mirror", "waves", "dots", "none"]],
        mediaVisualizerSensitivity: ["int", 20, 150],
        mediaShowLyrics: ["same"],
        mediaLyricsClientId: ["same"],
        mediaLyricsOffsetMs: ["int", -1000, 1000],
        mediaLyricsLayout: ["enum", ["horizontal", "vertical"]],
        weatherEnabled: ["same"],
        weatherCity: ["same"],
        weatherLat: ["same"],
        weatherLon: ["same"],
        weatherUnits: ["enum", ["metric", "imperial"]],
        weatherShowLocation: ["same"],
        clockEnabled: ["same"],
        settingsWidth: ["same"],
        settingsHeight: ["same"],
        clockShowIcon: ["same"],
        clock24Hour: ["same"],
        batteryEnabled: ["same"],
        batteryAlertsEnabled: ["same"],
        batteryLowThreshold: ["int", 5, 60],
        batteryCriticalThreshold: ["int", 1, 40],
        batteryLowAlertTitle: ["text", 120],
        batteryLowAlertMessage: ["text", 240],
        batteryCriticalAlertTitle: ["text", 120],
        batteryCriticalAlertMessage: ["text", 240],
        systrayEnabled: ["same"],
        clockTimeZones: ["list", 8],
        calendarShowWeekNumbers: ["same"],
        calendarFirstDayOfWeek: ["int", -1, 1],
        calendarShowPublicHolidays: ["same"],
        calendarShowUpcomingEvents: ["same"],
        calendarCountryCode: ["country"],
        calendarEvents: ["list", 500],
        controlCenterPillEnabled: ["same"],
        controlCenterEnabled: ["same"],
        controlCenterHotkey: ["hotkey"],
        clockHotkey: ["hotkey"],
        weatherHotkey: ["hotkey"],
        batteryHotkey: ["hotkey"],
        wallpapersHotkey: ["hotkey"],
        mediaHotkey: ["hotkey"],
        workspacesHotkey: ["hotkey"],
        systrayHotkey: ["hotkey"],
        statusPillHotkey: ["hotkey"],
        activeWindowHotkey: ["hotkey"],
        performanceHotkey: ["hotkey"],
        hotCornersHotkey: ["hotkey"],
        controlCenterOpenOnHover: ["same"],
        controlCenterEdgeScreen: ["enum", ["all", "primary", "none"]],
        controlCenterSourceSelector: ["same"],
        controlCenterDndMode: ["enum", ["priority", "alarms"]],
        controlCenterStayOpen: ["same"],
        controlCenterWidth: ["int", 320, 440],
        controlCenterHeight: ["auto", 360, 1080],
        controlCenterShowUserCard: ["same"],
        controlCenterShowUserAvatar: ["same"],
        controlCenterShowUserName: ["same"],
        controlCenterQuickTiles: ["tiles"],
        controlCenterMutedApps: ["apps"],
        controlCenterMaxNotifs: ["auto", 5, 50],
        notesTodoEnabled: ["same"],
        notesTodoHotkey: ["hotkey"],
        notesTodoOpenOnHover: ["same"],
        notesTodoEdgeScreen: ["enum", ["all", "primary", "none"]],
        activeWindowEnabled: ["same"],
        activeWindowShowIcon: ["same"],
        activeWindowMaxWidth: ["int", 120, 340],
        performanceEnabled: ["same"],
        performanceEdgeScreen: ["enum", ["all", "primary", "none"]],
        performanceIntervalMs: ["int", 1000, 4000],
        performanceWidth: ["int", 320, 440],
        performanceHeight: ["auto", 360, 1080],
        notesTodoSyncCalendar: ["same"],
        notesTodoDefaultTab: ["enum", ["remember", "notes", "todo"]],
        notesTodoWidth: ["int", 320, 440],
        notesTodoHeight: ["auto", 360, 1080],
        wallpapersEnabled: ["same"],
        wallpapersShowInBar: ["same"],
        wallpaperFolder: ["same"],
        wallpaperTransition: ["enum", ["random", "circle", "circle_top", "diamond", "split", "sweep", "zoom", "hyperspeed", "drops", "dive", "transform"]],
        wallpaperTransitionDuration: ["int", 200, 2000],
        hotCornersEnabled: ["same"],
        hotCornersShowOsd: ["same"],
        hotCornersInvertWheel: ["same"],
        hotCornersVolumeStep: ["num", 1, 15],
        hotCornersBrightnessStep: ["num", 1, 20],
        hotCornersLeftAction: ["enum", ["brightness", "volume", "media", "device", "workspace", "off"]],
        hotCornersLeftShiftAction: ["enum", ["brightness", "volume", "media", "device", "workspace", "off"]],
        hotCornersRightShiftAction: ["enum", ["brightness", "volume", "media", "device", "workspace", "off"]],
        hotCornersPauseFullscreen: ["same"],
        hotCornersRightAction: ["enum", ["brightness", "volume", "media", "device", "workspace", "off"]],
        hotCornersWidth: ["int", 8, 32],
        hotCornersHeight: ["int", 8, 32],
        barWidgetPositions: ["positions"],
        barWidgetOrder: ["order"],
        barWidgetGroups: ["groups"],
        ccHeaderButtons: ["order"],
        prefs: ["prefs"],
        controlCenterOrder: ["sections"],
        controlCenterHiddenSections: ["hidden"]
    })
    // "Restore default settings" leaves these alone: they are the user's own content
    readonly property var keptOnReset: ["weatherCity", "weatherLat", "weatherLon", "clockTimeZones", "calendarEvents",
        "controlCenterMutedApps", "wallpaperFolder", "mediaLyricsClientId", "onboardingCompleted"]

    // Returns the value to use for a stored one, or undefined to keep the current one
    function checked(key: string, value: var): var {
        const [type, a, b] = schema[key]
        const number = typeof value === "number" && isFinite(value)
        const list = Array.isArray(value)
        const object = value !== null && typeof value === "object"
        switch (type) {
        case "same": return typeof value === typeof bus[key] ? value : undefined
        case "int": return number ? Math.max(a, Math.min(b, Math.round(value))) : undefined
        case "num": return number ? Math.max(a, Math.min(b, value)) : undefined
        case "auto": return !number ? undefined : value <= 0 ? 0 : Math.max(a, Math.min(b, Math.round(value)))
        case "enum": return a.includes(value) ? value : undefined
        case "text": return typeof value === "string" ? value.slice(0, a) : undefined
        case "hotkey": return typeof value === "string" ? value.trim().toLowerCase().slice(0, 40) : undefined
        case "country": return typeof value === "string" ? value.toUpperCase().slice(0, 2) : undefined
        case "list": return list ? value.slice(0, a) : undefined
        case "order": return list ? value.map(String).slice(0, 100) : undefined
        case "tiles": return list ? value.map(String).filter((id, i, all) => quickTileIds.includes(id) && all.indexOf(id) === i) : undefined
        case "groups": return list ? value.filter(g => Array.isArray(g)).map(g => g.map(String)).filter(g => g.length > 1) : undefined
        case "apps": return list ? value.map(v => String(v || "").trim().toLowerCase()).filter(v => v !== "").slice(0, 100) : undefined
        case "positions": {
            if (!object)
                return undefined
            const positions = {}
            for (const widget in value)
                if (["left", "center", "right"].includes(value[widget]))
                    positions[widget] = value[widget]
            return positions
        }
        case "prefs": return mergedPrefs(value)
        case "sections": return normalizedOrder(value)
        case "hidden": return list ? value.filter(id => controlCenterOrderDefaults.sections.includes(id)) : undefined
        }
        return undefined
    }

    function serializeSettings(): string {
        const data = { configVersion: currentConfigVersion }
        for (const key in schema)
            data[key] = bus[key]
        return JSON.stringify(data, null, 2)
    }

    // Downloaded data lives apart from the settings, still inside the DataFolder
    readonly property string cacheFilePath: {
        try {
            return dataFolder.file("cache.json")
        } catch (e) {
            return ""
        }
    }
    property string writtenCache: ""

    function saveCacheNow(): void {
        if (cacheFilePath === "")
            return
        const text = JSON.stringify({
            weatherCacheKey: weatherCacheKey,
            weatherCacheData: weatherCacheData,
            calendarHolidayCache: calendarHolidayCache.slice(0, 1000),
            calendarHolidayCacheCountry: calendarHolidayCacheCountry,
            calendarHolidayCacheUpdatedMs: calendarHolidayCacheUpdatedMs
        })
        if (text === writtenCache)
            return
        try {
            FileStore.write(cacheFilePath, text)
            writtenCache = text
        } catch (e) {
            console.warn("ControlBus: failed to save cache.json:", e)
        }
    }

    // The saved cache, or null when there is none or it can't be read
    function readCache(): var {
        if (cacheFilePath === "")
            return null
        try {
            const raw = String(FileStore.read(cacheFilePath) || "").trim()
            const data = raw === "" ? null : JSON.parse(raw)
            return data && typeof data === "object" ? data : null
        } catch (e) {
            console.warn("ControlBus: ignoring unreadable cache.json:", e)
            return null
        }
    }

    function saveSettingsNow(): void {
        saveCacheNow()
        if (settingsFilePath === "" || saveBlocked)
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
        // v11 gives the Performance Monitor its own size; it used to follow the Notes width.
        if (ver < 11) {
            data.configVersion = 11
            if (typeof data.notesTodoWidth === "number")
                data.performanceWidth = Math.min(400, data.notesTodoWidth)
        }
        // v12 moves downloaded weather and holidays to cache.json.
        if (ver < 12)
            data.configVersion = 12
        return data
    }

    function applyCache(data: var): void {
        if (typeof data.weatherCacheKey === "string") weatherCacheKey = data.weatherCacheKey
        if (data.weatherCacheData && typeof data.weatherCacheData === "object") weatherCacheData = data.weatherCacheData
        const savedHolidayCache = Array.isArray(data.calendarHolidayCache)
            ? data.calendarHolidayCache
            : (Array.isArray(data.calendarIndiaHolidayCache) ? data.calendarIndiaHolidayCache : [])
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
        if (typeof data.calendarHolidayCacheCountry === "string")
            calendarHolidayCacheCountry = data.calendarHolidayCacheCountry.toUpperCase().slice(0, 2)
        else if (Array.isArray(data.calendarIndiaHolidayCache))
            calendarHolidayCacheCountry = "IN"
        if (typeof data.calendarHolidayCacheUpdatedMs === "number")
            calendarHolidayCacheUpdatedMs = Math.max(0, data.calendarHolidayCacheUpdatedMs)
        else if (typeof data.calendarIndiaHolidayCacheUpdatedMs === "number")
            calendarHolidayCacheUpdatedMs = Math.max(0, data.calendarIndiaHolidayCacheUpdatedMs)
        else
            calendarHolidayCacheUpdatedMs = 0
    }

    function loadSettings(): void {
        factory = JSON.parse(serializeSettings())
        if (settingsFilePath === "") {
            settingsLoaded = true
            isFirstLaunch = true
            return
        }
        let raw
        try {
            raw = FileStore.read(settingsFilePath)
            if (!raw || String(raw).trim().length === 0) {
                applyCache(readCache() ?? {})
                isFirstLaunch = true
                onboardingCompleted = false
                settingsLoaded = true
                saveSettingsNow()
                return
            }
            const sourceData = JSON.parse(String(raw))
            const sourceVersion = typeof sourceData.configVersion === "number" ? sourceData.configVersion : 0
            const parsed = migrateSettings(sourceData)
            // Join the two only if the saved order already had them as neighbours
            if (parsed.prefs && parsed.prefs.ccSideBySide === undefined) {
                const order = parsed.controlCenterOrder?.sections
                parsed.prefs.ccSideBySide = !order || order.indexOf("connectivity") + 1 === order.indexOf("sliders")
            }
            // First load with the bento layout: keep a hidden header line hidden
            if (parsed.prefs && parsed.prefs.ccSliderStyle === undefined) {
                parsed.prefs.ccMediaStyle = "compact"
                if (parsed.controlCenterShowUserEmail === false)
                    parsed.prefs.ccHeaderText = "none"
            }
            for (const key in schema) {
                const value = checked(key, parsed[key])
                if (value !== undefined)
                    bus[key] = value
            }
            if (batteryCriticalThreshold >= batteryLowThreshold)
                batteryCriticalThreshold = Math.max(1, batteryLowThreshold - 1)
            // Settings saved before v12 still carry the cache
            applyCache(readCache() ?? parsed)
            Qt.callLater(applyAppearanceAll)

            isFirstLaunch = !onboardingCompleted
            settingsLoaded = true
            if (parsed.configVersion !== sourceVersion)
                saveSettingsNow()
        } catch (e) {
            console.warn("ControlBus: failed to parse user-settings.json, using defaults:", e)
            try {
                if (raw === undefined)
                    throw new Error("file could not be read")
                FileStore.write(settingsFilePath + ".corrupt-" + Date.now() + ".bak", String(raw))
            } catch (backupError) {
                saveBlocked = true
                console.warn("ControlBus: backup failed, saving is off:", backupError)
            }
            applyCache(readCache() ?? {})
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
        for (const key in schema)
            if (!keptOnReset.includes(key))
                bus[key] = factory[key]
        onboardingCompleted = keepOnboarding
        calendarHolidayCache = []
        calendarHolidayCacheCountry = calendarCountryCode
        calendarHolidayCacheUpdatedMs = 0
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

    function setQuickTiles(ids: var): void {
        controlCenterQuickTiles = Array.from(ids)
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
        batteryLowThreshold = Math.max(5, Math.min(60, Math.round(parsed)))
        if (batteryCriticalThreshold >= batteryLowThreshold)
            batteryCriticalThreshold = Math.max(1, batteryLowThreshold - 1)
        scheduleSave()
    }

    function setBatteryCriticalThreshold(value: int): void {
        const parsed = Number(value)
        if (!isFinite(parsed))
            return
        batteryCriticalThreshold = Math.max(1, Math.min(40, batteryLowThreshold - 1, Math.round(parsed)))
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

    // Text drawn on the accent has to stay readable whatever color was chosen
    function textOn(hex: string): string {
        const channel = at => parseInt(hex.slice(at, at + 2), 16) / 255
        return 0.299 * channel(1) + 0.587 * channel(3) + 0.114 * channel(5) > 0.6 ? "#0F172A" : "#FFFFFF"
    }

    function applyAppearanceToTheme(targetTheme: var): void {
        if (!targetTheme || !targetTheme.colors)
            return
        for (const part of [targetTheme.bar, targetTheme.popup, targetTheme.menu])
            if (part && part.font)
                part.font.family = prefs.fontFamily
        const isDark = themeMode === "dark" ? true
            : themeMode === "light" ? false
            : !!targetTheme.dark
        const hasValidCustomAccent = /^#[0-9A-Fa-f]{6}$/.test(customAccent)

        if (themeMode === "wallpaper" && matugenPalette) {
            applyMatugenToTheme(targetTheme, matugenPalette, isDark)
            if (hasValidCustomAccent) {
                targetTheme.colors.accent = customAccent
                targetTheme.colors.textOnAccent = textOn(customAccent)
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
                targetTheme.menu.radius = popupRadius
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
        c.textOnAccent = hasValidCustomAccent ? textOn(customAccent) : isDark ? "#0F172A" : "#FFFFFF"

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
            targetTheme.menu.radius = popupRadius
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
        if (/^#[0-9A-Fa-f]{6}$/.test(customAccent)) c.textOnAccent = textOn(customAccent)
        else if (onPrimary) c.textOnAccent = onPrimary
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
        c.success = isDark ? "#4ADE80" : "#16A34A"
        c.warning = isDark ? "#FBBF24" : "#D97706"
        if (errorColor) {
            c.critical = errorColor
        } else {
            c.critical = isDark ? "#FB7185" : "#E11D48"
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
            targetTheme.menu.radius = popupRadius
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
    signal timerToggleRequested()
    signal openOnboardingRequested()
    signal openSettingsRequested(string page)
    signal weatherRefreshRequested()
    signal weatherLocationChanged()
    signal wifiRefreshRequested()
    signal btRefreshRequested()

    function toggleActiveTimer(): void { timerToggleRequested() }
    function toggle(screen: string): void { toggleRequested(screen) }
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
    function openSettingsOn(page: string, scr: var): void { setTargetScreen(scr); openSettingsRequested(page || "general") }
    function requestWifiRefresh(): void { wifiBurstTimer.startBurst(); wifiRefreshRequested() }
    function requestBtRefresh(): void { btBurstTimer.startBurst(); btRefreshRequested() }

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
