pragma Singleton

import QtQuick
import "../../components/Preferences" as Preferences
import "../../layouts/scartoni.felidbar" as Addon

QtObject {
    readonly property var standardTiles: ["wifi", "bluetooth", "darkMode", "energy", "focus", "nightLight",
        "projection", "capture", "ethernet"]
    readonly property var extraTiles: ["airplane", "hotspot", "vpn", "nearbySharing",
        "batterySaver", "hdr", "refreshRate", "location", "gameMode",
        "accessibility", "onScreenKeyboard", "clipboard"]
    readonly property var panels: ["audio", "media"]
    readonly property var defaults: [...standardTiles, ...extraTiles, ...panels]
    readonly property int tileLimit: 10
    readonly property int enabledTileCount: cards.filter(card => card.shown && !panels.includes(card.id)).length
    readonly property Preferences.PreferenceFile storage: Preferences.PreferenceFile {
        path: Addon.Storage.file("ControlCenter/control-center-cards.json")
        accepts: saved => Array.isArray(saved) && saved.every(card => typeof card?.id === "string"
            && (card.shown === undefined || typeof card.shown === "boolean"))
    }
    readonly property var cards: normalize(JSON.parse(storage.text || "[]"))
    readonly property bool saveFailed: rejectedSave || storage.failedState !== ""
    property bool rejectedSave: false

    function normalize(saved: var): var {
        const entries = Array.isArray(saved) ? saved : []
        const seen = new Set()
        const result = []
        let tileCount = 0
        for (const entry of entries) {
            if (defaults.includes(entry?.id) && !seen.has(entry.id)) {
                const tile = !panels.includes(entry.id)
                const shown = entry.shown !== false && (!tile || tileCount < tileLimit)
                result.push({ id: entry.id, shown: shown })
                if (tile && shown)
                    tileCount++
                seen.add(entry.id)
            }
        }
        // Put Energy in the former Focus slot without changing saved card preferences.
        if (!seen.has("energy")) {
            const focusIndex = result.findIndex(card => card.id === "focus")
            const darkModeIndex = result.findIndex(card => card.id === "darkMode")
            if (focusIndex >= 0 || darkModeIndex >= 0) {
                const shown = tileCount < tileLimit
                result.splice(focusIndex >= 0 ? focusIndex : darkModeIndex + 1, 0, { id: "energy", shown: shown })
                if (shown)
                    tileCount++
                seen.add("energy")
            }
        }
        for (const id of defaults) {
            if (!seen.has(id)) {
                const tile = !panels.includes(id)
                const shown = !tile || (id !== "focus" && standardTiles.includes(id) && tileCount < tileLimit)
                result.push({ id: id, shown: shown })
                if (tile && shown)
                    tileCount++
            }
        }
        return result.filter(card => !panels.includes(card.id)).concat(result.filter(card => panels.includes(card.id)))
    }

    function save(next: var) {
        rejectedSave = !storage.save(JSON.stringify(next, null, 2))
    }

    function setShown(id: string, shown: bool): bool {
        if (shown && !panels.includes(id) && enabledTileCount >= tileLimit)
            return false
        save(cards.map(card => card.id === id ? { id: id, shown: shown } : card))
        return true
    }

    function canMove(index: int, step: int): bool {
        const other = index + step
        return index >= 0 && index < cards.length && step !== 0 && other >= 0 && other < cards.length
            && panels.includes(cards[index].id) === panels.includes(cards[other].id)
    }

    function move(id: string, step: int) {
        const index = cards.findIndex(card => card.id === id)
        if (!canMove(index, step))
            return
        const next = cards.slice()
        const [card] = next.splice(index, 1)
        next.splice(index + step, 0, card)
        save(next)
    }

    function restore() {
        save(normalize(null))
    }
}
