// The rules behind the Drives widget: reading LibreHardwareMonitor's data.json, joining it with the disks and
// volumes drives.ps1 prints, judging each against the thresholds, and formatting the numbers.
// Plain JavaScript: QML imports it with `import "drives-logic.js" as Logic`, and Node loads it for the tests.

// Temperatures in °C, the rest in percent. NVMe drives use their own warning and critical temperatures when they
// report them.
var DEFAULT_THRESHOLDS = {
    nvmeWarnTemp: 70, nvmeCritTemp: 80,
    ssdWarnTemp: 60, ssdCritTemp: 70,
    hddWarnTemp: 50, hddCritTemp: 55,
    lifeWarn: 20, lifeCrit: 10,
    spareMargin: 10,
    usedWarn: 90, usedCrit: 95,
}

// LibreHardwareMonitor's sensor names, and what each reading is called here
var SENSORS = {
    "Composite Temperature": "temperature",
    "Temperature": "temperature",
    "Warning Temperature": "warningTemperature",
    "Critical Temperature": "criticalTemperature",
    "Life": "life",
    "Available Spare": "availableSpare",
    "Available Spare Threshold": "spareThreshold",
    "Power On Hours": "powerOnHours",
    "Data Written": "dataWrittenGB",
}

var SENSOR_KEYS = ["temperature", "warningTemperature", "criticalTemperature", "life", "availableSpare",
    "spareThreshold", "powerOnHours", "dataWrittenGB"]

var RANK = { ok: 0, warning: 1, critical: 2 }

function worse(a, b) {
    return RANK[b] > RANK[a] ? b : a
}

// The first number in a value such as "51.0 °C" or "97,0 %"
function numberIn(text) {
    var match = String(text === undefined || text === null ? "" : text).match(/-?\d+(?:[.,]\d+)?/)
    return match ? parseFloat(match[0].replace(",", ".")) : null
}

function parseLhm(root) {
    var drives = []

    // The first sensor of each name counts: on NVMe drives Composite Temperature comes before the others
    function collect(node, drive) {
        var children = node.Children || []
        for (var i = 0; i < children.length; i++) {
            var child = children[i]
            var key = child.SensorId ? SENSORS[child.Text] : undefined
            if (key && drive[key] === undefined) {
                var value = numberIn(child.Value)
                if (value !== null)
                    drive[key] = value
            }
            collect(child, drive)
        }
    }

    function visit(node) {
        var id = /^\/(nvme|ssd|hdd)\/(\d+)$/.exec(node.HardwareId || "")
        if (id) {
            var drive = { kind: id[1], index: Number(id[2]), model: String(node.Text || "").trim() }
            collect(node, drive)
            drives.push(drive)
            return
        }
        var children = node.Children || []
        for (var i = 0; i < children.length; i++)
            visit(children[i])
    }

    if (root && typeof root === "object")
        visit(root)
    return drives
}

function parseWindows(data) {
    return {
        disks: data && Array.isArray(data.disks) ? data.disks : [],
        volumes: data && Array.isArray(data.volumes) ? data.volumes : [],
    }
}

function normalized(model) {
    return String(model || "").trim().toLowerCase().replace(/\s+/g, " ")
}

function sameModel(a, b) {
    var x = normalized(a)
    var y = normalized(b)
    return x !== "" && y !== "" && (x === y || x.indexOf(y) >= 0 || y.indexOf(x) >= 0)
}

function kindOf(disk, match) {
    if (match)
        return match.kind
    if (disk.busType === "NVMe")
        return "nvme"
    if (disk.mediaType === "HDD")
        return "hdd"
    if (disk.mediaType === "SSD")
        return "ssd"
    return "other"
}

