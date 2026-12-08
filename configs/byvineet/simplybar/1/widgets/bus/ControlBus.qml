pragma Singleton

import QtQuick
import Yasb
import Yasb.Common

// ─────────────────────────────────────────────────────────────
// ControlBus — shared state, cross-bar signaling, and centralized
// user-settings persistence for YASB.
//
// User preferences live in this addon's data folder
// (%LOCALAPPDATA%\YASB\data\byvineet.simplybar), so updates never
// overwrite personal settings. Settings written by SimplyBar 1.0.x in
// the shared %LOCALAPPDATA%\YASB folder are carried over on first load.
// ─────────────────────────────────────────────────────────────
QtObject {
    id: bus

    readonly property string projectName: "SimplyBar"
    readonly property string projectVersion: "1.0.0"
    readonly property int currentConfigVersion: 1

    // ── Cross-bar runtime state ────────────────────────────────
    property bool ccOpen: false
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

    // ── Centralized persistent user settings ──────────────────
    // The data folder YASB gives every addon (see the addon docs):
    // %LOCALAPPDATA%\YASB\data\byvineet.simplybar. All persistent
    // SimplyBar state goes through dataFile() so it lives there.
    readonly property DataFolder dataFolder: DataFolder {}

    function dataFile(fileName: string): string {
        try {
            const path = dataFolder.file(fileName)
            if (path && String(path).length > 0)
                return path
        } catch (e) { }
        try {
            return FileStore.resolve("%LOCALAPPDATA%/YASB/data/byvineet.simplybar/" + fileName)
        } catch (e) { }
        return ""
    }

    // Pre-1.1 location in the shared %LOCALAPPDATA%\YASB folder, read
    // once so existing user state survives the move into the data folder.
    function legacyFile(fileName: string): string {
        try {
            return FileStore.resolve("%LOCALAPPDATA%/YASB/" + fileName)
        } catch (e) {
            return ""
        }
    }
    readonly property string settingsFilePath: dataFile("user-settings.json")

    property bool settingsLoaded: false
    property bool isFirstLaunch: false

    // Onboarding
    property bool onboardingCompleted: false

    // Appearance
    property string themeMode: "wallpaper"   // "wallpaper" | "dark" | "light"
    property string customAccent: ""         // "" = auto (wallpaper or Windows accent), or "#RRGGBB"
    property real surfaceOpacity: 0.70       // 0.45 .. 0.95
    property int barRadius: 18               // 8 .. 24

    // Media
    property bool mediaEnabled: true
    property bool mediaDynamicAccent: true
    property bool mediaShowVisualizer: true
    property bool mediaShowLyrics: true

    // Weather
    property bool weatherEnabled: true
    property string weatherCity: ""
    property real weatherLat: 0
    property real weatherLon: 0
    property string weatherUnits: "metric"   // "metric" | "imperial"
    property bool weatherShowLocation: false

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
    property bool systrayEnabled: true
    property bool controlCenterPillEnabled: true
    property bool wallpapersEnabled: true
    property bool wallpapersShowInBar: false
    property string wallpaperFolder: ""      // "" = default %USERPROFILE%/Pictures/Wallpapers

    // Behavior / Hot Corners
    property bool hotCornersEnabled: true
    property bool hotCornersShowOsd: true
    property bool hotCornersInvertWheel: false
    property int hotCornersVolumeStep: 2
    property int hotCornersBrightnessStep: 5

    // Registered themes so appearance changes update all bars immediately
    property var registeredThemes: []

    function registerTheme(targetTheme: var): void {
        if (!targetTheme)
            return
        for (let i = 0; i < registeredThemes.length; i++) {
            if (registeredThemes[i] === targetTheme) {
                applyAppearanceToTheme(targetTheme)
                return
            }
        }
        registeredThemes.push(targetTheme)
        applyAppearanceToTheme(targetTheme)
    }

    function applyAppearanceAll(): void {
        for (let i = 0; i < registeredThemes.length; i++)
            applyAppearanceToTheme(registeredThemes[i])
    }

    Component.onCompleted: loadSettings()

    property Timer saveTimer: Timer {
        interval: 250
        onTriggered: bus.saveSettingsNow()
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
            mediaEnabled: mediaEnabled,
            mediaDynamicAccent: mediaDynamicAccent,
            mediaShowVisualizer: mediaShowVisualizer,
            mediaShowLyrics: mediaShowLyrics,
            weatherEnabled: weatherEnabled,
            weatherCity: weatherCity,
            weatherLat: weatherLat,
            weatherLon: weatherLon,
            weatherUnits: weatherUnits,
            weatherShowLocation: weatherShowLocation,
            clockEnabled: clockEnabled,
            clockShowDate: clockShowDate,
            clockShowIcon: clockShowIcon,
            clock24Hour: clock24Hour,
            batteryEnabled: batteryEnabled,
            systrayEnabled: systrayEnabled,
            controlCenterPillEnabled: controlCenterPillEnabled,
            wallpapersEnabled: wallpapersEnabled,
            wallpapersShowInBar: wallpapersShowInBar,
            wallpaperFolder: wallpaperFolder,
            hotCornersEnabled: hotCornersEnabled,
            hotCornersShowOsd: hotCornersShowOsd,
            hotCornersInvertWheel: hotCornersInvertWheel,
            hotCornersVolumeStep: hotCornersVolumeStep,
            hotCornersBrightnessStep: hotCornersBrightnessStep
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
        if (ver < 1)
            data.configVersion = 1
        return data
    }

    function loadSettings(): void {
        if (settingsFilePath === "") {
            settingsLoaded = true
            isFirstLaunch = true
            return
        }
        try {
            let raw = ""
            try {
                raw = FileStore.read(settingsFilePath)
            } catch (e) {
                raw = ""
            }
            let migratedFromLegacy = false
            if (!raw || String(raw).trim().length === 0) {
                // First run in the data folder: carry over pre-1.1 settings
                // from the shared %LOCALAPPDATA%\YASB folder if present.
                const legacyPath = legacyFile("user-settings.json")
                if (legacyPath !== "") {
                    try {
                        const legacyRaw = FileStore.read(legacyPath)
                        if (legacyRaw && String(legacyRaw).trim().length > 0) {
                            raw = legacyRaw
                            migratedFromLegacy = true
                        }
                    } catch (e) { }
                }
            }
            if (!raw || String(raw).trim().length === 0) {
                isFirstLaunch = true
                onboardingCompleted = false
                settingsLoaded = true
                saveSettingsNow()
                return
            }
            const parsed = migrateSettings(JSON.parse(String(raw)))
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

            if (typeof parsed.mediaEnabled === "boolean") mediaEnabled = parsed.mediaEnabled
            if (typeof parsed.mediaDynamicAccent === "boolean") mediaDynamicAccent = parsed.mediaDynamicAccent
            if (typeof parsed.mediaShowVisualizer === "boolean") mediaShowVisualizer = parsed.mediaShowVisualizer
            if (typeof parsed.mediaShowLyrics === "boolean") mediaShowLyrics = parsed.mediaShowLyrics

            if (typeof parsed.weatherEnabled === "boolean") weatherEnabled = parsed.weatherEnabled
            if (typeof parsed.weatherCity === "string") weatherCity = parsed.weatherCity
            if (typeof parsed.weatherLat === "number") weatherLat = parsed.weatherLat
            if (typeof parsed.weatherLon === "number") weatherLon = parsed.weatherLon
            if (parsed.weatherUnits === "metric" || parsed.weatherUnits === "imperial")
                weatherUnits = parsed.weatherUnits
            if (typeof parsed.weatherShowLocation === "boolean") weatherShowLocation = parsed.weatherShowLocation

            if (typeof parsed.clockEnabled === "boolean") clockEnabled = parsed.clockEnabled
            if (typeof parsed.clockShowDate === "boolean") clockShowDate = parsed.clockShowDate
            if (typeof parsed.clockShowIcon === "boolean") clockShowIcon = parsed.clockShowIcon
            if (typeof parsed.clock24Hour === "boolean") clock24Hour = parsed.clock24Hour
            if (typeof parsed.batteryEnabled === "boolean") batteryEnabled = parsed.batteryEnabled
            if (typeof parsed.systrayEnabled === "boolean") systrayEnabled = parsed.systrayEnabled
            if (typeof parsed.controlCenterPillEnabled === "boolean") controlCenterPillEnabled = parsed.controlCenterPillEnabled
            if (typeof parsed.wallpapersEnabled === "boolean") wallpapersEnabled = parsed.wallpapersEnabled
            if (typeof parsed.wallpapersShowInBar === "boolean") wallpapersShowInBar = parsed.wallpapersShowInBar
            if (typeof parsed.wallpaperFolder === "string") wallpaperFolder = parsed.wallpaperFolder

            if (typeof parsed.hotCornersEnabled === "boolean") hotCornersEnabled = parsed.hotCornersEnabled
            if (typeof parsed.hotCornersShowOsd === "boolean") hotCornersShowOsd = parsed.hotCornersShowOsd
            if (typeof parsed.hotCornersInvertWheel === "boolean") hotCornersInvertWheel = parsed.hotCornersInvertWheel
            if (typeof parsed.hotCornersVolumeStep === "number") hotCornersVolumeStep = Math.max(1, Math.min(15, parsed.hotCornersVolumeStep))
            if (typeof parsed.hotCornersBrightnessStep === "number") hotCornersBrightnessStep = Math.max(1, Math.min(20, parsed.hotCornersBrightnessStep))

            isFirstLaunch = !onboardingCompleted
            settingsLoaded = true
            if (migratedFromLegacy)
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
        mediaEnabled = true
        mediaDynamicAccent = true
        mediaShowVisualizer = true
        mediaShowLyrics = true
        weatherEnabled = true
        weatherCity = ""
        weatherLat = 0
        weatherLon = 0
        weatherUnits = "metric"
        weatherShowLocation = false
        clockEnabled = true
        clockShowDate = true
        clockShowIcon = false
        clock24Hour = detectSystem24Hour()
        batteryEnabled = true
        systrayEnabled = true
        controlCenterPillEnabled = true
        wallpapersEnabled = true
        wallpapersShowInBar = false
        wallpaperFolder = ""
        hotCornersEnabled = true
        hotCornersShowOsd = true
        hotCornersInvertWheel = false
        hotCornersVolumeStep = 2
        hotCornersBrightnessStep = 5
        saveSettingsNow()
        applyAppearanceAll()
    }

    function setSetting(key: string, value: var): void {
        bus[key] = value
        scheduleSave()
        if (key === "themeMode" || key === "customAccent" || key === "surfaceOpacity")
            applyAppearanceAll()
    }

    function setWeatherLocation(city: string, lat: real, lon: real): void {
        weatherCity = city
        weatherLat = lat
        weatherLon = lon
        saveSettingsNow()
        weatherRefreshRequested()
    }

    // ── Appearance & Matugen Theme Engine ─────────────────────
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
            if (targetTheme.popup)
                targetTheme.popup.background = Qt.alpha(targetTheme.colors.background, surfaceOpacity)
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

        if (targetTheme.popup)
            targetTheme.popup.background = Qt.alpha(c.background, surfaceOpacity)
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
        if (targetTheme.popup)
            targetTheme.popup.background = Qt.alpha(c.background, surfaceOpacity)
    }

    // ── Optimistic radio states (-1 = idle, 0 = off, 1 = on) ──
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

    // ── Cross-component signals ───────────────────────────────
    signal toggleRequested(string screen)
    signal openRequested(string screen)
    signal releaseRequested(string screen)
    signal timerToggleRequested()
    signal openOnboardingRequested()
    signal openSettingsRequested(string page)
    signal weatherRefreshRequested()

    function toggleActiveTimer(): void { timerToggleRequested() }
    function toggle(screen: string): void { toggleRequested(screen) }
    function open(screen: string): void { openRequested(screen) }
    function release(screen: string): void { releaseRequested(screen) }
    function openOnboarding(): void { openOnboardingRequested() }
    function openSettings(page: string): void { openSettingsRequested(page || "general") }
}
