.pragma library
// The settings of the bar, shared by the bars on every screen and by their widgets.
var defaults = {
    tint: 0,
    tone: "#5b8def",
    toneStrength: 0,
    // Whose colour that is: "own", or "wallpaper" for the one the wallpaper has
    toneSource: "own",
    tonePanels: true,
    capsule: 0.08,
    panelTint: 0.34,
    highContrast: false,
    // Over a light wallpaper or a window the panels and the capsules get as dark as their white text needs
    shadeBright: true,
    // "inter" comes with the bar, "windows" is Segoe UI
    typeface: "inter",
    spacing: 12,
    // The bar starts with few widgets. These are turned on in the settings. The power menu is in the Control Center.
    hidden: ["Notes", "Cpu", "Memory", "Wallpapers", "PowerMenu"],
    // Which slot each widget is in, in order. Empty is what config.yaml says.
    places: ["left/Weather", "left/ActiveWindow", "left/Notes", "center/Clock", "right/Media", "right/Systray", "right/Cpu", "right/Memory", "right/Wallpapers",
        "right/Focus", "right/Brightness", "right/Volume", "right/Notifications", "right/ControlCenter", "right/PowerMenu"],
    // The Control Center's controls with their sizes, or the name of an arrangement that fits this PC (Controls.js)
    controls: ["start:plain"],
    // What the active window shows: "app", "title" or "icon"
    windowLabel: "app",
    clock12: false,
    clockSeconds: false,
    clockDate: true,
    // "small" is one line of text with the date first, as it was before 2027
    clockSize: "medium",
    holidays: true,
    // Whose public holidays: the country set in Windows, or its two letters
    holidayCountry: "auto",
    weekNumbers: false,
    hoverLight: true,
    reduceMotion: false,
    liveGlass: true,
    // The glass's edge: a rim of light on the panels, a darker and brighter edge on the bar, and the wallpaper bent at
    // a panel's edge where no window lies behind it. That last one is not on by itself, as every panel then keeps its
    // part of the wallpaper in memory.
    edgePanel: true,
    edgeBar: true,
    edgeStrip: false,
    autoHideAtStart: false,
    // What the capsule in the middle tells: the microphone, timers and events of the calendar. Also "devices", which
    // are headphones and the charger.
    tells: ["microphone", "timers", "calendar"],
    // The name of the track beside the record
    trackName: false,
    // The last nine covers behind the record in its panel
    coverWall: true,
    wallpaperFolder: "",
    arrivals: true,
    arrivalStyle: "slide",
    arrivalSize: 16,
    arrivalSeconds: 2.2
}
// What a bar started with before 2027. Settings that were saved then and do not say it themselves mean this, so the bar
// of someone who already has one stays as it is.
var earlier = {
    hidden: ["Wallpapers", "Brightness"],
    places: [],
    controls: ["grid:6", "network:3x1", "media:3x3", "bluetooth:3x1", "power:3x1", "brightness:1x2", "volume:1x2",
        "focus:1x1", "appearance:1x1", "airplane:1x1", "saver:1x1", "microphone:1x1", "screenshot:1x1", "calculator:1x1", "lock:1x1"],
    trackName: true
}
var limits = { tint: [0, 0.8], toneStrength: [0, 0.5], capsule: [0, 0.6], panelTint: [0.14, 0.89], spacing: [6, 22], arrivalSize: [12, 22], arrivalSeconds: [1, 6] }
var choices = { typeface: ["inter", "windows"], clockSize: ["small", "medium", "large"], toneSource: ["own", "wallpaper"], windowLabel: ["app", "title", "icon"], arrivalStyle: ["slide", "grow"] }
var bars = []

// Only known settings with usable values, so a damaged or older file never breaks the bar. No text at all is a new bar.
function parse(text) {
    var read = {}
    try { read = JSON.parse(text || "{}") || {} } catch (error) { read = {} }
    // Before, the capsule also told the track and the volume, and the microphone was one of the devices
    if (!Array.isArray(read.tells) && Array.isArray(read.island))
        read.tells = defaults.tells.filter(function (one) { return read.island.indexOf(one === "microphone" ? "devices" : one) >= 0 })
    var result = {}, start = text ? Object.assign({}, defaults, earlier) : defaults
    for (var key in defaults) {
        var value = read[key]
        if (typeof value !== typeof defaults[key] || (typeof value === "number" && !isFinite(value))
                || (choices[key] && choices[key].indexOf(value) < 0))
            value = start[key]
        if (key === "tone" && !/^#[0-9a-f]{6}$/i.test(value))
            value = defaults[key]
        if (key === "holidayCountry" && !/^(auto|[A-Z]{2})$/.test(value))
            value = defaults[key]
        // A list of names
        if (Array.isArray(defaults[key]))
            value = Array.isArray(value) ? value.filter(function (name) { return typeof name === "string" }) : start[key]
        if (limits[key])
            value = Math.max(limits[key][0], Math.min(limits[key][1], value))
        result[key] = value
    }
    return result
}
function changed(prefs, key, value) {
    var next = Object.assign({}, prefs)
    next[key] = value
    return parse(JSON.stringify(next))
}
// What an arrangement to start with changes. An empty name changes nothing but brings the weather.
function begun(prefs, name, weather) {
    var next = Object.assign({}, prefs)
    if (name) {
        next.controls = ["start:" + name]
        next.trackName = name === "music"
        next.places = defaults.places
        next.hidden = defaults.hidden.filter(function (one) { return name !== "gauges" || (one !== "Cpu" && one !== "Memory") })
    }
    if (weather) next.hidden = next.hidden.filter(function (one) { return one !== "Weather" })
    return parse(JSON.stringify(next))
}
// A new bar asks how it should start, on one screen only
var asked = false
function join(bar) { bars.push(bar) }
function leave(bar) { bars = bars.filter(function (other) { return other !== bar }) }
function share(prefs) { bars.forEach(function (bar) { bar.prefs = prefs }) }
