pragma Singleton

import QtQml
import Yasb
import Yasb.Common
import "../TopBarConfig.js" as BarConfig

// DataFolder derives its namespace from the directory declaring it.
QtObject {
    readonly property DataFolder folder: DataFolder {}
    readonly property string configOutput: folder.file("config.yaml")
    readonly property bool exportOnly: configOutput !== "config.yaml"
    property bool recoveryReady: false

    function syncLayout(name: string) {
        if (name !== "primary-bar" || !FileStore.exists("manifest.json"))
            return
        const path = file("layout.json")
        const exists = FileStore.exists(path)
        const raw = exists ? FileStore.read(path) : ""
        let manifest, saved
        try {
            manifest = JSON.parse(FileStore.read("manifest.json"))
            saved = exists ? JSON.parse(raw) : null
        } catch (error) {
            console.warn("Felidbar: invalid manifest or layout profile")
            return
        }
        const version = manifest?.version
        if (manifest?.id !== "scartoni.felidbar" || !Number.isSafeInteger(version)
                || (exists && (saved?.schema !== 1 || !Number.isSafeInteger(saved.version) || saved.version > version)))
            return
        const text = FileStore.read("config.yaml")
        let profile = BarConfig.layoutProfile(text, name)
        if (!profile)
            return
        recoveryReady = false
        // The first v1 build shipped a different layout under the same catalog version.
        const previousV1 = version === 1 && saved?.version === 1 && !saved.released
        if (saved && (saved.version < version || saved.pending || previousV1)) {
            // Only replace a pristine installation, never a manually edited YAML.
            const template = FileStore.exists("layouts/defaults.yaml") ? "layouts/defaults.yaml" : "tools/config.yaml.in"
            if (!FileStore.exists(template))
                return
            const pristine = FileStore.read(template).replace(/\r\n/g, "\n")
            if (text.replace(/\r\n/g, "\n") === pristine) {
                const merged = BarConfig.mergeLayout(text, name, saved.profile)
                if (!merged)
                    return
                if (merged !== text) {
                    const output = exportOnly ? file("restored/config.yaml") : configOutput
                    if (FileStore.read("config.yaml") !== text)
                        return
                    if (!(exportOnly && FileStore.exists(output) && FileStore.read(output) === merged)
                            && !FileStore.write(output, merged))
                        return
                    profile = BarConfig.layoutProfile(merged, name)
                    recoveryReady = exportOnly
                }
            }
        }
        const next = JSON.stringify({ schema: 1, version, released: manifest.released, pending: recoveryReady, profile })
        if (next !== raw && !FileStore.write(path, next))
            console.warn("Felidbar: could not save the layout profile")
    }

    function saveConfig(text: string): bool {
        return configOutput !== "" && text !== "" && FileStore.write(configOutput, text)
    }

    function file(relative: string): string {
        return folder.file(relative)
    }
}
