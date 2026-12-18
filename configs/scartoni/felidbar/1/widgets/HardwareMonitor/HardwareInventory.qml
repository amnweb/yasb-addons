pragma Singleton

import QtQuick
import Yasb
import Yasb.Common
import "../Drives/drives-logic.js" as DriveLogic
import "../../themes/ColorSchemes"

QtObject {
    id: inventory

    readonly property string powershell: (Environment.value("SystemRoot") || "C:\\Windows")
        + "\\System32\\WindowsPowerShell\\v1.0\\powershell.exe"
    property var monitors: []
    readonly property var visibleMonitors: monitors.filter(monitor => monitor.visible)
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
    property var diskSnapshot: null
    property string diskSnapshotText: ""
    readonly property var windowsDisks: DriveLogic.parseWindows(diskSnapshot)
    readonly property bool readingDisks: diskReader.running
    readonly property bool diskReadFailed: Boolean(diskReader.error)

    function attach(monitor: Item): void {
        monitors = [...monitors, monitor]
    }

    function detach(monitor: Item): void {
        monitors = monitors.filter(entry => entry !== monitor)
    }

    function diskKey(disk: var): string {
        const disks = windowsDisks.disks
        if (disk.uniqueId && disks.filter(entry => entry.uniqueId === disk.uniqueId).length === 1)
            return JSON.stringify(["id", disk.uniqueId])
        const model = JSON.stringify([disk.model, disk.size, disk.busType])
        const duplicates = disks.filter(entry =>
            entry.model === disk.model && entry.size === disk.size && entry.busType === disk.busType)
        return duplicates.length > 1 ? `${model}:${disk.number}` : model
    }

    function refreshDisks(): void {
        if (!diskReader.running)
            diskReader.run()
    }

    function refreshChoices(): void {
        refreshDisks()
        if (!adapterReader.running)
            adapterReader.run()
    }

    function readCpuName(): void {
        if (!cpuName && !cpuReader.running)
            cpuReader.run()
    }

    readonly property Process diskReader: Process {
        command: [inventory.powershell,
            "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-File",
            FileStore.resolve(Qt.resolvedUrl("../Drives/drives.ps1").toString())]
        format: "json"
        encoding: "utf-8"
        timeout: 30000
        interval: inventory.visibleMonitors.length > 0
            ? Math.min(...inventory.visibleMonitors.map(monitor => monitor.diskPollInterval)) : 60000
        active: inventory.visibleMonitors.length > 0
        onFinished: {
            const text = String(output)
            if (text !== inventory.diskSnapshotText) {
                try {
                    inventory.diskSnapshot = JSON.parse(text)
                    inventory.diskSnapshotText = text
                } catch (error) {
                    console.warn("HardwareMonitor: unreadable output from drives.ps1")
                }
            }
        }
    }

    readonly property Process adapterReader: Process {
        command: [inventory.powershell, "-NoProfile", "-NonInteractive", "-Command",
            "[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false); ConvertTo-Json -Compress -InputObject @(Get-NetAdapter -ErrorAction Stop | Where-Object Status -eq 'Up' | Sort-Object Name | Select-Object -ExpandProperty Name)"]
        format: "json"
        encoding: "utf-8"
        timeout: 10000
        onFinished: {
            try {
                const names = JSON.parse(String(output))
                if (Array.isArray(names))
                    inventory.detectedAdapters = names
            } catch (error) {
                // The traffic monitor and saved choice are still available.
            }
        }
    }

    readonly property Process cpuReader: Process {
        command: [inventory.powershell, "-NoProfile", "-NonInteractive", "-Command",
            "[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false); (Get-CimInstance Win32_Processor -ErrorAction Stop | Select-Object -First 1).Name"]
        encoding: "utf-8"
        timeout: 10000
        onFinished: {
            if (!error)
                inventory.cpuName = String(output).trim()
        }
    }
}
