import QtQuick
import Yasb

QtObject {
    id: integration

    required property bool enabled
    required property string scheme
    property string runningScheme: ""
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
    onSchemeChanged: Qt.callLater(sync)
    Component.onCompleted: sync()

    readonly property Process watcher: Process {
        command: [
            "powershell.exe", "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass",
            "-File", FileStore.resolve(Qt.resolvedUrl("WatchWallpaperColors.ps1").toString()),
            "-RequiredRoles", [...new Set(Object.values(integration.roles))].join(","),
            "-Scheme", integration.runningScheme
        ]
        format: "jsonLines"
        encoding: "utf-8"
        onReceived: result => {
            if (!integration.enabled || integration.runningScheme !== integration.scheme)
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
            if (!integration.enabled)
                return
            if (error === "Stopped" || integration.runningScheme !== integration.scheme)
                Qt.callLater(integration.sync)
            else
                integration.status = "unavailable"
        }
        onFinished: {
            if (integration.enabled && integration.runningScheme !== integration.scheme)
                Qt.callLater(integration.sync)
        }
    }

    function sync() {
        if (watcher.running) {
            if (!enabled || runningScheme !== scheme) {
                if (enabled)
                    status = "loading"
                watcher.kill()
            }
        } else if (enabled) {
            status = "loading"
            runningScheme = scheme
            watcher.run()
        }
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
