.pragma library

function nextDayPrecipitation(upcomingHours) {
    const hours = upcomingHours.slice(0, 24)
    if (hours.length < 24 || hours.some(hour => !Number.isFinite(hour.precipitation)))
        return null
    return hours.reduce((sum, hour) => sum + hour.precipitation, 0)
}

function wetBulb(temperature, humidity, imperial) {
    if (!Number.isFinite(temperature) || !Number.isFinite(humidity))
        return null
    const celsius = imperial ? (temperature - 32) * 5 / 9 : temperature
    if (humidity === 100)
        return temperature
    // Stull's sea-level approximation, restricted to its ordinary temperature/humidity range.
    if (celsius < -20 || celsius > 50 || humidity < 5 || humidity > 99 || (celsius < 0 && humidity < 20))
        return null
    const result = celsius * Math.atan(0.151977 * Math.sqrt(humidity + 8.313659))
        + Math.atan(celsius + humidity) - Math.atan(humidity - 1.676331)
        + 0.00391838 * Math.pow(humidity, 1.5) * Math.atan(0.023101 * humidity) - 4.686035
    const estimate = Math.min(celsius, result)
    return imperial ? estimate * 9 / 5 + 32 : estimate
}

function solarProgress(time, sunrise, sunset) {
    // The forecast strings are local to the place; compare them on the same civil-time clock.
    const now = Date.parse(`${time ?? ""}Z`)
    const rise = Date.parse(`${sunrise ?? ""}Z`)
    const set = Date.parse(`${sunset ?? ""}Z`)
    if (!Number.isFinite(now) || !(set > rise) || now < rise || now > set)
        return -1
    return (now - rise) / (set - rise)
}

// Clamp both control points to keep each curve within its samples.
function spline(points) {
    let path = `L ${points[0].x} ${points[0].y}`
    const last = points.length - 1
    for (let index = 0; index < last; ++index) {
        const p0 = points[Math.max(0, index - 1)]
        const p1 = points[index]
        const p2 = points[index + 1]
        const p3 = points[Math.min(last, index + 2)]
        const low = Math.min(p1.y, p2.y)
        const high = Math.max(p1.y, p2.y)
        const y1 = Math.max(low, Math.min(p1.y + (p2.y - p0.y) * 0.2, high))
        const y2 = Math.max(low, Math.min(p2.y - (p3.y - p1.y) * 0.2, high))
        path += ` C ${p1.x + (p2.x - p0.x) * 0.2} ${y1} ${p2.x - (p3.x - p1.x) * 0.2} ${y2} ${p2.x} ${p2.y}`
    }
    return path
}

function graphPaths(points, hourWidth, fillBottom) {
    const lines = []
    const areas = []
    let segment = []
    // Leave the entire column blank whenever the provider has no value.
    for (let index = 0; index <= points.length; ++index) {
        const point = points[index]
        if (point) {
            segment.push(point)
        } else if (segment.length) {
            const first = segment[0]
            const last = segment[segment.length - 1]
            const left = first.x - hourWidth / 2
            const right = last.x + hourWidth / 2
            const curve = segment.length > 1 ? ` ${spline(segment)}` : ""
            const line = `M ${left} ${first.y}${curve} L ${right} ${last.y}`
            lines.push(line)
            areas.push(`${line} L ${right} ${fillBottom} L ${left} ${fillBottom} Z`)
            segment = []
        }
    }
    return { line: lines.join(" "), area: areas.join(" ") }
}
