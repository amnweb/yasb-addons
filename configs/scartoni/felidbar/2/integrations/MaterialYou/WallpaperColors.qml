import QtQuick
import Yasb
import "../../layouts/scartoni.felidbar" as Addon

QtObject {
    id: integration

    required property bool enabled
    required property string scheme
    property string runningScheme: ""
    property bool fallback: false
    property bool pending: false
    property string wallpaper: ""
    property string matugen: ""
    readonly property string cacheFile: Addon.Storage.file("wallpaper-colors.json")
    property var palettes: enabled ? cachedPalettes() : null
    property string status: "loading"

    readonly property var roles: ({
        base: "surface", mantle: "surface_container_low", crust: "surface_container_lowest",
        surface0: "surface_container", surface1: "surface_container_high",
        surface2: "surface_container_highest", text: "on_surface", subtext: "on_surface_variant",
        accent: "primary", onAccent: "on_primary", red: "error",
        blue: "secondary", sky: "tertiary", mauve: "primary",
        green: "success", yellow: "warning"
    })

    onEnabledChanged: Qt.callLater(sync)
    onSchemeChanged: if (enabled && runningScheme !== "") Qt.callLater(refresh)
    Component.onCompleted: sync()

    readonly property Timer startup: Timer {
        interval: 10000
        onTriggered: {
            integration.useFallback()
            integration.events.kill()
        }
    }

    readonly property Process events: Process {
        command: [
            FileStore.resolve("%SystemRoot%/System32/cscript.exe"), "//B", "//NoLogo", "//E:JScript",
            FileStore.resolve(Qt.resolvedUrl("WallpaperEvents.js").toString())
        ]
        format: "lines"
        onReceived: value => {
            if (String(value).startsWith("image:") && integration.enabled && !integration.fallback) {
                integration.wallpaper = decodeURIComponent(String(value).slice(6))
                integration.startup.stop()
                integration.refresh()
            }
        }
        onFailed: error => {
            if (error === "Stopped" && !integration.fallback)
                Qt.callLater(integration.sync)
            else
                integration.useFallback()
        }
        onFinished: integration.useFallback()
    }

    function findMatugen(): string {
        const dirs = Environment.value("PATH").split(";").map(entry => entry.trim().replace(/^"|"$/g, ""))
        dirs.push(FileStore.resolve("%USERPROFILE%/.cargo/bin"), FileStore.resolve("%LOCALAPPDATA%/YASB/matugen/bin"))
        for (const dir of dirs) {
            if (/^[a-z]:[\\/]/i.test(dir) && FileStore.exists(dir + "/matugen.exe"))
                return dir + "/matugen.exe"
        }
        return ""
    }

    readonly property Process direct: Process {
        format: "json"
        encoding: "utf-8"
        timeout: 15000
        onFinished: integration.finishDirect(data?.colors)
        onFailed: integration.finishDirect(null)
    }

    function finishDirect(colors: var) {
        if (!enabled)
            return
        if (pending || fallback || runningScheme !== scheme) {
            Qt.callLater(generate)
        } else if (!colors || !accept(colors)) {
            // Preserve the retry for images that Windows is still writing.
            matugen = ""
            generator.run()
        }
    }

    readonly property Process generator: Process {
        command: [
            FileStore.resolve("%SystemRoot%/System32/WindowsPowerShell/v1.0/powershell.exe"), "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass",
            "-File", FileStore.resolve(Qt.resolvedUrl("WatchWallpaperColors.ps1").toString()),
            "-RequiredRoles", [...new Set(Object.values(integration.roles))].join(","),
            "-Scheme", integration.runningScheme
        ].concat(integration.fallback ? [] : ["-Once"])
        format: "jsonLines"
        encoding: "utf-8"
        onReceived: result => {
            if (!integration.enabled || integration.pending || integration.runningScheme !== integration.scheme)
                return
            if (result.status !== "ready") {
                integration.status = result.status
                return
            }
            if (!integration.accept(result.colors))
                integration.status = "unavailable"
        }
        onFailed: error => {
            if (integration.pending)
                Qt.callLater(integration.generate)
            else if (integration.enabled && error !== "Stopped")
                integration.status = "unavailable"
        }
        onFinished: {
            if (integration.pending)
                Qt.callLater(integration.generate)
        }
    }

    function accept(colors: var): bool {
        const light = palette(colors, "light")
        const dark = palette(colors, "dark")
        if (!light || !dark)
            return false
        const next = { light, dark }
        if (JSON.stringify(next) !== JSON.stringify(palettes))
            palettes = next
        if (cacheFile) {
            const text = JSON.stringify({ scheme: runningScheme, palettes: next })
            if (FileStore.read(cacheFile) !== text)
                FileStore.write(cacheFile, text)
        }
        status = "ready"
        return true
    }

    // Use the last verified colors while Matugen inspects the current wallpaper.
    function cachedPalettes(): var {
        if (!cacheFile || !FileStore.exists(cacheFile))
            return null
        try {
            const saved = JSON.parse(FileStore.read(cacheFile))
            if (saved.scheme !== scheme)
                return null
            for (const variant of ["light", "dark"]) {
                const colors = saved.palettes?.[variant]
                if (colors?.key !== "material-you" || !Object.keys(roles).every(key => /^#[0-9a-f]{6}$/i.test(colors[key])))
                    return null
            }
            return saved.palettes
        } catch (_) {
            return null
        }
    }

    function sync() {
        if (!enabled) {
            startup.stop()
            pending = false
            wallpaper = ""
            if (direct.running)
                direct.kill()
            if (events.running)
                events.kill()
            if (generator.running)
                generator.kill()
        } else if (fallback) {
            refresh()
        } else if (!events.running) {
            status = "loading"
            startup.restart()
            events.run()
        }
    }

    function useFallback() {
        if (!enabled || fallback)
            return
        startup.stop()
        fallback = true
        refresh()
    }

    function refresh() {
        if (!enabled)
            return
        status = "loading"
        pending = true
        // Only the compatibility watcher runs indefinitely. Coalesce changes during one-shot generation.
        if (fallback && generator.running)
            generator.kill()
        else
            generate()
    }

    function generate() {
        if (!enabled || !pending || generator.running || direct.running)
            return
        pending = false
        runningScheme = scheme
        if (!fallback && /^[a-z]:[\\/]/i.test(wallpaper) && FileStore.exists(wallpaper)) {
            if (!matugen)
                matugen = findMatugen()
            if (matugen) {
                direct.command = [matugen, "image", wallpaper, "--type", runningScheme,
                    "--config", FileStore.resolve(Qt.resolvedUrl("matugen.toml").toString()),
                    "--json", "hex", "--quiet", "--dry-run"]
                direct.run()
                return
            }
        }
        generator.run()
    }

    function palette(colors: var, variant: string): var {
        const result = { key: "material-you", name: "Material You" }
        for (const key of Object.keys(roles)) {
            const value = colors?.[roles[key]]?.[variant]?.color
            if (!/^#[0-9a-f]{6}$/i.test(value))
                return null
            result[key] = value
        }
        return result
    }
}
