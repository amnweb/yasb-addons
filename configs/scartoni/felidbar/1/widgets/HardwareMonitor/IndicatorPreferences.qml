pragma Singleton

import QtQuick
import "../../components/Preferences" as Preferences
import "../../layouts/scartoni.felidbar" as Addon

QtObject {
    id: preferences

    readonly property list<string> defaultOrder: ["cpu", "gpu", "ram", "disk", "network"]
    readonly property list<int> intervals: [0, 2000, 5000, 10000, 30000]
    readonly property Preferences.PreferenceFile storage: Preferences.PreferenceFile {
        path: Addon.Storage.file("HardwareMonitor/hardware-monitor-indicators.json")
        accepts: saved => preferences.validOptions(saved)
    }
    readonly property var options: storage.text ? load(JSON.parse(storage.text)) : defaults()
    readonly property var layout: layoutOf(options)
    readonly property bool saveFailed: rejectedSave || storage.failedState !== ""
    property bool rejectedSave: false

    function defaults(legacy = false): var {
        return {
            order: legacy ? ["cpu", "ram", "gpu", "disk", "network"] : Array.from(defaultOrder),
            indicators: { cpu: true, ram: true, gpu: true, disk: legacy, network: false },
            labels: { cpu: true, ram: true, gpu: true, disk: true, network: true },
            verticalLabels: { cpu: false, ram: false, gpu: false, disk: false, network: false },
            groups: { cpu: 0, ram: 0, gpu: 0, disk: 0, network: legacy ? 0 : 1 },
            disk: "", adapter: "", unit: "auto", interval: 0,
            cpuMetric: "usage", gpuMetric: "usage", networkMode: "integrated"
        }
    }

    function validOptions(saved: var): bool {
        if (!saved || typeof saved !== "object" || Array.isArray(saved))
            return false
        const visibility = saved.indicators ?? saved
        return typeof visibility === "object" && !Array.isArray(visibility)
            && defaultOrder.every(key => visibility[key] === undefined || typeof visibility[key] === "boolean")
            && (saved.order === undefined || (Array.isArray(saved.order) && saved.order.every(key => typeof key === "string")))
            && ["disk", "adapter", "unit", "cpuMetric", "gpuMetric", "networkMode"].every(
                key => saved[key] === undefined || typeof saved[key] === "string")
            && (saved.interval === undefined || Number.isFinite(saved.interval))
    }

    function load(saved: var): var {
        // Older profiles may contain only visibility flags.
        const result = defaults(true)
        const visibility = saved.indicators ?? saved
        for (const key of defaultOrder) {
            if (typeof visibility[key] === "boolean")
                result.indicators[key] = visibility[key]
            for (const field of ["labels", "verticalLabels"])
                if (typeof saved[field]?.[key] === "boolean")
                    result[field][key] = saved[field][key]
        }
        if (Array.isArray(saved.order)) {
            const known = saved.order.filter(key => result.order.includes(key))
            result.order = Array.from(new Set([...known, ...result.order]))
        }
        if (typeof saved.disk === "string")
            result.disk = saved.disk
        if (typeof saved.adapter === "string")
            result.adapter = saved.adapter
        if (["auto", "KB", "MB", "bits"].includes(saved.unit))
            result.unit = saved.unit
        if (saved.networkMode === "compact")
            result.networkMode = "compact"
        if (saved.networkMode === "pill")
            result.groups.network = 1
        for (const key of defaultOrder)
            if (Number.isInteger(saved.groups?.[key]) && saved.groups[key] >= 0)
                result.groups[key] = saved.groups[key]
        if (Array.from(intervals).includes(saved.interval))
            result.interval = saved.interval
        if (saved.cpuMetric === "temperature")
            result.cpuMetric = saved.cpuMetric
        if (saved.gpuMetric === "temperature")
            result.gpuMetric = saved.gpuMetric
        return result
    }

    function layoutOf(value: var): var {
        return { order: value.order, indicators: value.indicators, groups: value.groups,
            labels: value.labels, verticalLabels: value.verticalLabels }
    }

    function visibleKeys(layout: var, gpuAvailable: bool): var {
        const keys = layout.order.filter(key => layout.indicators[key] && (key !== "gpu" || gpuAvailable))
        return keys.length ? keys : ["cpu"]
    }

    function toggleLink(layout: var, shown: var, position: int): var {
        const groups = Object.assign({}, layout.groups)
        const left = groups[shown[position - 1]]
        const right = groups[shown[position]]
        let first = position
        let last = position
        while (last + 1 < shown.length && groups[shown[last + 1]] === right)
            ++last
        let next = left
        // Reordering can put the same group on both sides of an isolated indicator.
        if (left === right || groups[shown[last + 1]] === left) {
            const used = Object.values(groups)
            next = 0
            while (used.includes(next))
                ++next
            if (left !== right)
                while (first > 0 && groups[shown[first - 1]] === left)
                    --first
        }
        for (let i = first; i <= last; ++i)
            groups[shown[i]] = next
        return groups
    }

    function change(key: string, value: var) {
        save(Object.assign({}, options, { [key]: value }))
    }

    function save(next: var): bool {
        rejectedSave = !storage.save(JSON.stringify(next, null, 2))
        return !rejectedSave
    }
}