function join(windows, lhmDrives) {
    var matches = new Map()
    var used = new Set()
    // Reserve exact pairs before considering any model-only matches.
    windows.disks.forEach(function (disk) {
        var exact = lhmDrives.filter(function (drive) {
            return drive.index === disk.number && sameModel(drive.model, disk.model)
        })
        if (exact.length === 1 && windows.disks.filter(function (other) {
            return other.number === exact[0].index && sameModel(other.model, exact[0].model)
        }).length === 1) {
            matches.set(disk, exact[0])
            used.add(exact[0])
        }
    })
    var disks = windows.disks.map(function (disk) {
        var match = matches.get(disk)
        if (!match) {
            var candidates = lhmDrives.filter(function (drive) {
                return !used.has(drive) && sameModel(drive.model, disk.model)
            })
            if (candidates.length === 1 && windows.disks.filter(function (other) {
                return sameModel(other.model, candidates[0].model)
            }).length === 1)
                match = candidates[0]
        }
        var sensors = {}
        if (match)
            SENSOR_KEYS.forEach(function (key) {
                if (match[key] !== undefined)
                    sensors[key] = match[key]
            })
        var volumes = windows.volumes.filter(function (volume) { return volume.disk === disk.number })
            .sort(function (a, b) { return a.letter < b.letter ? -1 : a.letter > b.letter ? 1 : 0 })
        return {
            number: disk.number, uniqueId: disk.uniqueId, model: disk.model, mediaType: disk.mediaType, busType: disk.busType,
            health: disk.health, size: disk.size, kind: kindOf(disk, match), detailed: Boolean(match),
            sensors: sensors, volumes: volumes,
            system: volumes.some(function (volume) { return String(volume.letter).toUpperCase() === "C" }),
        }
    })
    return disks.sort(function (a, b) {
        return a.system !== b.system ? (a.system ? -1 : 1) : a.number - b.number
    })
}

function withDefaults(thresholds) {
    var result = {}
    for (var key in DEFAULT_THRESHOLDS)
        result[key] = thresholds && typeof thresholds[key] === "number" ? thresholds[key] : DEFAULT_THRESHOLDS[key]
    return result
}

function temperatureLimits(disk, t) {
    var s = disk.sensors
    if (disk.kind === "nvme")
        return {
            warning: s.warningTemperature > 0 ? s.warningTemperature : t.nvmeWarnTemp,
            critical: s.criticalTemperature > 0 ? s.criticalTemperature : t.nvmeCritTemp,
        }
    if (disk.kind === "hdd")
        return { warning: t.hddWarnTemp, critical: t.hddCritTemp }
    return { warning: t.ssdWarnTemp, critical: t.ssdCritTemp }
}

function evaluateDisk(disk, t, tr) {
    var state = "ok"
    var reasons = []
    function flag(level, text) {
        state = worse(state, level)
        reasons.push({ level: level, text: text })
    }
    var s = disk.sensors || {}
    if (disk.health === "Unhealthy")
        flag("critical", tr("drives.unhealthy"))
    else if (disk.health === "Warning")
        flag("warning", tr("drives.windowsWarning"))
    if (typeof s.temperature === "number") {
        var limits = temperatureLimits(disk, t)
        if (s.temperature >= limits.critical)
            flag("critical", tr("drives.temperatureAlert").arg(Math.round(s.temperature)).arg(limits.critical))
        else if (s.temperature >= limits.warning)
            flag("warning", tr("drives.temperatureAlert").arg(Math.round(s.temperature)).arg(limits.warning))
    }
    if (typeof s.life === "number") {
        if (s.life < t.lifeCrit)
            flag("critical", tr("drives.lifeAlert").arg(Math.round(s.life)).arg(t.lifeCrit))
        else if (s.life < t.lifeWarn)
            flag("warning", tr("drives.lifeAlert").arg(Math.round(s.life)).arg(t.lifeWarn))
    }
    if (typeof s.availableSpare === "number" && typeof s.spareThreshold === "number") {
        if (s.availableSpare <= s.spareThreshold)
            flag("critical", tr("drives.spareCritical").arg(s.availableSpare).arg(s.spareThreshold))
        else if (s.availableSpare < s.spareThreshold + t.spareMargin)
            flag("warning", tr("drives.spareWarning").arg(s.availableSpare).arg(s.spareThreshold))
    }
    reasons.sort(function (a, b) { return RANK[b.level] - RANK[a.level] })
    return { state: state, reasons: reasons }
}

function usedPercent(volume) {
    return volume.size > 0 ? Math.round((volume.size - volume.free) / volume.size * 100) : 0
}

