pragma Singleton

import QtQuick
import Yasb

// The theme's settings, picked in the welcome guide and read by the widgets as their defaults, and what it remembers,
// all kept in %LOCALAPPDATA%\YASB\yasbelestia.json so an update of the theme doesn't reset them. The weather's place
// is kept by YASB's weather service instead.
QtObject {
    id: settings

    readonly property string file: "%LOCALAPPDATA%/YASB/yasbelestia.json"
    // Earlier versions kept the settings and the small player's pin in files of their own; they move in here
    readonly property string oldSettingsFile: "%LOCALAPPDATA%/YASB/yasbelestia-settings.json"
    readonly property string oldPinFile: "%LOCALAPPDATA%/YASB/yasbelestia-media-pin.txt"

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
    // The folder the picker shows pictures from, "" for your Pictures folder
    property string wallpaperFolder: ""
    // A taskbar under the workspaces
    property bool taskbar: false
    // The icons of the active workspace's windows in its pill, and whether empty workspaces show
    property bool workspaceIcons: true
    property bool hideEmptyWorkspaces: false
    // Windows' virtual desktops as the workspaces while no window manager runs
    property bool virtualDesktops: true
    // What komorebi starts and stops with: whkd, masir, bar
    property var komorebiWith: ["whkd"]
    // The launcher also opens when the pointer rests on the bottom edge's middle
    property bool launcherOnHover: false
    // How long a notification card stays on the right edge, in milliseconds; 0 shows none
    property int toastTimeout: 6000

    // The newest version whose guide or notes were seen, and the guide's page to open after YASB restarted
    property int seenVersion: 0
    property string resume: ""
    // The dashboard's small player stays under the top edge
    property bool mediaPinned: false
    // The theme's global shortcuts, as YASB's Hotkey reads them, such as "alt+shift+u"; "" for none. The guide's
    // settings bring these defaults back
    readonly property var hotkeyDefaults: ({
        launcherHotkey: "alt+space", wallpapersHotkey: "alt+b", sessionHotkey: "alt+shift+u", dashboardHotkey: ""
    })
    property string launcherHotkey: hotkeyDefaults.launcherHotkey
    property string wallpapersHotkey: hotkeyDefaults.wallpapersHotkey
    property string sessionHotkey: hotkeyDefaults.sessionHotkey
    property string dashboardHotkey: hotkeyDefaults.dashboardHotkey

    readonly property list<string> keys: ["units", "clock", "recorder", "obsPassword", "wallpaperSource", "wallpaperFolder", "taskbar",
        "workspaceIcons", "hideEmptyWorkspaces", "virtualDesktops", "komorebiWith", "launcherOnHover", "toastTimeout",
        "seenVersion", "resume", "mediaPinned", "launcherHotkey", "wallpapersHotkey", "sessionHotkey", "dashboardHotkey"]

    readonly property bool use24Hour: clock === "auto" ? Qt.locale().timeFormat(Locale.ShortFormat).indexOf("H") >= 0
        : clock === "24h"

    function set(key: string, value: var) {
        this[key] = value
        const saved = {}
        for (const name of keys)
            saved[name] = this[name]
        FileStore.write(file, JSON.stringify(saved, null, 2))
    }

    function parse(path: string): var {
        try {
            return JSON.parse(FileStore.read(path) || "{}")
        } catch (e) {
            console.warn("yasbelestia: " + path + " could not be read:", e.message)
            return {}
        }
    }

    property Process removeOld: Process {
        command: ["powershell.exe", "-NoProfile", "-NonInteractive", "-Command",
            "Remove-Item -LiteralPath \"$env:LOCALAPPDATA/YASB/yasbelestia-settings.json\", \"$env:LOCALAPPDATA/YASB/yasbelestia-media-pin.txt\" -ErrorAction SilentlyContinue"]
    }

    Component.onCompleted: {
        const moving = FileStore.exists(oldSettingsFile) || FileStore.exists(oldPinFile)
        const saved = Object.assign(moving ? parse(oldSettingsFile) : {}, parse(file))
        if (FileStore.exists(oldPinFile))
            saved.mediaPinned = FileStore.read(oldPinFile).trim() === "true"
        for (const key of keys) {
            if (typeof saved[key] === typeof this[key])
                this[key] = saved[key]
        }
        if (moving) {
            set("resume", resume)
            removeOld.run()
        }
    }
}
