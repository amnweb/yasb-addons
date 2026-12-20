import QtQuick
import Yasb

QtObject {
    id: integration

    required property bool enabled
    required property string scheme
    property string runningScheme: ""
    property bool fallback: false
    property bool pending: false
    property var palettes: null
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
            if (value === "changed" && integration.enabled && !integration.fallback) {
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

    readonly property Process generator: Process {
        command: [
            "powershell.exe", "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass",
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
            const light = integration.palette(result.colors, "light")
            const dark = integration.palette(result.colors, "dark")
            if (light && dark) {
                integration.palettes = { light: light, dark: dark }
                integration.status = "ready"
            } else {
                integration.status = "unavailable"
            }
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

    function sync() {
        if (!enabled) {
            startup.stop()
            pending = false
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
        if (!enabled || !pending || generator.running)
            return
        pending = false
        runningScheme = scheme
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
