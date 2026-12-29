pragma Singleton

import QtQuick
import Yasb
import Yasb.Common

// YASB reads its own Hotkey elements only when bars load, so SimplyBar registers
// its shortcuts through hotkeys.ps1, which rereads bindings.txt as it changes.
QtObject {
    id: hub

    readonly property DataFolder dataFolder: DataFolder {}
    readonly property string bindingsFile: dataFolder.file("hotkey-bindings.txt")
    property var items: []
    // true while Settings records a shortcut, so the keys reach the recorder
    property bool paused: false
    // action -> true when Windows refused the combination
    property var refused: ({})
    property int restarts: 0

    onPausedChanged: publish()

    function add(item: var): void {
        items = items.concat([item])
        refresh()
    }
    function remove(item: var): void {
        items = items.filter(other => other !== item)
        refresh()
    }
    function refresh(): void {
        debounce.restart()
    }

    function publish(): void {
        const bindings = {}
        if (!paused)
            for (const item of items)
                if (item && item.keys !== "")
                    bindings[item.action] = item.keys
        FileStore.write(bindingsFile, Object.keys(bindings).map(a => a + "=" + bindings[a]).join("\n"))
        if (!helper.running)
            helper.run()
        stable.restart()
    }

    // The copy on the screen with the focused window, else the first one
    function dispatch(action: string, x: int, y: int): void {
        const matches = items.filter(item => item && item.action === action && item.keys !== "")
        const here = matches.find(item => item.Screen.virtualX === x && item.Screen.virtualY === y)
        const target = here ?? matches[0]
        if (target)
            target.activated()
    }

    function handle(line: string): void {
        const part = line.split(" ")
        if (part[0] === "press")
            dispatch(part[1], Number(part[2]), Number(part[3]))
        else if (part[0] === "reset")
            refused = ({})
        else if (part[0] === "refused") {
            const next = Object.assign({}, refused)
            next[part[1]] = true
            refused = next
        }
    }

    // A helper that stays up for a minute earns a fresh set of retries
    property Timer stable: Timer {
        interval: 60000
        onTriggered: if (hub.helper.running) hub.restarts = 0
    }
    property Timer debounce: Timer {
        interval: 40
        onTriggered: hub.publish()
    }
    property Timer revive: Timer {
        interval: 2000
        onTriggered: hub.publish()
    }

    property Process helper: Process {
        command: ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-WindowStyle", "Hidden",
            "-File", FileStore.resolve(Qt.resolvedUrl("hotkeys.ps1")), "-Bindings", hub.bindingsFile]
        format: "lines"
        onReceived: line => hub.handle(line)
        // Retry a few times if it stops, without looping when PowerShell is blocked
        onFailed: if (hub.restarts++ < 3) hub.revive.restart()
        onFinished: if (hub.restarts++ < 3) hub.revive.restart()
    }
}
