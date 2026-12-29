pragma Singleton

import QtQuick
import Yasb
import Yasb.Common
import "../bus"

// NotesTodoStore — persistent storage for Notes & Todo (DataFolder), synced with Clock via ControlBus.syncedTodoEvents.
QtObject {
    id: store

    readonly property DataFolder dataFolder: DataFolder {}

    readonly property string dataFilePath: {
        try {
            return dataFolder.file("notes-todo.json")
        } catch (e) {
            return ""
        }
    }

    property bool loaded: false
    property string activeTab: "notes" // "notes" | "todo"
    property var notes: []
    property var todos: []

    property Timer saveTimer: Timer {
        interval: 200
        onTriggered: store.saveNow()
    }

    Component.onCompleted: load()

    function pad2(n: int): string {
        return n < 10 ? ("0" + String(n)) : String(n)
    }

    function dateToKey(d: var): string {
        return `${d.getFullYear()}-${pad2(d.getMonth() + 1)}-${pad2(d.getDate())}`
    }

    function todayDateKey(): string {
        return dateToKey(new Date())
    }

    function dateKeyOffset(days: int): string {
        const d = new Date()
        d.setDate(d.getDate() + days)
        return dateToKey(d)
    }

    function nextMondayKey(): string {
        const d = new Date()
        const day = d.getDay() // 0 Sun .. 6 Sat
        const delta = ((8 - day) % 7) || 7
        d.setDate(d.getDate() + delta)
        return dateToKey(d)
    }

    function shiftDateKey(key: string, deltaDays: int): string {
        if (!/^\d{4}-\d{2}-\d{2}$/.test(String(key || "")))
            return dateKeyOffset(deltaDays)
        const parts = String(key).split("-").map(Number)
        const d = new Date(parts[0], parts[1] - 1, parts[2])
        d.setDate(d.getDate() + deltaDays)
        return dateToKey(d)
    }

    function normalizeDueDate(raw: string): string {
        const s = String(raw || "").trim()
        if (!s) return ""
        if (s.toLowerCase() === "today") return todayDateKey()
        if (s.toLowerCase() === "tomorrow") return dateKeyOffset(1)
        if (/^\d{4}-\d{2}-\d{2}$/.test(s)) return s
        return s.slice(0, 32)
    }

    function isOverdue(dueKey: string, completed: bool): bool {
        if (completed || !/^\d{4}-\d{2}-\d{2}$/.test(String(dueKey || "")))
            return false
        return dueKey < todayDateKey()
    }

    function formatDueDisplay(dueKey: string): string {
        const s = String(dueKey || "").trim()
        if (!s) return ""
        if (s === todayDateKey()) return qsTr("Today")
        if (s === dateKeyOffset(1)) return qsTr("Tomorrow")
        if (s === dateKeyOffset(-1)) return qsTr("Yesterday")
        if (!/^\d{4}-\d{2}-\d{2}$/.test(s)) return s
        const parts = s.split("-").map(Number)
        const d = new Date(parts[0], parts[1] - 1, parts[2])
        return Qt.formatDate(d, "MMM d")
    }

    function syncCalendarEvents(): void {
        if (!ControlBus.notesTodoSyncCalendar) {
            ControlBus.syncedTodoEvents = []
            return
        }
        const list = todos || []
        const synced = []
        for (let i = 0; i < list.length; i++) {
            const t = list[i]
            if (!t || !/^\d{4}-\d{2}-\d{2}$/.test(String(t.dueDate || "")))
                continue
            synced.push({
                id: "todo-" + String(t.id),
                date: String(t.dueDate),
                title: (t.completed ? "✓ " : "☐ ") + String(t.text || ""),
                description: qsTr("Todo · %1 priority").arg(String(t.priority || "medium")),
                category: "todo",
                source: "todo"
            })
        }
        ControlBus.syncedTodoEvents = synced
    }

    property bool saveBlocked: false

    readonly property int maxNotes: 500
    readonly property int maxTodos: 200
    readonly property bool notesFull: (notes || []).length >= maxNotes
    readonly property bool todosFull: (todos || []).length >= maxTodos

    function scheduleSave(): void {
        if (loaded)
            saveTimer.restart()
    }

    function saveNow(): void {
        if (dataFilePath === "" || saveBlocked)
            return
        try {
            const payload = JSON.stringify({
                version: 2,
                activeTab: activeTab,
                notes: notes,
                todos: todos
            }, null, 2)
            FileStore.write(dataFilePath, payload)
        } catch (e) {
            console.warn("NotesTodoStore: failed to save notes-todo.json:", e)
        }
    }

    function load(): void {
        if (dataFilePath === "") {
            loaded = true
            syncCalendarEvents()
            return
        }
        let raw
        try {
            raw = FileStore.read(dataFilePath)
            if (!raw || String(raw).trim().length === 0) {
                loaded = true
                syncCalendarEvents()
                return
            }
            const parsed = JSON.parse(String(raw))
            if (parsed.activeTab === "notes" || parsed.activeTab === "todo")
                activeTab = parsed.activeTab
            if (Array.isArray(parsed.notes)) {
                notes = parsed.notes
                    .filter(n => n && typeof n === "object" && typeof n.id === "string")
                    .slice(0, maxNotes)
                    .map(n => ({
                        id: String(n.id),
                        title: String(n.title || "").slice(0, 120),
                        body: String(n.body || "").slice(0, 4000),
                        colorTag: ["default", "accent", "amber", "green", "rose"].includes(n.colorTag) ? n.colorTag : "default",
                        pinned: n.pinned === true,
                        createdAt: Number(n.createdAt) || Date.now(),
                        updatedAt: Number(n.updatedAt) || Date.now()
                    }))
            }
            if (Array.isArray(parsed.todos)) {
                todos = parsed.todos
                    .filter(t => t && typeof t === "object" && typeof t.id === "string")
                    .slice(0, 300)
                    .map(t => ({
                        id: String(t.id),
                        text: String(t.text || "").slice(0, 240),
                        completed: t.completed === true,
                        priority: ["high", "medium", "low"].includes(t.priority) ? t.priority : "medium",
                        dueDate: normalizeDueDate(String(t.dueDate || "")),
                        createdAt: Number(t.createdAt) || Date.now(),
                        completedAt: Number(t.completedAt) || 0
                    }))
            }
            loaded = true
            syncCalendarEvents()
        } catch (e) {
            console.warn("NotesTodoStore: failed to parse notes-todo.json:", e)
            try {
                if (raw === undefined)
                    throw new Error("file could not be read")
                FileStore.write(dataFilePath + ".corrupt-" + Date.now() + ".bak", String(raw))
            } catch (backupError) {
                saveBlocked = true
                console.warn("NotesTodoStore: backup failed, saving is off:", backupError)
            }
            loaded = true
            syncCalendarEvents()
        }
    }

    function setActiveTab(tab: string): void {
        if (tab !== "notes" && tab !== "todo")
            return
        if (activeTab !== tab) {
            activeTab = tab
            scheduleSave()
        }
    }

    // Notes CRUD
    function sortedNotes(list: var): var {
        return list.slice().sort((a, b) => {
            if (a.pinned !== b.pinned)
                return a.pinned ? -1 : 1
            return (b.updatedAt || 0) - (a.updatedAt || 0)
        })
    }

    function addNote(title: string, body: string, colorTag: string): string {
        if (notesFull)
            return ""
        const cleanTitle = String(title || "").trim()
        const cleanBody = String(body || "").trim()
        if (!cleanTitle && !cleanBody)
            return ""
        const now = Date.now()
        const id = "note-" + String(now) + "-" + String(Math.floor(Math.random() * 10000))
        const tag = ["default", "accent", "amber", "green", "rose"].includes(colorTag) ? colorTag : "default"
        const next = notes.slice()
        next.unshift({
            id: id,
            title: (cleanTitle || qsTr("Untitled note")).slice(0, 120),
            body: cleanBody.slice(0, 4000),
            colorTag: tag,
            pinned: false,
            createdAt: now,
            updatedAt: now
        })
        notes = sortedNotes(next)
        scheduleSave()
        return id
    }

    function updateNote(id: string, title: string, body: string, colorTag: string): void {
        const cleanTitle = String(title || "").trim()
        const cleanBody = String(body || "").trim()
        if (!cleanTitle && !cleanBody)
            return
        const tag = ["default", "accent", "amber", "green", "rose"].includes(colorTag) ? colorTag : "default"
        const now = Date.now()
        let changed = false
        const next = notes.map(n => {
            if (n.id !== id)
                return n
            changed = true
            return {
                id: n.id,
                title: (cleanTitle || qsTr("Untitled note")).slice(0, 120),
                body: cleanBody.slice(0, 4000),
                colorTag: tag,
                pinned: n.pinned === true,
                createdAt: n.createdAt || now,
                updatedAt: now
            }
        })
        if (changed) {
            notes = sortedNotes(next)
            scheduleSave()
        }
    }

    function toggleNotePin(id: string): void {
        let changed = false
        const next = notes.map(n => {
            if (n.id !== id)
                return n
            changed = true
            return {
                id: n.id,
                title: n.title,
                body: n.body,
                colorTag: n.colorTag,
                pinned: !n.pinned,
                createdAt: n.createdAt,
                updatedAt: n.updatedAt
            }
        })
        if (changed) {
            notes = sortedNotes(next)
            scheduleSave()
        }
    }

    function deleteNote(id: string): void {
        const next = notes.filter(n => n.id !== id)
        if (next.length !== notes.length) {
            notes = next
            scheduleSave()
        }
    }

    // Todo CRUD
    function priorityWeight(p: string): int {
        if (p === "high") return 0
        if (p === "medium") return 1
        return 2
    }

    function sortedTodos(list: var): var {
        return list.slice().sort((a, b) => {
            if (a.completed !== b.completed)
                return a.completed ? 1 : -1
            const pa = priorityWeight(a.priority)
            const pb = priorityWeight(b.priority)
            if (pa !== pb)
                return pa - pb
            const da = String(a.dueDate || "")
            const db = String(b.dueDate || "")
            if (da !== db) {
                if (!da) return 1
                if (!db) return -1
                return da.localeCompare(db)
            }
            return (b.createdAt || 0) - (a.createdAt || 0)
        })
    }

    function addTodo(text: string, priority: string, dueDate: string): string {
        if (todosFull)
            return ""
        const cleanText = String(text || "").trim()
        if (!cleanText)
            return ""
        const now = Date.now()
        const id = "todo-" + String(now) + "-" + String(Math.floor(Math.random() * 10000))
        const prio = ["high", "medium", "low"].includes(priority) ? priority : "medium"
        const next = todos.slice()
        next.unshift({
            id: id,
            text: cleanText.slice(0, 240),
            completed: false,
            priority: prio,
            dueDate: normalizeDueDate(dueDate),
            createdAt: now,
            completedAt: 0
        })
        todos = sortedTodos(next)
        syncCalendarEvents()
        scheduleSave()
        return id
    }

    function updateTodo(id: string, text: string, priority: string, dueDate: string): void {
        const cleanText = String(text || "").trim()
        if (!cleanText)
            return
        const prio = ["high", "medium", "low"].includes(priority) ? priority : "medium"
        let changed = false
        const next = todos.map(t => {
            if (t.id !== id)
                return t
            changed = true
            return {
                id: t.id,
                text: cleanText.slice(0, 240),
                completed: t.completed === true,
                priority: prio,
                dueDate: normalizeDueDate(dueDate),
                createdAt: t.createdAt,
                completedAt: t.completedAt || 0
            }
        })
        if (changed) {
            todos = sortedTodos(next)
            syncCalendarEvents()
            scheduleSave()
        }
    }

    function toggleTodo(id: string): void {
        const now = Date.now()
        let changed = false
        const next = todos.map(t => {
            if (t.id !== id)
                return t
            changed = true
            const done = !t.completed
            return {
                id: t.id,
                text: t.text,
                completed: done,
                priority: t.priority,
                dueDate: t.dueDate,
                createdAt: t.createdAt,
                completedAt: done ? now : 0
            }
        })
        if (changed) {
            todos = sortedTodos(next)
            syncCalendarEvents()
            scheduleSave()
        }
    }

    function deleteTodo(id: string): void {
        const next = todos.filter(t => t.id !== id)
        if (next.length !== todos.length) {
            todos = next
            syncCalendarEvents()
            scheduleSave()
        }
    }

    function clearCompletedTodos(): void {
        const next = todos.filter(t => !t.completed)
        if (next.length !== todos.length) {
            todos = next
            syncCalendarEvents()
            scheduleSave()
        }
    }
}
