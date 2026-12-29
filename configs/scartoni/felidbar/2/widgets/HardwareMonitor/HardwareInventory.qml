pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Yasb
import "../../themes/ColorSchemes"

QtObject {
    id: inventory

    readonly property string system32: (Environment.value("SystemRoot") || "C:\\Windows") + "\\System32\\"
    readonly property string powershell: system32 + "WindowsPowerShell\\v1.0\\powershell.exe"
    readonly property string queryScript: FileStore.resolve(Qt.resolvedUrl("Drives/HardwareQuery.js").toString())

    // WSH may be disabled by policy. Retry only the failed query and remember the choice for this session.
    component InventoryQuery: Process {
        required property var preferred
        required property var fallback
        property bool compatibility: false
        command: compatibility ? fallback : preferred
        function retry(): bool {
            if (compatibility)
                return false
            compatibility = true
            Qt.callLater(run)
            return true
        }
    }

    property var monitors: []
    readonly property var diskMonitors: monitors.filter(monitor => monitor.watchDisks)
    readonly property bool gpuAvailable: monitors.some(monitor => monitor.gpuAvailable)
    readonly property var adapterNames: {
        const names = new Set(detectedAdapters)
        for (const monitor of monitors) {
            for (const name of monitor.networkInterfaces)
                names.add(name)
        }
        return Array.from(names)
    }
    readonly property var indicatorTitles: ({
        cpu: ColorSchemes.translate("cpu.cpu"), ram: "RAM", gpu: "GPU",
        disk: ColorSchemes.translate("drives.title"), network: ColorSchemes.translate("hardware.network")
    })
    property var detectedAdapters: []
    property string cpuName: ""
    readonly property string systemLetter: (Environment.value("SystemDrive") || "C:")[0].toUpperCase()
    property int driveEditors: 0
    readonly property var reader: diskLoader.item
    readonly property var drives: reader?.drives ?? []
    readonly property bool readingDisks: diskLoader.active && !reader?.received
    readonly property Loader diskLoader: Loader {
        active: inventory.driveEditors > 0 || inventory.diskMonitors.length > 0
        sourceComponent: DiskMonitor {
            property bool received: false
            updateInterval: inventory.diskMonitors.length
                ? Math.min(...inventory.diskMonitors.map(monitor => monitor.diskPollInterval)) : 60000
            onDrivesChanged: received = true
        }
    }
    property double adaptersUpdatedAt: 0

    function attach(monitor: Item): void {
        monitors = [...monitors, monitor]
    }

    function detach(monitor: Item): void {
        monitors = monitors.filter(entry => entry !== monitor)
    }

    function refreshChoices(): void {
        const now = Date.now()
        const maxAge = 10000
        if (!adapterReader.running && (now < adaptersUpdatedAt || now - adaptersUpdatedAt >= maxAge))
            adapterReader.run()
    }

    function readCpuName(): void {
        if (!cpuName && !cpuReader.running)
            cpuReader.run()
    }

    readonly property InventoryQuery adapterReader: InventoryQuery {
        preferred: [inventory.system32 + "cscript.exe", "//B", "//NoLogo", inventory.queryScript]
        fallback: [inventory.powershell, "-NoProfile", "-NonInteractive", "-Command",
            "[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false); ConvertTo-Json -Compress -InputObject @(Get-NetAdapter -ErrorAction Stop | Where-Object Status -eq 'Up' | Sort-Object Name | Select-Object -ExpandProperty Name)"]
        format: "json"
        encoding: "utf-8"
        timeout: 10000
        onFailed: {
            inventory.adaptersUpdatedAt = 0
            retry()
        }
        onFinished: {
            const names = JSON.parse(output)
            if (Array.isArray(names) && names.every(name => typeof name === "string")) {
                inventory.detectedAdapters = names
                inventory.adaptersUpdatedAt = Date.now()
            } else {
                inventory.adaptersUpdatedAt = 0
                retry()
            }
        }
    }

    readonly property InventoryQuery cpuReader: InventoryQuery {
        preferred: [inventory.system32 + "reg.exe", "query", "HKLM\\HARDWARE\\DESCRIPTION\\System\\CentralProcessor\\0", "/v", "ProcessorNameString"]
        fallback: [inventory.powershell, "-NoProfile", "-NonInteractive", "-Command",
            "[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false); (Get-CimInstance Win32_Processor -ErrorAction Stop | Select-Object -First 1).Name"]
        encoding: compatibility ? "utf-8" : ""
        timeout: 10000
        onFailed: retry()
        onFinished: {
            const name = compatibility ? String(output).trim()
                : /\bREG_SZ\s+(.+)$/.exec(String(output).trim())?.[1]?.trim()
            if (name)
                inventory.cpuName = name
            else
                retry()
        }
    }
}