function evaluateVolume(volume, t, tr) {
    var used = volume.size > 0 ? (volume.size - volume.free) / volume.size * 100 : 0
    var level = used >= t.usedCrit ? "critical" : used >= t.usedWarn ? "warning" : "ok"
    var reasons = level === "ok" ? [] : [{ level: level, text: tr("drives.volumeAlert").arg(volume.letter).arg(Math.round(used)) }]
    return { state: level, reasons: reasons }
}

function evaluate(disks, thresholds, tr) {
    var t = withDefaults(thresholds)
    var state = "ok"
    var evaluated = disks.map(function (disk) {
        var status = evaluateDisk(disk, t, tr)
        state = worse(state, status.state)
        var volumes = disk.volumes.map(function (volume) {
            var volumeStatus = evaluateVolume(volume, t, tr)
            state = worse(state, volumeStatus.state)
            return Object.assign({}, volume, { status: volumeStatus, usedPercent: usedPercent(volume) })
        })
        return Object.assign({}, disk, { status: status, volumes: volumes })
    })
    return { state: state, disks: evaluated }
}

// The first reason at the report's worst level, for the accessible label
function firstReason(report) {
    if (report.state === "ok")
        return ""
    for (var i = 0; i < report.disks.length; i++) {
        var disk = report.disks[i]
        var all = disk.status.reasons.concat.apply(disk.status.reasons,
            disk.volumes.map(function (volume) { return volume.status.reasons }))
        for (var j = 0; j < all.length; j++)
            if (all[j].level === report.state)
                return all[j].text
    }
    return ""
}

function findVolume(disks, letter) {
    var wanted = String(letter || "").toUpperCase()
    for (var i = 0; i < disks.length; i++)
        for (var j = 0; j < disks[i].volumes.length; j++)
            if (String(disks[i].volumes[j].letter).toUpperCase() === wanted)
                return disks[i].volumes[j]
    return null
}

function barLabel(volume) {
    return volume ? volume.letter + ": " + volume.usedPercent + "%" : ""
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

function describeKind(disk, tr) {
    if (disk.kind === "nvme")
        return "NVMe SSD"
    if (disk.kind === "hdd")
        return disk.busType ? disk.busType + " HDD" : "HDD"
    if (disk.kind === "ssd")
        return disk.busType ? disk.busType + " SSD" : "SSD"
    if (disk.busType === "Unknown" && disk.mediaType === "Unspecified")
        return tr("drives.unknownType")
    return disk.busType === "Unknown" ? disk.mediaType : disk.busType
}

function volumeName(volume) {
    return volume.label ? volume.letter + ": " + volume.label : volume.letter + ":"
}

function volumeText(volume, tr, locale) {
    return tr("drives.freeOf").arg(formatBytes(volume.free, locale)).arg(formatBytes(volume.size, locale))
}

function stateLabel(state, health, tr) {
    return tr(state === "critical" ? "drives.critical" : state === "warning" ? "drives.warning"
        : health === "Healthy" ? "drives.healthy" : "drives.unknownHealth")
}

// The readings a disk card shows, leaving out any the drive doesn't report
function readings(disk, tr, locale) {
    var s = disk.sensors || {}
    var list = []
    if (typeof s.temperature === "number")
        list.push({ label: tr("weather.temperature"), value: tr("hardware.celsius").arg(Math.round(s.temperature)) })
    if (typeof s.life === "number")
        list.push({ label: tr("drives.life"), value: tr("format.percent").arg(Math.round(s.life)) })
    if (typeof s.availableSpare === "number")
        list.push({ label: tr("drives.spare"), value: tr("format.percent").arg(Math.round(s.availableSpare)) })
    if (typeof s.powerOnHours === "number")
        list.push({ label: tr("drives.powerOn"), value: formatHours(s.powerOnHours, tr) })
    if (typeof s.dataWrittenGB === "number")
        list.push({ label: tr("drives.written"), value: formatWritten(s.dataWrittenGB, locale) })
    return list
}

if (typeof module !== "undefined")
    module.exports = {
        DEFAULT_THRESHOLDS, parseLhm, parseWindows, join, evaluate, firstReason, findVolume, barLabel, formatBytes,
        formatHours, formatWritten, describeKind, volumeName, volumeText, stateLabel, readings,
    }
