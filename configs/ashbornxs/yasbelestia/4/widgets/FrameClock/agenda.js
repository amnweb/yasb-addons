// From the amnweb.agenda addon (MIT, https://github.com/amnweb/yasb-addons), unchanged below
// An event is { uid, title, location, notes, allDay, start, end, rule, exdates }: milliseconds, end exclusive.
// rule is null or { freq, interval, count, until, byDay: [{ ord, wd }], byMonthDay, byMonth, bySetPos }
.pragma library

const DAY = 86400000
const WEEKDAYS = { SU: 0, MO: 1, TU: 2, WE: 3, TH: 4, FR: 5, SA: 6 }
const MAX_PERIODS = 5000

function pad(n) {
    return (n < 10 ? "0" : "") + n
}

function dayKey(time) {
    const d = new Date(time)
    return d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate())
}

function fromKey(key) {
    const [y, m, d] = key.split("-").map(Number)
    return new Date(y, m - 1, d)
}

function addDays(time, days) {
    const d = new Date(time)
    d.setDate(d.getDate() + days)
    return d.getTime()
}

function startOfDay(time) {
    const d = new Date(time)
    d.setHours(0, 0, 0, 0)
    return d.getTime()
}

function daysBetween(a, b) {
    return Math.round((fromKey(b).getTime() - fromKey(a).getTime()) / DAY)
}

function shiftKey(key, days) {
    return dayKey(addDays(fromKey(key).getTime(), days))
}

function editorRange(e) {
    if (e.allDay)
        return { startDay: e.date, endDay: shiftKey(e.date, Math.max(1, e.days || 1) - 1), startMinute: 9 * 60,
            endMinute: 10 * 60 }
    const endDays = Math.floor(e.endMinute / 1440)
    return { startDay: e.date, endDay: shiftKey(e.date, endDays), startMinute: e.startMinute,
        endMinute: e.endMinute - endDays * 1440 }
}

function storedRange(startDay, endDay, allDay, startMinute, endMinute) {
    const days = Math.max(0, daysBetween(startDay, endDay))
    if (allDay)
        return { date: startDay, startMinute: 0, endMinute: 0, days: days + 1 }
    let end = days * 1440 + endMinute
    if (end <= startMinute)
        end += 1440
    return { date: startDay, startMinute: startMinute, endMinute: end, days: 1 }
}

function pickDay(range, target, key) {
    if (target === "end")
        return key < range.startDay ? { startDay: key, endDay: key } : { startDay: range.startDay, endDay: key }
    return { startDay: key, endDay: shiftKey(range.endDay, daysBetween(range.startDay, key)) }
}

