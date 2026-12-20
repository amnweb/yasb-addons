pragma Singleton

// Notes shared by every Notes widget on every bar, saved as JSON.
import QtQuick
import "../../components"

QtObject {
    id: store


    // Rows are pinned first, then newest first. colorKey is empty for the default card color.
    readonly property ListModel notes: ListModel {}
    readonly property int count: notes.count
    readonly property int pinnedCount: _pinnedCount
    readonly property string filePath: persistence.path
    readonly property string error: persistence.error
    readonly property string status: persistence.status
    readonly property bool listMode: persistence.listMode
    signal saved()

    property int _pinnedCount: 0
    property var _document: ({ version: 1 })
    property var _records: new Map()

    readonly property StorePersistence _persistence: StorePersistence {
        id: persistence
        kind: "notes"
        listMode: false
        serialize: () => store._serialize()
        load: (raw, validateOnly) => store._load(raw, validateOnly ?? false)
        onSaved: store.saved()
    }

    function setListMode(useList: bool) {
        persistence.setView(useList)
    }

    // Uses the file at path, "" for the default
    function use(path: string) {
        persistence.use(path)
    }

    function retry() {
        persistence.retry()
    }

    function indexOf(uid: string): int {
        for (let i = 0; i < notes.count; i++) {
            if (notes.get(i).uid === uid)
                return i
        }
        return -1
    }

    function note(uid: string): var {
        const i = indexOf(uid)
        if (i < 0)
            return null
        const row = notes.get(i)
        return { uid: row.uid, text: row.text, created: row.created, updated: row.updated,
            pinned: row.pinned, colorKey: row.colorKey }
    }

    // New notes go above the unpinned ones
    function add(text: string): string {
        const now = Date.now()
        const uid = now.toString(36) + Math.random().toString(36).slice(2, 8)
        notes.insert(_pinnedCount, { uid: uid, text: text, created: now, updated: now, pinned: false, colorKey: "" })
        _changed()
        return uid
    }

    function update(uid: string, text: string) {
        const i = indexOf(uid)
        if (i < 0 || notes.get(i).text === text)
            return
        notes.setProperty(i, "text", text)
        notes.setProperty(i, "updated", Date.now())
        _changed()
    }

    function remove(uid: string) {
        const i = indexOf(uid)
        if (i < 0)
            return
        if (notes.get(i).pinned)
            _pinnedCount--
        notes.remove(i)
        _records.delete(uid)
        _changed()
    }

    function setColor(uid: string, colorKey: string) {
        const i = indexOf(uid)
        if (i < 0 || notes.get(i).colorKey === colorKey)
            return
        notes.setProperty(i, "colorKey", colorKey)
        _changed()
    }

    // Pinned notes move to the top, unpinned ones back below the pinned
    function togglePin(uid: string) {
        const i = indexOf(uid)
        if (i < 0)
            return
        const pinned = !notes.get(i).pinned
        notes.setProperty(i, "pinned", pinned)
        if (pinned) {
            notes.move(i, 0, 1)
            _pinnedCount++
        } else {
            _pinnedCount--
            notes.move(i, _pinnedCount, 1)
        }
        _changed()
    }

    function save(): bool {
        return persistence.save()
    }

    function _serialize(): string {
        const list = []
        for (let i = 0; i < notes.count; i++) {
            const row = notes.get(i)
            const note = Object.assign(Object.create(null), _records.get(row.uid), {
                uid: row.uid, text: row.text, created: row.created, updated: row.updated, pinned: row.pinned
            })
            if (row.colorKey !== "")
                note.colorKey = row.colorKey
            else if (typeof note.colorKey === "string" && note.colorKey !== "")
                delete note.colorKey
            list.push(note)
        }
        return JSON.stringify(Object.assign(Object.create(null), _document, { notes: list }), null, 2)
    }

    // A file that can't be read is never written over
    function _load(raw: string, validateOnly: bool): bool {
        let document
        try {
            document = JSON.parse(raw)
        } catch (e) {
            return false
        }
        const list = document?.notes
        if (!Array.isArray(list) || !list.every(note => note && typeof note.uid === "string" && note.uid &&
            typeof note.text === "string" && (note.created === undefined || Number.isFinite(note.created)) &&
            (note.updated === undefined || Number.isFinite(note.updated)) &&
            (note.pinned === undefined || typeof note.pinned === "boolean")) ||
            new Set(list.map(note => note.uid)).size !== list.length)
            return false
        if (validateOnly)
            return true
        _records = new Map(list.map(note => [note.uid, note]))
        delete document.notes
        _document = document
        notes.clear()
        const rows = list.map(note => ({
            uid: note.uid, text: note.text, created: note.created ?? 0, updated: note.updated ?? note.created ?? 0,
            pinned: note.pinned === true, colorKey: typeof note.colorKey === "string" ? note.colorKey : ""
        }))
        const pinned = rows.filter(row => row.pinned)
        notes.append(pinned.concat(rows.filter(row => !row.pinned)))
        _pinnedCount = pinned.length
        return true
    }

    function _changed() {
        persistence.changed()
    }
}
