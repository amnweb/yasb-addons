pragma ComponentBehavior: Bound

import QtQuick
import "../../themes/ColorSchemes"
import "../../components/Preferences" as Preferences
import "../../layouts/scartoni.felidbar" as Addon

QtObject {
    id: reminders

    readonly property Preferences.PreferenceFile preference: Preferences.PreferenceFile {
        path: Addon.Storage.file("Clock/clock-reminders.json")
        accepts: saved => Array.isArray(saved) && saved.every(entry => entry
            && typeof entry.id === "string" && entry.id.trim() !== "" && typeof entry.title === "string"
            && typeof entry.done === "boolean" && typeof entry.time === "string" && reminders.validTime(entry.time)
            && typeof entry.date === "string" && reminders.dateKey(reminders.readDate(entry.date)) === entry.date)
            && new Set(saved.map(entry => entry.id)).size === saved.length
        onSettled: reminders.updateEntries()
    }
    property var entries: []
    property string source: "[]"
    property bool readable: false
    property string error: ""
    readonly property var pendingDays: {
        const days = {}
        for (const entry of entries) {
            if (!entry.done)
                days[entry.date] = true
        }
        return days
    }

    function dateKey(date: date): string {
        return Qt.formatDate(date, "yyyy-MM-dd")
    }

    function readDate(key: string): date {
        return Date.fromLocaleDateString(Qt.locale("C"), key, "yyyy-MM-dd")
    }

    function validTime(time: string): bool {
        return /^(?:[01]\d|2[0-3]):[0-5]\d$/.test(time)
    }

    function load(): bool {
        readable = preference.refresh()
        updateEntries()
        return readable
    }

    function updateEntries() {
        readable = preference.writable
        const raw = preference.text || "[]"
        if (raw !== source) {
            entries = JSON.parse(raw)
            source = raw
        }
        error = preference.failedState !== "" ? ColorSchemes.translate("calendar.couldNotSaveReminders")
            : readable || preference.state === "checking" ? "" : ColorSchemes.translate("calendar.couldNotReadSavedReminders")
    }

    function forDate(key: string): var {
        return entries.filter(entry => entry.date === key).sort((a, b) => a.time.localeCompare(b.time))
    }

    function save(id: string, title: string, date: string, time: string): bool {
        if (id !== "")
            return replace(id, entry => Object.assign({}, entry, { title: title, date: date, time: time }))
        if (!load())
            return false
        const entry = {
            id: Date.now().toString(36) + Math.random().toString(36).slice(2),
            title: title, date: date, time: time, done: false
        }
        return write(entries.concat([entry]))
    }

    function setDone(id: string, done: bool): bool {
        return replace(id, entry => Object.assign({}, entry, { done: done }))
    }

    function remove(id: string): bool {
        return replace(id, () => null)
    }

    function replace(id: string, update: var): bool {
        if (!load())
            return false
        const index = entries.findIndex(entry => entry.id === id)
        if (index < 0) {
            error = ColorSchemes.translate("calendar.thisReminderNoLongerExists")
            return false
        }
        const next = entries.slice()
        const updated = update(next[index])
        if (updated)
            next[index] = updated
        else
            next.splice(index, 1)
        return write(next)
    }

    function write(next: var): bool {
        const raw = JSON.stringify(next, null, 2)
        if (!preference.save(raw)) {
            error = ColorSchemes.translate("calendar.couldNotSaveReminders")
            return false
        }
        entries = next
        source = raw
        return true
    }
}
