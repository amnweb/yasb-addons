import QtQuick
import Yasb
import Yasb.Bar
import "../FrameWelcome"

// Keeps the theme in the wallpaper's colours, like Caelestia's dynamic scheme: wallpaper-watch.ps1 reports Windows'
// wallpaper as soon as it changes, and this runs matugen/apply.ps1 then; for a Wallpaper Engine wallpaper on the main
// screen, on its project's preview, read from Engine's config.json. The script runs matugen with the scheme and mode picked in the guide's settings (kept by ThemeSettings),
// which writes themes/matugen.qml and recolours tacky-borders.
// It takes no room on the bar.
Item {
    id: sync

    required property BarBase bar
    // On every screen's bar, but only the main screen's runs matugen
    readonly property bool primary: Qt.application.screens.length > 0 && Qt.application.screens[0].name === bar.screenName

    property string script: decodeURIComponent(Qt.resolvedUrl("../../matugen/apply.ps1").toString().replace("file:///", ""))

    property string wallpaper: ""

    // What Wallpaper Engine shows on each screen, from its config.json; FrameWallpapers' `engine` is the same folder
    property string engineConfig: "C:/Program Files (x86)/Steam/steamapps/common/wallpaper_engine/config.json"
    property string engineWallpapers: ""

    function engineShown(): string {
        try {
            const config = JSON.parse(FileStore.read(engineConfig) || "{}")
            for (const key in config) {
                const chosen = config[key]?.general?.wallpaperconfig?.selectedwallpapers
                if (chosen)
                    return JSON.stringify(chosen)
            }
        } catch (error) {}
        return ""
    }

    // The preview picture of the Wallpaper Engine project on the main screen (Monitor0, as FrameWallpapers numbers
    // them), or "" when Engine shows nothing there
    function enginePreview(shown: string): string {
        try {
            const file = JSON.parse(shown || "{}").Monitor0?.file
            if (!file)
                return ""
            const folder = file.substring(0, file.lastIndexOf("/"))
            const project = JSON.parse(FileStore.read(folder + "/project.json") || "{}")
            return folder + "/" + (project.preview || "preview.jpg")
        } catch (error) {}
        return ""
    }

    // The picture matugen runs on; "" for Windows' wallpaper
    property string image: ""

    implicitWidth: 0
    implicitHeight: 0

    // wallpaper-watch.ps1 writes the wallpaper here as soon as it changes, from a process of its own that outlives YASB
    // to give the taskbar back (FrameWelcome's taskbar.ps1); it also keeps the taskbar hidden while that's picked
    readonly property string wallpaperFile: ThemeSettings.dataFolder.file("wallpaper.txt")

    Process {
        id: watch

        command: ["powershell.exe", "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-File",
            decodeURIComponent(Qt.resolvedUrl("wallpaper-watch.ps1").toString().replace("file:///", "")),
            "-Out", sync.wallpaperFile, "-State", ThemeSettings.dataFolder.file("taskbar.json")]
        onFailed: console.warn("The wallpaper watch didn't start:", error)
    }

    // shortcut: reads the file every 2 seconds, as YASB has no file watch; a few bytes, on the main screen's bar only
    Timer {
        interval: 2000
        repeat: true
        running: sync.primary
        triggeredOnStart: true
        onTriggered: {
            const path = FileStore.read(sync.wallpaperFile).trim()
            const shown = sync.engineShown()
            const engineChanged = shown !== sync.engineWallpapers
            if (!engineChanged && (path === "" || path === sync.wallpaper))
                return
            sync.engineWallpapers = shown
            if (path !== "")
                sync.wallpaper = path
            // A Wallpaper Engine wallpaper on the main screen colours from its project's preview, so Engine's "Override
            // wallpaper" can stay off: on, it rewrites Windows' wallpaper every few seconds on some setups, and the
            // desktop flickers. Its picture (when on) comes under a new name each time, even for the same wallpapers,
            // and again after the theme reloads: only a change in what Engine shows recolours, or the two set each
            // other off forever
            // shortcut: Engine's config keeps its wallpapers after it quits from its tray, so their colours stay until
            // the wallpaper changes; check that Engine runs if that bothers anyone
            const preview = sync.enginePreview(shown)
            if (preview !== "" || (/WallpaperEngine/i.test(path) && !engineChanged)) {
                if (preview !== "" && engineChanged) {
                    sync.image = preview
                    generate.run()
                }
                return
            }
            sync.image = ""
            generate.run()
        }
    }

    Component.onCompleted: {
        if (primary)
            watch.run()
    }

    Process {
        id: generate

        command: ["powershell.exe", "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-File", sync.script,
            "-Scheme", ThemeSettings.scheme, "-Mode", ThemeSettings.schemeMode].concat(sync.image ? ["-Image", sync.image] : [])
        onFailed: console.warn("matugen failed:", error)
    }
}
