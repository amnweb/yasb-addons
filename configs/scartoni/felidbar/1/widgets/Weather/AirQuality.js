.pragma library

// MMA (2026), sections 6.4.3–6.4.4 and 7.3; CONAMA 506/2024, Annex II.
var pollutants = [
    { key: "pm10", hours: 24, limits: [45, 100, 150, 250, 600] },
    { key: "pm2_5", hours: 24, limits: [15, 50, 75, 125, 300] },
    { key: "ozone", hours: 8, limits: [100, 130, 160, 200, 800] },
    { key: "carbon_monoxide", hours: 8, limits: [90, 110, 130, 150, 500] },
    { key: "nitrogen_dioxide", hours: 1, limits: [200, 240, 320, 1130, 3750] },
    { key: "sulphur_dioxide", hours: 24, limits: [40, 50, 125, 800, 2620] }
]

var hour = 3600000
var day = 24 * hour
var upper = [40, 80, 120, 200, 400]

function concentration(value) {
    return Number.isFinite(value) && value >= 0
}

function roundEven(value) {
    const lower = Math.floor(value)
    return Math.abs(value - lower - 0.5) < 1e-9 ? lower + lower % 2 : Math.round(value)
}

function subindex(value, limits) {
    const rounded = roundEven(value)
    const band = limits.findIndex(limit => rounded <= limit)
    if (band < 0)
        return 401 // Displayed as >400, without extrapolating beyond the published table.
    const low = band ? limits[band - 1] + 1 : 0
    const first = band ? upper[band - 1] + 1 : 0
    return Math.round(first + (upper[band] - first) * (rounded - low) / (limits[band] - low))
}

function brazilLevel(value) {
    return value <= 40 ? "good" : value <= 80 ? "aqiModerate"
        : value <= 120 ? "iqarPoor" : value <= 200 ? "iqarVeryPoor" : "iqarWorst"
}

function massUnit(unit) {
    return typeof unit === "string" && unit.replace("µ", "μ") === "μg/m³"
}

function civilTime(text) {
    if (typeof text !== "string" || !/^\d{4}-\d\d-\d\dT\d\d:\d\d$/.test(text))
        return NaN
    const time = Date.parse(text + "Z")
    return Number.isFinite(time) && new Date(time).toISOString().slice(0, 16) === text ? time : NaN
}

function sampleMean(samples, start, end, minimum) {
    let sum = 0
    let count = 0
    for (let at = start; at <= end; at += hour) {
        const value = samples.get(at)
        if (concentration(value)) {
            sum += value
            ++count
        }
    }
    return count >= minimum ? sum / count : NaN
}

function dailyMetric(samples, start, hours) {
    const end = start + 23 * hour
    const daily = sampleMean(samples, start, end, 16)
    if (!Number.isFinite(daily) || hours === 24)
        return daily

    let maximum = NaN
    for (let at = start; at <= end; at += hour) {
        const value = hours === 1 ? samples.get(at) : sampleMean(samples, at - 7 * hour, at, 6)
        if (concentration(value) && (!Number.isFinite(maximum) || value > maximum))
            maximum = value
    }
    return maximum
}

function brazilIndex(hourly, units, reference) {
    if (!Array.isArray(hourly?.time))
        return null

    // Open-Meteo delivers a fixed-offset civil timeline, including days in the past.
    const start = Math.floor(reference / day) * day - day
    const times = hourly.time.map(civilTime)
    if (times.some((time, i) => !Number.isFinite(time) || time % hour !== 0 || (i > 0 && time <= times[i - 1])))
        return null

    const indices = pollutants.map(pollutant => {
        const values = hourly[pollutant.key]
        const unit = units?.[pollutant.key]
        const co = pollutant.key === "carbon_monoxide"
        if (!Array.isArray(values) || values.length !== times.length || (!massUnit(unit) && !(co && unit === "ppm")))
            return NaN
        const samples = new Map(times.map((time, i) => [time, values[i]]))
        const value = dailyMetric(samples, start, pollutant.hours)
        // Use the guide's standard conditions (25 °C and 1 atm); CO limits are in tenths of ppm.
        const normal = co ? 10 * (unit === "ppm" ? value : value * 0.02447 / 28.01) : value
        return concentration(normal) ? subindex(normal, pollutant.limits) : NaN
    })
    // Do not label a partial model result as the overall index.
    if (!indices.every(Number.isFinite))
        return null
    const value = Math.max(...indices)
    return {
        value,
        date: new Date(start).toISOString().slice(0, 10),
        dominant: pollutants.filter((_, i) => indices[i] === value).map(pollutant => pollutant.key)
    }
}

function fromResponse(data, receivedAt) {
    const current = data?.current
    const offset = data?.utc_offset_seconds
    const sampled = civilTime(current?.time)
    if (!Number.isInteger(offset) || Math.abs(offset) > 15 * 3600 || !Number.isFinite(sampled))
        return null
    const sampledAt = sampled - offset * 1000
    if (sampledAt > receivedAt + hour || receivedAt - sampledAt >= 6 * hour)
        return null
    const reference = Math.min(sampled, receivedAt + offset * 1000)
    return {
        us: concentration(current.us_aqi) ? Math.round(current.us_aqi) : null,
        brazil: brazilIndex(data.hourly, data.hourly_units, reference),
        pm25: massUnit(data.current_units?.pm2_5) && concentration(current.pm2_5) ? current.pm2_5 : null,
        pm10: massUnit(data.current_units?.pm10) && concentration(current.pm10) ? current.pm10 : null,
        sampledAt,
        receivedAt,
        offset
    }
}
