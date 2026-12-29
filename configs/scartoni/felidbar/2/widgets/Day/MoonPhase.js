.pragma library

const phases = [
    "newMoon", "waxingCrescent", "firstQuarter", "waxingGibbous",
    "fullMoon", "waningGibbous", "lastQuarter", "waningCrescent"
]

function sinDegrees(angle) {
    return Math.sin(angle * Math.PI / 180)
}

function elongation(time) {
    // Truncated Meeus longitude series; enough for a daily estimate, not an ephemeris.
    const t = (time - Date.UTC(2000, 0, 1, 12)) / (86400000 * 36525)
    const moonMean = 218.3164477 + 481267.88123421 * t
    const sunMean = 280.46646 + 36000.76983 * t
    const d = 297.8501921 + 445267.1114034 * t
    const m = 357.5291092 + 35999.0502909 * t
    const moonAnomaly = 134.9633964 + 477198.8675055 * t
    const f = 93.272095 + 483202.0175233 * t
    const moon = moonMean
        + 6.289 * sinDegrees(moonAnomaly)
        + 1.274 * sinDegrees(2 * d - moonAnomaly)
        + 0.658 * sinDegrees(2 * d)
        + 0.214 * sinDegrees(2 * moonAnomaly)
        - 0.186 * sinDegrees(m)
        - 0.114 * sinDegrees(2 * f)
        + 0.059 * sinDegrees(2 * d - 2 * moonAnomaly)
        + 0.057 * sinDegrees(2 * d - m - moonAnomaly)
        + 0.053 * sinDegrees(2 * d + moonAnomaly)
        + 0.046 * sinDegrees(2 * d - m)
        + 0.041 * sinDegrees(moonAnomaly - m)
        - 0.035 * sinDegrees(d)
        - 0.031 * sinDegrees(m + moonAnomaly)
    const sun = sunMean + 1.915 * sinDegrees(m) + 0.020 * sinDegrees(2 * m)
    return ((moon - sun) % 360 + 360) % 360
}

function forDate(date) {
    const start = new Date(date.getTime())
    start.setHours(0, 0, 0, 0)
    const end = new Date(start.getTime())
    end.setDate(end.getDate() + 1)
    end.setHours(0, 0, 0, 0)
    const from = elongation(start.getTime())
    const to = elongation(end.getTime())
    const nextQuarter = Math.ceil(from / 90)
    // Major phases belong to the local civil day of the crossing.
    if (nextQuarter * 90 < (to < from ? to + 360 : to))
        return phases[(nextQuarter % 4) * 2]
    return phases[2 * Math.floor(from / 90) + 1]
}
