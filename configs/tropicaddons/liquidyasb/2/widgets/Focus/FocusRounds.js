.pragma library
// Defaults and daily minutes retain the existing file format. Calculate in whole seconds.
var sounds = { Alarm05: 8.3, Alarm06: 6.8, Alarm03: 4, Alarm09: 5.5, Ring06: 3.5, Ring09: 9.9, "": 0 }
var limits = { work: [1, 10800], pause: [1, 3600] }
function key(now) { return Qt.formatDate(now, "yyyy-MM-dd") }
function clock(seconds) {
    var hours = Math.floor(seconds / 3600), minutes = Math.floor(seconds / 60) % 60
    return (hours ? hours + ":" + String(minutes).padStart(2, "0") : minutes) + ":" + String(seconds % 60).padStart(2, "0")
}
function entry(seconds) { return seconds < 3600 && seconds % 60 === 0 ? String(seconds / 60) : clock(seconds) }
function parseDuration(value, part) {
    var text = String(value).trim().toLowerCase().replace(/\s*[.,;:]\s*/g, ":"), total = 0
    if (/^\d+$/.test(text)) total = Number(text) * 60
    else if (/^\d+(?::[0-5]?\d){1,2}$/.test(text)) {
        total = text.split(":").reduce(function(sum, unit) { return 60 * sum + Number(unit) }, 0)
    } else {
        var match = /^(?:(\d+)\s*(?:h|sa)\s*)?(?:(\d+)\s*(?:m|dk)\s*)?(?:(\d+)\s*(?:s|sn))?$/.exec(text)
        if (!match) return 0
        var h = Number(match[1] || 0), m = Number(match[2] || 0), s = Number(match[3] || 0)
        if ((match[1] && m >= 60) || ((match[1] || match[2]) && s >= 60)) return 0
        total = h * 3600 + m * 60 + s
    }
    return total >= limits[part][0] && total <= limits[part][1] ? total : 0
}
function clean(saved) {
    var read = saved && typeof saved === "object" ? saved : {}
    var number = function (v, low, high, fallback) { return typeof v === "number" && isFinite(v) ? Math.max(low, Math.min(high, v)) : fallback }
    var minutes = function (v, low, high, fallback) { return Math.round(number(v, low, high, fallback) * 60) / 60 }
    var state = {
        sound: Object.prototype.hasOwnProperty.call(sounds, read.sound) ? read.sound : "Alarm05",
        work: minutes(read.work, 1/60, 180, 25), pause: minutes(read.pause, 1/60, 60, 5),
        phase: ["work", "pause", "rest"].indexOf(read.phase) >= 0 ? read.phase : "work",
        endsAt: number(read.endsAt, 0, 9e15, 0),
        left: Math.round(number(read.left, 0, 9 * 3600, 0)),
        extra: Math.floor(number(read.extra, 0, 60, 0)),
        round: Math.floor(number(read.round, 0, 3, 0)),
        day: typeof read.day === "string" ? read.day : "",
        rounds: Math.floor(number(read.rounds, 0, 86400, 0)), minutes: minutes(read.minutes, 0, 1440, 0),
        duration: 0
    }
    // A session started by the old version has no snapshot until its first edit.
    if (active(state)) state.duration = Math.max(state.left, Math.round(number(read.duration, 1, 86400, length(state))))
    return state
}
function times(sound) { return sounds[sound] > 0 ? Math.max(1, Math.round(14 / sounds[sound])) : 0 }
function length(state) {
    return state.duration || Math.round(60 * (state.extra || (state.phase === "work" ? state.work : state.phase === "pause" ? state.pause : state.pause * 3)))
}
function left(state, now) {
    return state.endsAt ? Math.max(0, Math.ceil((state.endsAt - now) / 1000)) : state.left || length(state)
}
function active(state) { return state.endsAt > 0 || state.left > 0 }
function change(state, part) { return Object.assign({}, state, part) }
function stepped(part, seconds, step, up) {
    var to = up ? Math.floor(seconds / step) * step + step : Math.ceil(seconds / step) * step - step
    if (to <= 0 && seconds > 60) return 60
    return Math.max(limits[part][0], Math.min(limits[part][1], to))
}
function configure(state, part, seconds) {
    if (!Number.isInteger(seconds) || seconds < 1 || seconds > limits[part][1]) return state
    var result = change(state, {})
    result[part] = seconds / 60
    return result
}
// The large field edits the remainder only. Time already spent still counts.
function retime(state, seconds, now) {
    var part = state.phase === "work" ? "work" : "pause"
    if (state.phase === "rest" || !Number.isInteger(seconds) || seconds < 1 || seconds > limits[part][1]) return state
    if (!active(state)) return configure(state, part, seconds)
    var current = left(state, now)
    if (!current || current === seconds) return state
    return change(state, { duration: Math.max(0, length(state) - current) + seconds,
        left: state.endsAt ? 0 : seconds, endsAt: state.endsAt ? now + seconds * 1000 : 0 })
}
function start(state, now) { return change(state, { duration: length(state), endsAt: now + left(state, now) * 1000, left: 0 }) }
function pause(state, now) { return change(state, { left: left(state, now), endsAt: 0 }) }
function reset(state) { return change(state, { phase: "work", endsAt: 0, left: 0, round: 0, extra: 0, duration: 0 }) }
function extend(state, phase, round, minutes, now) {
    return change(state, { phase: phase, round: round, extra: minutes, duration: minutes * 60, left: 0, endsAt: now + minutes * 60000 })
}
function next(state, now, finished) {
    var today = key(new Date(now)), same = state.day === today
    var result = change(state, { endsAt: 0, left: 0, extra: 0, duration: 0 })
    if (state.phase !== "work")
        return change(result, { phase: "work", round: state.phase === "rest" ? 0 : (state.round + 1) % 4 })
    if (finished) {
        var seconds = (same ? Math.round(state.minutes * 60) : 0) + length(state)
        result = change(result, { day: today, rounds: (same ? state.rounds : 0) + (state.extra > 0 ? 0 : 1), minutes: Math.min(86400, seconds) / 60 })
    }
    return change(result, { phase: state.round >= 3 ? "rest" : "pause" })
}
