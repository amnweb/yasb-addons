.pragma library

// LHM indices are per vendor, not DXGI indices. Ambiguous systems need the native reader.
function gpuSample(tree) {
    const devices = []
    function visit(node) {
        if (!node || !Array.isArray(node.Children))
            return
        if (/^\/gpu-/i.test(node.HardwareId ?? ""))
            devices.push(node)
        else if (!node.SensorId)
            node.Children.forEach(visit)
    }
    visit(tree)
    const device = devices[0]
    if (devices.length !== 1 || device.HardwareId !== "/gpu-nvidia/0" || typeof device.Text !== "string" || !device.Text)
        return null

    const result = { index: 0, name: device.Text, utilization: -1 }
    for (const group of device.Children) {
        if (!Array.isArray(group?.Children))
            return null
        for (const sensor of group.Children) {
            if (typeof sensor?.Text !== "string")
                return null
            const raw = sensor.RawValue
            const match = /^\s*(\d+(?:[.,]\d+)?)\s*(%|MB|W|°C)\s*$/.exec(sensor.Value)
            if (!match)
                continue
            const value = Number.isFinite(raw) ? raw : Number(match[1].replace(",", "."))
            if (!Number.isFinite(value) || value < 0)
                continue
            const key = sensor.Text
            const unit = match[2]
            if (unit === "%" && key.startsWith("D3D "))
                result.utilization = Math.max(result.utilization, value)
            else if (unit === "MB" && key === "D3D Dedicated Memory Used")
                result.mem_used = Math.round(value * 1048576)
            else if (unit === "MB" && key === "D3D Shared Memory Used")
                result.mem_shared_used = Math.round(value * 1048576)
            else if (unit === "MB" && key === "GPU Memory Total")
                result.mem_total = Math.round(value * 1048576)
            else if (unit === "°C" && key === "GPU Core")
                result.temp = value
            else if (unit === "W" && key === "GPU Package")
                result.power_draw = value
            else if (unit === "%" && key === "GPU Fan 1")
                result.fan_speed = value
        }
    }
    result.mem_free = result.mem_total - result.mem_used
    return result.utilization >= 0 && result.utilization <= 100 && result.mem_total > 0
        && result.mem_used <= result.mem_total && result.mem_shared_used >= 0 && result.temp > 0 && result.power_draw >= 0
        && result.fan_speed >= 0 && result.fan_speed <= 100 ? result : null
}

function cpuTemperature(tree) {
    // Prefer the package sensor or AMD die reading over individual cores.
    const packageNames = ["CPU Package", "Core (Tdie)", "Core (Tctl/Tdie)", "CPU (Tctl/Tdie)"]
    let packageTemp = -Infinity
    let coreTemp = -Infinity

    function visit(node) {
        if (!node)
            return
        if (/^\/(?:amd|intel)cpu\/\d+\/temperature\/\d+$/.test(node.SensorId)) {
            let value = node.RawValue
            if (!Number.isFinite(value)) {
                const match = /^\s*(-?\d+(?:[.,]\d+)?)\s*°([CF])\s*$/.exec(node.Value)
                if (match) {
                    value = Number(match[1].replace(",", "."))
                    if (match[2] === "F")
                        value = (value - 32) / 1.8
                }
            }
            if (Number.isFinite(value)) {
                if (packageNames.includes(node.Text))
                    packageTemp = Math.max(packageTemp, value)
                else if (/^(?:(?:[PE]-)?Core #\d+|Core Max|CPU Cores|CCD\d+ \(Tdie\))$/.test(node.Text))
                    coreTemp = Math.max(coreTemp, value)
            }
        }
        if (Array.isArray(node.Children))
            node.Children.forEach(visit)
    }

    visit(tree)
    return Number.isFinite(packageTemp) ? packageTemp : coreTemp
}
