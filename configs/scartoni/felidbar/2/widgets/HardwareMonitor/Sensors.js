.pragma library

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
