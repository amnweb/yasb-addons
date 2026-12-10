pragma Singleton

import QtQml
import Yasb

// Holds the setups saved from the popup. Every copy of the widget on every bar shares it,
// so a setup saved on one screen shows on the others at once.
// It lives in its own folder because a qmldir next to the widget would hide the widget from its wrappers.
QtObject {
    // Maps a setup file's path to its setup: { sensors: [{ name, sensorId, precision }], icon }, or null if none is saved
    property var setups: ({})

    // Reads a setup file the first time only. Later calls keep the loaded setup.
    function load(path: string) {
        if (path === "" || path in setups)
            return
        let setup = null
        try {
            setup = JSON.parse(FileStore.read(path) || "null")
        } catch (e) {
            console.warn(`LibreHardwareMonitor: ${path} isn't valid JSON, so the widget's own settings apply`)
        }
        setups = Object.assign({}, setups, { [path]: setup })
    }

    function save(path: string, setup: var): bool {
        if (!FileStore.write(path, JSON.stringify(setup, null, 2)))
            return false
        setups = Object.assign({}, setups, { [path]: setup })
        return true
    }
}