function providerOf(url) {
    const u = String(url || "").trim()
    if (/^(https?|webcal):\/\/[^/]*calendar\.google\.com/i.test(u) || /^(https?|webcal):\/\/[^/]*googleusercontent\.com/i.test(u))
        return "Google"
    if (/^(https?|webcal):\/\/[^/]*(outlook\.(office365|office|live)\.com|outlook\.com)/i.test(u))
        return "Outlook"
    if (/^(https?|webcal):\/\/[^/]*icloud\.com/i.test(u))
        return "iCloud"
    if (/^(https?|webcal):\/\//i.test(u) || /^%\w+%$/.test(u))
        return "Link"
    return "File"
}

function toStored(ev) {
    const day = dayKey(ev.start)
    const midnight = fromKey(day).getTime()
    const base = { title: ev.title, location: ev.location || "", notes: ev.notes || "", rule: ev.rule || null,
        exdates: (ev.exdates || []).slice() }
    if (ev.allDay)
        return Object.assign(base, { allDay: true, date: day, startMinute: 0, endMinute: 0,
            days: Math.max(1, daysBetween(day, dayKey(ev.end))) })
    const start = Math.round((ev.start - midnight) / 60000)
    return Object.assign(base, { allDay: false, date: day, startMinute: start,
        endMinute: Math.max(start, Math.round((ev.end - midnight) / 60000)), days: 1 })
}

function localPath(url) {
    const text = String(url)
    if (!/^file:\/\/\//i.test(text))
        return text
    return decodeURIComponent(text.slice(8)).replace(/\//g, "\\")
}

function baseName(path) {
    return String(path).replace(/^.*[\\/]/, "").replace(/\.[^.]*$/, "")
}

// First: a timed event about to start, one that's on, today's all-day one, then the next within lead
function barPick(events, now, lead, soon) {
    if (lead <= 0)
        return null
    const timed = events.filter(e => !e.allDay)
    const allDay = events.filter(e => e.allDay)
    const isOn = e => e.start <= now && e.end > now
    const isComing = e => e.start > now && e.start - now <= lead
    const next = timed.find(isComing)
    const near = next && next.start - now <= soon ? next : undefined
    const event = near || timed.find(isOn) || allDay.find(isOn) || next || allDay.find(isComing)
    if (!event)
        return null
    const at = Math.max(now, event.start)
    const others = events.filter(e => e.key !== event.key && ((e.start === event.start && e.end > now)
        || ((e.allDay || event.start <= now) && e.start <= at && e.end > at)))
    return { event: event, others: others.length }
}

const REPEATS = {
    "": null,
    daily: { freq: "DAILY", interval: 1 },
    weekdays: { freq: "WEEKLY", interval: 1, byDay: [1, 2, 3, 4, 5].map(wd => ({ ord: 0, wd: wd })) },
    weekly: { freq: "WEEKLY", interval: 1 },
    biweekly: { freq: "WEEKLY", interval: 2 },
    monthly: { freq: "MONTHLY", interval: 1 },
    yearly: { freq: "YEARLY", interval: 1 }
}

function ruleFor(repeat) {
    const rule = REPEATS[repeat] || null
    return rule ? JSON.parse(JSON.stringify(rule)) : null
}

function repeatOf(rule) {
    if (!rule)
        return ""
    const days = (rule.byDay || []).map(b => b.wd).join(",")
    if (rule.count || rule.until || rule.byMonthDay || rule.byMonth || rule.bySetPos)
        return "custom"
    if (rule.freq === "DAILY" && rule.interval === 1 && !days)
        return "daily"
    if (rule.freq === "WEEKLY" && rule.interval === 1 && days === "1,2,3,4,5")
        return "weekdays"
    if (rule.freq === "WEEKLY" && !days)
        return rule.interval === 1 ? "weekly" : rule.interval === 2 ? "biweekly" : "custom"
    if (rule.freq === "MONTHLY" && rule.interval === 1 && !days)
        return "monthly"
    if (rule.freq === "YEARLY" && rule.interval === 1 && !days)
        return "yearly"
    return "custom"
}

function daysInMonth(year, month) {
    return new Date(year, month + 1, 0).getDate()
}

function nthWeekday(year, month, ord, wd) {
    const count = daysInMonth(year, month)
    if (ord > 0) {
        const first = new Date(year, month, 1).getDay()
        const day = 1 + ((wd - first + 7) % 7) + (ord - 1) * 7
        return day <= count ? day : 0
    }
    const last = new Date(year, month, count).getDay()
    const day = count - ((last - wd + 7) % 7) + (ord + 1) * 7
    return day >= 1 ? day : 0
}

function monthDays(year, month, rule, firstDay) {
    const count = daysInMonth(year, month)
    let days = []
    if (rule.byDay && rule.byDay.length > 0) {
        for (const b of rule.byDay) {
            if (b.ord !== 0) {
                const d = nthWeekday(year, month, b.ord, b.wd)
                if (d > 0)
                    days.push(d)
            } else {
                for (let d = 1; d <= count; d++) {
                    if (new Date(year, month, d).getDay() === b.wd)
                        days.push(d)
                }
            }
        }
    } else if (rule.byMonthDay && rule.byMonthDay.length > 0) {
        days = rule.byMonthDay.map(n => n > 0 ? n : count + 1 + n)
    } else {
        days = [firstDay]
    }
    days = days.filter((d, i, all) => d >= 1 && d <= count && all.indexOf(d) === i).sort((a, b) => a - b)
    if (rule.bySetPos && rule.bySetPos.length > 0)
        days = rule.bySetPos.map(n => days[n > 0 ? n - 1 : days.length + n]).filter(d => d !== undefined)
            .sort((a, b) => a - b)
    return days
}

function periodStarts(ev, rule, p, s0) {
    const y0 = s0.getFullYear()
    const m0 = s0.getMonth()
    const d0 = s0.getDate()
    const at = (y, m, d) => new Date(y, m, d, s0.getHours(), s0.getMinutes(), s0.getSeconds()).getTime()
    const step = p * rule.interval
    const weekdays = (rule.byDay || []).filter(b => b.ord === 0).map(b => b.wd)
    switch (rule.freq) {
    case "DAILY": {
        const t = at(y0, m0, d0 + step)
        return weekdays.length === 0 || weekdays.includes(new Date(t).getDay()) ? [t] : []
    }
    case "WEEKLY": {
        // Weeks start on Monday, as RFC 5545's default
        const monday = d0 - ((s0.getDay() + 6) % 7) + step * 7
        const days = weekdays.length > 0 ? weekdays : [s0.getDay()]
        return days.map(wd => (wd + 6) % 7).sort((a, b) => a - b).map(offset => at(y0, m0, monday + offset))
    }
    case "MONTHLY": {
        const first = new Date(y0, m0 + step, 1)
        return monthDays(first.getFullYear(), first.getMonth(), rule, d0)
            .map(d => at(first.getFullYear(), first.getMonth(), d))
    }
    case "YEARLY": {
        const year = y0 + step
        const months = rule.byMonth && rule.byMonth.length > 0 ? rule.byMonth.slice().sort((a, b) => a - b) : [m0]
        const out = []
        for (const m of months) {
            const byDay = rule.byDay && rule.byDay.length > 0
            const days = byDay || rule.byMonthDay || rule.bySetPos ? monthDays(year, m, rule, d0)
                : (d0 <= daysInMonth(year, m) ? [d0] : [])
            for (const d of days)
                out.push(at(year, m, d))
        }
        return out
    }
    }
    return []
}

function firstPeriod(ev, rule, from) {
    if (rule.count)
        return 0
    const span = from - (ev.end - ev.start) - ev.start
    if (span <= 0)
        return 0
    const s0 = new Date(ev.start)
    const f = new Date(from)
    let periods = 0
    if (rule.freq === "DAILY")
        periods = span / (rule.interval * DAY)
    else if (rule.freq === "WEEKLY")
        periods = span / (rule.interval * 7 * DAY)
    else if (rule.freq === "MONTHLY")
        periods = ((f.getFullYear() - s0.getFullYear()) * 12 + f.getMonth() - s0.getMonth()) / rule.interval
    else
        periods = (f.getFullYear() - s0.getFullYear()) / rule.interval
    return Math.max(0, Math.floor(periods) - 2)
}

function occurrenceStarts(ev, from, to) {
    const length = Math.max(ev.end - ev.start, 1)
    const overlaps = start => start < to && start + length > from
    const skipped = start => ev.exdates && ev.exdates.length > 0 && ev.exdates.includes(dayKey(start))
    if (!ev.rule)
        return overlaps(ev.start) ? [ev.start] : []
    const rule = ev.rule
    const s0 = new Date(ev.start)
    const out = []
    let made = 0
    for (let p = firstPeriod(ev, rule, from), n = 0; n < MAX_PERIODS; p++, n++) {
        for (const start of periodStarts(ev, rule, p, s0)) {
            if (start < ev.start)
                continue
            if (rule.until && start > rule.until)
                return out
            if (rule.count && made >= rule.count)
                return out
            made++
            if (start >= to)
                return out
            if (overlaps(start) && !skipped(start))
                out.push(start)
        }
    }
    return out
}

function unescapeText(value) {
    return value.replace(/\\([\\;,nN])/g, (m, c) => c === "n" || c === "N" ? "\n" : c)
}

function escapeText(value) {
    return String(value).replace(/\\/g, "\\\\").replace(/;/g, "\\;").replace(/,/g, "\\,").replace(/\r?\n/g, "\\n")
}

function parseLine(line) {
    let quoted = false
    let i = 0
    for (; i < line.length; i++) {
        const c = line[i]
        if (c === '"')
            quoted = !quoted
        else if (c === ":" && !quoted)
            break
    }
    if (i >= line.length)
        return null
    const head = line.slice(0, i).split(";")
    const params = {}
    for (const part of head.slice(1)) {
        const eq = part.indexOf("=")
        if (eq > 0)
            params[part.slice(0, eq).toUpperCase()] = part.slice(eq + 1).replace(/^"|"$/g, "")
    }
    return { name: head[0].toUpperCase(), params: params, value: line.slice(i + 1) }
}

function parseStamp(value) {
    const m = /^(\d{4})(\d{2})(\d{2})(?:T(\d{2})(\d{2})(\d{2})?(Z)?)?$/.exec(value.trim())
    if (!m)
        return null
    return {
        y: +m[1], mo: +m[2] - 1, d: +m[3], h: +(m[4] || 0), mi: +(m[5] || 0), s: +(m[6] || 0),
        date: m[4] === undefined, utc: m[7] === "Z"
    }
}

function wall(st) {
    return Date.UTC(st.y, st.mo, st.d, st.h, st.mi, st.s)
}

function parseOffset(value) {
    const m = /^([+-])(\d{2})(\d{2})/.exec(value.trim())
    return m ? (m[1] === "-" ? -1 : 1) * (+m[2] * 60 + +m[3]) : 0
}

function parseRule(value) {
    const r = {}
    for (const part of value.split(";")) {
        const eq = part.indexOf("=")
        if (eq > 0)
            r[part.slice(0, eq).toUpperCase()] = part.slice(eq + 1)
    }
    const rule = { freq: (r.FREQ || "").toUpperCase(), interval: Math.max(1, parseInt(r.INTERVAL || "1", 10) || 1) }
    if (!["DAILY", "WEEKLY", "MONTHLY", "YEARLY"].includes(rule.freq))
        return null
    if (r.BYHOUR || r.BYMINUTE || r.BYSECOND || r.BYWEEKNO || r.BYYEARDAY)
        return null
    if (r.COUNT)
        rule.count = parseInt(r.COUNT, 10)
    if (r.UNTIL)
        rule.untilText = r.UNTIL
    if (r.BYDAY) {
        rule.byDay = r.BYDAY.split(",").map(s => {
            const m = /^([+-]?\d+)?(SU|MO|TU|WE|TH|FR|SA)$/.exec(s.trim().toUpperCase())
            return m ? { ord: m[1] ? parseInt(m[1], 10) : 0, wd: WEEKDAYS[m[2]] } : null
        }).filter(b => b !== null)
    }
    if (r.BYMONTHDAY)
        rule.byMonthDay = r.BYMONTHDAY.split(",").map(Number).filter(n => !isNaN(n) && n !== 0)
    if (r.BYMONTH)
        rule.byMonth = r.BYMONTH.split(",").map(n => Number(n) - 1).filter(n => n >= 0 && n < 12)
    if (r.BYSETPOS)
        rule.bySetPos = r.BYSETPOS.split(",").map(Number).filter(n => !isNaN(n) && n !== 0)
    return rule
}

function parseDuration(value) {
    const m = /^([+-])?P(?:(\d+)W)?(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?)?$/.exec(value.trim())
    if (!m)
        return null
    const ms = ((+(m[2] || 0) * 7 + +(m[3] || 0)) * 24 * 3600 + +(m[4] || 0) * 3600 + +(m[5] || 0) * 60 + +(m[6] || 0)) * 1000
    return m[1] === "-" ? -ms : ms
}

function zoneOffset(zone, st) {
    const t = wall(st)
    let best = null
    let bestAt = -Infinity
    let latest = null
    let latestAt = -Infinity
    for (const part of zone) {
        let at
        if (part.rule && part.rule.byMonth && part.rule.byMonth.length > 0) {
            const month = part.rule.byMonth[0]
            const b = (part.rule.byDay || [])[0]
            const day = b && b.ord !== 0 ? nthWeekday(st.y, month, b.ord, b.wd) : part.start.d
            at = Date.UTC(st.y, month, day, part.start.h, part.start.mi)
        } else {
            at = wall(part.start)
        }
        if (at <= t && at > bestAt) {
            best = part
            bestAt = at
        }
        if (part.rule && at > latestAt) {
            latest = part
            latestAt = at
        }
    }
    // Before the year's first change, the last change of the year before still holds
    const part = best && !(latest && best !== latest && bestAt < Date.UTC(st.y, 0, 1)) ? best : latest || best || zone[0]
    return part ? part.offset : 0
}

function parseIcs(text, ianaOffset) {
    if (!/BEGIN:VCALENDAR/i.test(text))
        return { name: "", events: [], error: "not an iCalendar file" }
    const lines = text.replace(/\r\n?/g, "\n").replace(/\n[ \t]/g, "").split("\n")
    const zones = {}
    const raw = []
    let name = ""
    let stack = []
    let current = null
    let zone = null
    let zonePart = null
    for (const line of lines) {
        const prop = parseLine(line)
        if (!prop)
            continue
        if (prop.name === "BEGIN") {
            const kind = prop.value.trim().toUpperCase()
            stack.push(kind)
            if (kind === "VEVENT")
                current = []
            else if (kind === "VTIMEZONE")
                zone = { id: "", parts: [] }
            else if (zone && (kind === "STANDARD" || kind === "DAYLIGHT"))
                zonePart = { offset: 0, start: null, rule: null }
            continue
        }
        if (prop.name === "END") {
            const kind = stack.pop()
            if (kind === "VEVENT" && current) {
                raw.push(current)
                current = null
            } else if (kind === "VTIMEZONE" && zone) {
                if (zone.id)
                    zones[zone.id] = zone.parts
                zone = null
            } else if ((kind === "STANDARD" || kind === "DAYLIGHT") && zonePart) {
                if (zonePart.start)
                    zone.parts.push(zonePart)
                zonePart = null
            }
            continue
        }
        if (current && stack[stack.length - 1] === "VEVENT")
            current.push(prop)
        else if (zonePart) {
            if (prop.name === "TZOFFSETTO")
                zonePart.offset = parseOffset(prop.value)
            else if (prop.name === "DTSTART")
                zonePart.start = parseStamp(prop.value)
            else if (prop.name === "RRULE")
                zonePart.rule = parseRule(prop.value)
        } else if (zone && prop.name === "TZID") {
            zone.id = prop.value.trim()
        } else if (stack.length === 1 && prop.name === "X-WR-CALNAME") {
            name = unescapeText(prop.value).trim()
        }
    }

    const offsets = {}
    const instant = (st, tzid) => {
        if (st.date)
            return new Date(st.y, st.mo, st.d).getTime()
        if (st.utc)
            return wall(st)
        if (tzid) {
            if (zones[tzid])
                return wall(st) - zoneOffset(zones[tzid], st) * 60000
            if (!(tzid in offsets))
                offsets[tzid] = ianaOffset ? ianaOffset(tzid) : null
            if (offsets[tzid] !== null)
                return wall(st) - offsets[tzid] * 60000
        }
        return new Date(st.y, st.mo, st.d, st.h, st.mi, st.s).getTime()
    }

    const events = []
    const moved = []
    for (const props of raw) {
        const ev = { uid: "", title: "", location: "", notes: "", allDay: false, start: 0, end: 0, rule: null,
            exdates: [] }
        let startSt = null
        let startTz = ""
        let endValue = null
        let duration = null
        let recurrence = null
        let cancelled = false
        for (const p of props) {
            switch (p.name) {
            case "UID": ev.uid = p.value.trim(); break
            case "SUMMARY": ev.title = unescapeText(p.value).trim(); break
            case "LOCATION": ev.location = unescapeText(p.value).trim(); break
            case "DESCRIPTION": ev.notes = unescapeText(p.value).trim(); break
            case "STATUS": cancelled = p.value.trim().toUpperCase() === "CANCELLED"; break
            case "DTSTART":
                startSt = parseStamp(p.value)
                startTz = p.params.TZID || ""
                break
            case "DTEND": endValue = p; break
            case "DURATION": duration = parseDuration(p.value); break
            case "RRULE": ev.rule = parseRule(p.value); break
            case "EXDATE":
                for (const v of p.value.split(",")) {
                    const st = parseStamp(v)
                    if (st)
                        ev.exdates.push(dayKey(instant(st, p.params.TZID || "")))
                }
                break
            case "RECURRENCE-ID": {
                const st = parseStamp(p.value)
                if (st)
                    recurrence = instant(st, p.params.TZID || "")
                break
            }
            }
        }
        if (!startSt)
            continue
        ev.allDay = startSt.date
        ev.start = instant(startSt, startTz)
        const endSt = endValue ? parseStamp(endValue.value) : null
        if (endSt)
            ev.end = instant(endSt, endValue.params.TZID || startTz)
        else if (duration !== null)
            ev.end = ev.allDay ? addDays(ev.start, Math.round(duration / DAY)) : ev.start + duration
        else
            ev.end = ev.allDay ? addDays(ev.start, 1) : ev.start
        if (ev.end < ev.start)
            ev.end = ev.start
        if (ev.rule && ev.rule.untilText) {
            const st = parseStamp(ev.rule.untilText)
            if (st)
                ev.rule.until = st.date ? addDays(new Date(st.y, st.mo, st.d).getTime(), 1) - 1 : instant(st, startTz)
            delete ev.rule.untilText
        }
        if (!ev.uid)
            ev.uid = ev.title + "@" + ev.start
        if (recurrence !== null) {
            moved.push({ uid: ev.uid, day: dayKey(recurrence) })
            ev.rule = null
            if (cancelled)
                continue
            ev.uid = ev.uid + "@" + recurrence
        } else if (cancelled) {
            continue
        }
        events.push(ev)
    }
    for (const m of moved) {
        for (const ev of events) {
            if (ev.uid === m.uid && ev.rule)
                ev.exdates.push(m.day)
        }
    }
    return { name: name, events: events, error: "" }
}

function stampText(time, allDay) {
    const d = new Date(time)
    const date = d.getFullYear() + pad(d.getMonth() + 1) + pad(d.getDate())
    return allDay ? date : date + "T" + pad(d.getHours()) + pad(d.getMinutes()) + pad(d.getSeconds())
}

function ruleText(rule) {
    const names = ["SU", "MO", "TU", "WE", "TH", "FR", "SA"]
    let text = "FREQ=" + rule.freq
    if (rule.interval > 1)
        text += ";INTERVAL=" + rule.interval
    if (rule.count)
        text += ";COUNT=" + rule.count
    if (rule.until)
        text += ";UNTIL=" + stampText(rule.until, false)
    if (rule.byDay && rule.byDay.length > 0)
        text += ";BYDAY=" + rule.byDay.map(b => (b.ord !== 0 ? b.ord : "") + names[b.wd]).join(",")
    if (rule.byMonthDay && rule.byMonthDay.length > 0)
        text += ";BYMONTHDAY=" + rule.byMonthDay.join(",")
    if (rule.byMonth && rule.byMonth.length > 0)
        text += ";BYMONTH=" + rule.byMonth.map(m => m + 1).join(",")
    if (rule.bySetPos && rule.bySetPos.length > 0)
        text += ";BYSETPOS=" + rule.bySetPos.join(",")
    return text
}

function fold(line) {
    const out = []
    while (line.length > 74) {
        out.push(line.slice(0, 74))
        line = " " + line.slice(74)
    }
    out.push(line)
    return out.join("\r\n")
}

function toIcs(events, calendarName) {
    const now = new Date()
    const stamp = now.getUTCFullYear() + pad(now.getUTCMonth() + 1) + pad(now.getUTCDate()) + "T"
        + pad(now.getUTCHours()) + pad(now.getUTCMinutes()) + pad(now.getUTCSeconds()) + "Z"
    const lines = ["BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//YASB//Agenda//EN", "CALSCALE:GREGORIAN",
        "X-WR-CALNAME:" + escapeText(calendarName)]
    for (const ev of events) {
        const date = ev.allDay ? ";VALUE=DATE" : ""
        lines.push("BEGIN:VEVENT", "UID:" + ev.uid, "DTSTAMP:" + stamp,
            "DTSTART" + date + ":" + stampText(ev.start, ev.allDay), "DTEND" + date + ":" + stampText(ev.end, ev.allDay),
            "SUMMARY:" + escapeText(ev.title))
        if (ev.location)
            lines.push("LOCATION:" + escapeText(ev.location))
        if (ev.notes)
            lines.push("DESCRIPTION:" + escapeText(ev.notes))
        if (ev.rule)
            lines.push("RRULE:" + ruleText(ev.rule))
        const start = new Date(ev.start)
        for (const day of ev.exdates || []) {
            const d = fromKey(day)
            d.setHours(start.getHours(), start.getMinutes(), start.getSeconds())
            lines.push("EXDATE" + date + ":" + stampText(d.getTime(), ev.allDay))
        }
        if (ev.remind >= 0)
            lines.push("BEGIN:VALARM", "ACTION:DISPLAY", "DESCRIPTION:" + escapeText(ev.title),
                "TRIGGER:-PT" + ev.remind + "M", "END:VALARM")
        lines.push("END:VEVENT")
    }
    lines.push("END:VCALENDAR")
    return lines.map(fold).join("\r\n") + "\r\n"
}
