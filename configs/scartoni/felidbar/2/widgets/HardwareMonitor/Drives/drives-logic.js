function evaluate(drives, limits, tr) {
    let worst = null
    const disks = drives.map(drive => {
        const reasons = []
        function flag(critical, text) {
            const reason = { level: critical ? "critical" : "warning", text }
            reasons.push(reason)
            if (!worst || (critical && worst.level !== "critical"))
                worst = { level: reason.level, text: text.startsWith(drive.letter + ":") ? text : drive.letter + ": " + text }
        }
        const kind = drive.type === "NVMe" ? "nvme" : drive.type === "HDD" ? "hdd" : "ssd"
        const warn = drive.temperature_limit > 0 ? drive.temperature_limit : limits[kind + "WarnTemp"]
        const crit = Math.max(warn, limits[kind + "CritTemp"])
        if (drive.temperature >= warn)
            flag(drive.temperature >= crit, tr("drives.temperatureAlert").arg(drive.temperature)
                .arg(drive.temperature >= crit ? crit : warn))
        if (drive.health >= 0 && drive.health < limits.lifeWarn)
            flag(drive.health < limits.lifeCrit, tr("drives.lifeAlert").arg(drive.health)
                .arg(drive.health < limits.lifeCrit ? limits.lifeCrit : limits.lifeWarn))
        const usedPercent = Math.round(drive.percent)
        if (usedPercent >= limits.usedWarn)
            flag(usedPercent >= limits.usedCrit, tr("drives.volumeAlert").arg(drive.letter).arg(usedPercent))
        const state = reasons.some(reason => reason.level === "critical") ? "critical" : reasons.length ? "warning" : "ok"
        return Object.assign({}, drive, { usedPercent, status: { state, reasons } })
    })
    return { disks, state: worst?.level ?? "ok", reason: worst?.text ?? "" }
}

// In 1024s, the way Explorer shows sizes: "941 GB", "1.8 TB"
function formatBytes(bytes, locale) {
    var units = ["B", "KB", "MB", "GB", "TB", "PB"]
    var value = Math.max(0, Number(bytes) || 0)
    var unit = 0
    while (value >= 1024 && unit < units.length - 1) {
        value /= 1024
        unit++
    }
    var shown = value >= 100 || unit === 0 ? Math.round(value) : Math.round(value * 10) / 10
    return shown.toLocaleString(locale, "f", Number.isInteger(shown) ? 0 : 1) + " " + units[unit]
}

function formatHours(hours, tr) {
    var whole = Math.max(0, Math.floor(hours))
    if (whole < 24)
        return tr(whole === 1 ? "drives.oneHour" : "drives.hours").arg(whole)
    var days = Math.floor(whole / 24)
    var years = Math.floor(days / 365)
    var rest = days % 365
    var parts = []
    if (years > 0)
        parts.push(tr(years === 1 ? "drives.oneYear" : "drives.years").arg(years))
    if (rest > 0 || years === 0)
        parts.push(tr(rest === 1 ? "drives.oneDay" : "drives.days").arg(rest))
    return parts.join(" ")
}

// Drives count what they've written in 1000s, so this does too
function formatWritten(gigabytes, locale) {
    const value = gigabytes >= 1000 ? Math.round(gigabytes / 100) / 10 : Math.round(gigabytes)
    return value.toLocaleString(locale, "f", Number.isInteger(value) ? 0 : 1) + (gigabytes >= 1000 ? " TB" : " GB")
}

function volumeName(drive) {
    if (!drive)
        return ""
    return drive.name ? drive.letter + ": " + drive.name : drive.letter + ":"
}

function volumeText(drive, tr, locale) {
    return tr("drives.freeOf").arg(formatBytes(drive.free, locale)).arg(formatBytes(drive.total, locale))
}

function stateLabel(state, health, tr) {
    return tr(state === "critical" ? "drives.critical" : state === "warning" ? "drives.warning"
        : health >= 0 ? "drives.healthy" : "drives.unknownHealth")
}

function readings(drive, tr, locale) {
    const list = []
    if (drive.temperature >= 0)
        list.push({ label: tr("weather.temperature"), value: tr("hardware.celsius").arg(drive.temperature) })
    if (drive.health >= 0)
        list.push({ label: tr("drives.life"), value: tr("format.percent").arg(drive.health) })
    if (drive.power_on >= 0)
        list.push({ label: tr("drives.powerOn"), value: formatHours(drive.power_on, tr) })
    if (drive.written >= 0)
        list.push({ label: tr("drives.written"), value: formatWritten(drive.written / 1e9, locale) })
    for (const key of ["read", "write"]) {
        if (drive[key] >= 0)
            list.push({ label: tr("drives." + key), value: tr("hardware.perSecond").arg(formatBytes(drive[key], locale)) })
    }
    return list
}
