pragma ComponentBehavior: Bound

import QtQuick
import Yasb

Process {
    property var state: null
    property bool toggling: false
    property bool toggleQueued: false

    function request(toggle: bool) {
        if (running) {
            if (toggle && !toggling)
                toggleQueued = true
            return
        }
        const args = ["powershell.exe", "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass",
            "-File", FileStore.resolve(Qt.resolvedUrl("NightLight.ps1").toString())]
        toggling = toggle
        command = toggle ? [...args, "-Toggle"] : args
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

    format: "json"
    timeout: 5000
    onFinished: complete(data)
    onFailed: complete({ available: false, enabled: false })
}
