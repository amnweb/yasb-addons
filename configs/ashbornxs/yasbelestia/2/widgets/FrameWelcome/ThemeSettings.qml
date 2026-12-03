pragma Singleton

import QtQuick
import Yasb

// The theme's settings, picked in the welcome guide and read by the widgets as their defaults, kept in
// %LOCALAPPDATA%\YASB\yasbelestia-settings.json so an update of the theme doesn't reset them. The weather's place is
// kept by YASB's weather service instead.
QtObject {
    readonly property string file: "%LOCALAPPDATA%/YASB/yasbelestia-settings.json"

    // metric or imperial
    property string units: "metric"
    // auto (as Windows shows the time), 24h or 12h
    property string clock: "auto"
    // What the utilities' record toggle drives: nvidia (Alt+F9), obs (OBS Studio) or windows (Xbox Game Bar, Win+Alt+R)
    property string recorder: "nvidia"
    // The password of OBS's WebSocket server, "" when its authentication is off; kept here, out of the theme's files
    property string obsPassword: ""
    // Where the wallpaper picker's pictures come from: auto, folders or wallpaperengine
    property string wallpaperSource: "auto"

    readonly property bool use24Hour: clock === "auto" ? Qt.locale().timeFormat(Locale.ShortFormat).indexOf("H") >= 0
        : clock === "24h"

    function set(key: string, value: var) {
        this[key] = value
        FileStore.write(file, JSON.stringify({ units: units, clock: clock, recorder: recorder,
            obsPassword: obsPassword, wallpaperSource: wallpaperSource }, null, 2))
    }

    Component.onCompleted: {
        let saved = {}
        try {
            saved = JSON.parse(FileStore.read(file) || "{}")
        } catch (e) {
            console.warn("yasbelestia: the settings file could not be read:", e.message)
        }
        for (const key of ["units", "clock", "recorder", "obsPassword", "wallpaperSource"]) {
            if (typeof saved[key] === typeof this[key])
                this[key] = saved[key]
        }
    }
}
