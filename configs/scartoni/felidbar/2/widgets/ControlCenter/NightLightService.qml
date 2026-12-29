pragma ComponentBehavior: Bound

import QtQuick
import Yasb

Process {
    property var state: null
    property bool toggling: false
    property bool toggleQueued: false
    readonly property string system32: (Environment.value("SystemRoot") || "C:\\Windows") + "\\System32\\"

    function readState(text: string): var {
        // Match the same two Windows layouts as NightLight.ps1. Writes always revalidate there.
        const hex = /\bREG_BINARY\s+([0-9A-F]+)\s*$/i.exec(text)?.[1]?.toUpperCase() ?? ""
        const body = /^434201000A0201002A06(?:[89A-F][0-9A-F]){4}[0-7][0-9A-F]2A2B0E(.*)$/.exec(hex)?.[1] ?? ""
        const enabled = hex.length === 86 && body.startsWith("15434201001000D00A02C614")
        const disabled = hex.length === 82 && body.startsWith("1343420100D00A02C614")
        return { available: enabled || disabled, enabled }
    }

    function request(toggle: bool) {
        if (running) {
            if (toggle && !toggling)
                toggleQueued = true
            return
        }
        const age = Date.now() - lastRun
        if (!toggle && !error && typeof state?.enabled === "boolean" && typeof state?.available === "boolean"
                && age >= 0 && age < 3000)
            return
        toggling = toggle
        command = toggle
            ? [system32 + "WindowsPowerShell\\v1.0\\powershell.exe", "-NoProfile", "-NonInteractive",
                "-ExecutionPolicy", "Bypass", "-File", FileStore.resolve(Qt.resolvedUrl("NightLight.ps1").toString()), "-Toggle"]
            : [system32 + "reg.exe", "query", "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\CloudStore\\Store\\DefaultAccount\\Current\\default$windows.data.bluelightreduction.bluelightreductionstate\\windows.data.bluelightreduction.bluelightreductionstate", "/v", "Data"]
        run()
    }

    function complete(result: var) {
        state = result
        toggling = false
        if (toggleQueued) {
            toggleQueued = false
            Qt.callLater(() => request(true))
        }
    }

    format: toggling ? "json" : "text"
    timeout: 5000
    onFinished: complete(toggling ? data : readState(output))
    onFailed: complete({ available: false, enabled: false })
}
