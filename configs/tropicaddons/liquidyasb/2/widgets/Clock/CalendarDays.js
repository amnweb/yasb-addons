.pragma library
// The days of the calendar with the user's events. Public holidays are in HolidayBook.qml.

function key(date) {
    var pad = function (value) { return String(value).padStart(2, "0") }
    return date.getFullYear() + "-" + pad(date.getMonth() + 1) + "-" + pad(date.getDate())
}
// "2026-02-28" for a yearly event of 29 February in a year without one
function falls(event, date) {
    var today = key(date)
    if (event.date === today) return true
    if (!event.yearly || today < event.date) return false
    if (event.date.slice(5) === today.slice(5)) return true
    return event.date.slice(5) === "02-29" && today.slice(5) === "02-28" && new Date(date.getFullYear(), 1, 29).getMonth() !== 1
}
function on(events, date) {
    return events.filter(function (event) { return falls(event, date) })
        .sort(function (a, b) { return a.time < b.time ? -1 : a.time > b.time ? 1 : a.id - b.id })
}
// 9, 930, 9.30 and 9:30 all are a time; anything else is null, nothing at all is ""
function time(text) {
    var typed = String(text).trim()
    if (typed === "") return ""
    var parts = typed.match(/^(\d{1,2})(?:[:. ]?(\d{2}))?$/)
    if (!parts || Number(parts[1]) > 23 || Number(parts[2] || 0) > 59) return null
    return parts[1].padStart(2, "0") + ":" + (parts[2] || "00")
}
// Only usable events, so a damaged file never breaks the calendar
function clean(list) {
    if (!Array.isArray(list)) return []
    return list.filter(function (event) {
        return event && typeof event.title === "string" && event.title !== "" && /^\d{4}-\d{2}-\d{2}$/.test(event.date) && typeof event.id === "number"
    }).map(function (event) {
        return { id: event.id, title: event.title, date: event.date, time: time(event.time || "") || "", yearly: event.yearly === true,
            color: Math.max(0, Math.min(4, Math.floor(Number(event.color) || 0))), reminded: String(event.reminded || "") }
    })
}
// Events of today whose time has come and that were not told yet. After two hours it is too late to tell.
function due(events, now, late) {
    var today = key(now), minutes = now.getHours() * 60 + now.getMinutes()
    return on(events, now).filter(function (event) {
        if (!event.time || event.reminded === today) return false
        var at = Number(event.time.slice(0, 2)) * 60 + Number(event.time.slice(3))
        return minutes >= at && minutes - at <= late
    })
}
// The next few events after a day, within a year
function coming(events, date, most) {
    var found = []
    if (events.length === 0) return found
    for (var n = 1; n <= 366 && found.length < most; ++n) {
        var day = new Date(date.getFullYear(), date.getMonth(), date.getDate() + n, 12)
        on(events, day).forEach(function (event) { if (found.length < most) found.push({ event: event, day: day, days: n }) })
    }
    return found
}
