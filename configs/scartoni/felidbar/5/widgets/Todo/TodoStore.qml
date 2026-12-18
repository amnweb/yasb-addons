pragma Singleton

// Tasks shared by every Todo widget on every bar, saved as JSON with FileStore.
import QtQuick
import Yasb
import "../../components"
import "../../themes/ColorSchemes"

QtObject {
    id: store

    readonly property var groups: ["overdue", "today", "upcoming", "none"]

    // Pinned open tasks come first. Open tasks are then grouped by due date, priority (high first), and newest;
    // completed tasks stay in the order they were completed.
    readonly property ListModel openTasks: ListModel {}
    readonly property ListModel doneTasks: ListModel {}
    readonly property int openCount: openTasks.count
    readonly property int doneCount: doneTasks.count
    readonly property int count: openTasks.count + doneTasks.count
    readonly property int overdueCount: _overdueCount
    readonly property string today: _today
    readonly property string tomorrow: _dayAfter(_today, 1)
    readonly property string yesterday: _dayAfter(_today, -1)
    readonly property string filePath: persistence.path
    readonly property string error: persistence.error
    readonly property string status: persistence.status
    readonly property bool listMode: persistence.listMode
    signal saved()
    // Set by the widget: a toast once a day for tasks due today or tomorrow
    property bool reminders: true

    property int _overdueCount: 0
    property string _today: dateKey(new Date())
    property var _document: ({ version: 1 })
    property var _records: new Map()

    readonly property StorePersistence _persistence: StorePersistence {
        id: persistence
        kind: "todo"
        listMode: true
        serialize: () => store._serialize()
        load: (raw, validateOnly) => store._load(raw, validateOnly ?? false)
        onSaved: store.saved()
        onActivated: store._tick()
    }

    readonly property Timer _clock: Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: store._tick()
    }

    function dateKey(date: date): string {
        return Qt.formatDate(date, "yyyy-MM-dd")
    }

    function toDate(key: string): date {
        const [y, m, d] = key.split("-").map(Number)
        return new Date(y, m - 1, d)
    }

    // "overdue", "today", "upcoming" or "none"
    function groupOf(due: string): string {
        if (due === "")
            return "none"
        return due < _today ? "overdue" : due === _today ? "today" : "upcoming"
    }

    // Uses the file at path, "" for the default
    function use(path: string) {
        persistence.use(path)
    }

    function retry() {
        persistence.retry()
    }

    // The task as a plain object, with done, or null
    function task(uid: string): var {
        const [model, i] = _find(uid)
        if (i < 0)
            return null
        const t = model.get(i)
        return { uid: t.uid, text: t.text, due: t.due, priority: t.priority, created: t.created, reminded: t.reminded,
            group: t.group, pinned: t.pinned, done: model === doneTasks }
    }

    function add(text: string): string {
        const uid = Date.now().toString(36) + Math.random().toString(36).slice(2, 8)
        // No reminder for a date set today
        _insertOpen({ uid: uid, text: text, due: "", priority: 0, created: Date.now(), reminded: _today }, false)
        _changed()
        return uid
    }

    function setText(uid: string, text: string) {
        _set(uid, "text", text)
    }

    function setListMode(useList: bool) {
        persistence.setView(useList)
    }

    function togglePin(uid: string) {
        const [model, i] = _find(uid)
        if (i < 0 || model !== openTasks)
            return
        const task = model.get(i)
        const pinned = !task.pinned
        model.set(i, { pinned: pinned, section: pinned ? "pinned" : task.group })
        model.move(i, _openIndex(model.get(i), false, i), 1)
        _changed()
    }

    function setPriority(uid: string, priority: int) {
        const [model, i] = _find(uid)
        if (i < 0 || model.get(i).priority === priority)
            return
        model.setProperty(i, "priority", priority)
        if (model === openTasks)
            openTasks.move(i, _openIndex(openTasks.get(i), false, i), 1)
        _changed()
    }

    function setDue(uid: string, due: string) {
        const t = task(uid)
        if (t === null || t.due === due)
            return
        t.due = due
        t.reminded = _today
        const [model, i] = _find(uid)
        model.setProperty(i, "due", due)
        model.setProperty(i, "reminded", _today)
        if (!t.done) {
            const group = groupOf(due)
            openTasks.set(i, { group: group, section: t.pinned ? "pinned" : group })
            // Moved, not removed and added, so the row stays the same item
            openTasks.move(i, _openIndex(openTasks.get(i), false, i), 1)
        }
        _changed()
    }

    // Done tasks go to the end of the completed ones; reopened ones to the top of their priority in the group
    function setDone(uid: string, done: bool) {
        const t = task(uid)
        if (t === null || t.done === done)
            return
        if (done) {
            openTasks.remove(_find(uid)[1])
            t.group = "done"
            t.section = "done"
            delete t.done
            doneTasks.append(t)
        } else {
            doneTasks.remove(_find(uid)[1])
            _insertOpen(t, true)
        }
        _changed()
    }

    function remove(uid: string) {
        const [model, i] = _find(uid)
        if (i < 0)
            return
        model.remove(i)
        _records.delete(uid)
        _changed()
    }

    function clearDone() {
        if (!doneTasks.count)
            return
        for (let i = 0; i < doneTasks.count; i++)
            _records.delete(doneTasks.get(i).uid)
        doneTasks.clear()
        _changed()
    }

    function save(): bool {
        return persistence.save()
    }

    function _serialize(): string {
        const list = []
        for (const [model, done] of [[openTasks, false], [doneTasks, true]]) {
            for (let i = 0; i < model.count; i++) {
                const t = model.get(i)
                const task = Object.assign(Object.create(null), _records.get(t.uid), {
                    uid: t.uid, text: t.text, done: done, due: t.due, priority: t.priority,
                    created: t.created, reminded: t.reminded
                })
                if (t.pinned)
                    task.pinned = true
                else if (task.pinned !== undefined)
                    task.pinned = false
                list.push(task)
            }
        }
        return JSON.stringify(Object.assign(Object.create(null), _document, { tasks: list }), null, 2)
    }

    // Returns [model, index], index -1 when no task has uid
    function _find(uid: string): list<var> {
        for (const model of [openTasks, doneTasks]) {
            for (let i = 0; i < model.count; i++) {
                if (model.get(i).uid === uid)
                    return [model, i]
            }
        }
        return [openTasks, -1]
    }

    function _set(uid: string, role: string, value: var) {
        const [model, i] = _find(uid)
        if (i < 0 || model.get(i)[role] === value)
            return
        model.setProperty(i, role, value)
        _changed()
    }

    function _groupRank(row: var): int {
        return (row.pinned ? 0 : groups.length) + groups.indexOf(row.group)
    }

    // Keep pinned and due-date groups together; high priority precedes low and unmarked tasks.
    // Within the same priority, newest tasks come first (or the reopened task when top is true).
    function _openIndex(row: var, top: bool, self: int): int {
        const rank = _groupRank(row)
        let place = 0
        for (let i = 0; i < openTasks.count; i++) {
            if (i === self)
                continue
            const other = openTasks.get(i)
            const otherRank = _groupRank(other)
            if (otherRank > rank || (otherRank === rank &&
                    (other.priority < row.priority || (other.priority === row.priority &&
                        (top || other.created < row.created)))))
                break
            place++
        }
        return place
    }

    function _insertOpen(t: var, top: bool) {
        const group = groupOf(t.due)
        const row = { uid: t.uid, text: t.text, due: t.due, priority: t.priority, created: t.created,
            reminded: t.reminded, group: group, pinned: t.pinned === true, section: t.pinned === true ? "pinned" : group }
        openTasks.insert(_openIndex(row, top, -1), row)
    }

    // A file that can't be read is never written over
    function _load(raw: string, validateOnly: bool): bool {
        let document
        try {
            document = JSON.parse(raw)
        } catch (e) {
            return false
        }
        const list = document?.tasks
        if (!Array.isArray(list) || !list.every(task => task && typeof task.uid === "string" && task.uid &&
            typeof task.text === "string" && (task.due === undefined || typeof task.due === "string") &&
            (task.reminded === undefined || typeof task.reminded === "string") &&
            (task.created === undefined || Number.isFinite(task.created)) &&
            (task.priority === undefined || Number.isFinite(task.priority)) &&
            (task.done === undefined || typeof task.done === "boolean") &&
            (task.pinned === undefined || typeof task.pinned === "boolean")) ||
            new Set(list.map(task => task.uid)).size !== list.length)
            return false
        if (validateOnly)
            return true
        _records = new Map(list.map(task => [task.uid, task]))
        delete document.tasks
        _document = document
        openTasks.clear()
        doneTasks.clear()
        for (const task of list) {
            const t = Object.assign(Object.create(null), { due: "", priority: 0, created: 0, reminded: "" }, task)
            if (t.done)
                doneTasks.append({ uid: t.uid, text: t.text, due: t.due, priority: t.priority, created: t.created,
                    reminded: t.reminded, group: "done", pinned: t.pinned === true, section: "done" })
            else
                _insertOpen(t, false)
        }
        _recount()
        return true
    }

    function _changed() {
        _recount()
        persistence.changed()
    }

    function _recount() {
        let overdue = 0
        for (let i = 0; i < openTasks.count; i++) {
            if (openTasks.get(i).group === "overdue")
                overdue++
        }
        _overdueCount = overdue
    }

    function _dayAfter(key: string, days: int): string {
        const d = toDate(key)
        d.setDate(d.getDate() + days)
        return dateKey(d)
    }

    // Each task again in its group, after the day changed
    function _regroup() {
        const rows = []
        for (let i = 0; i < openTasks.count; i++)
            rows.push(openTasks.get(i))
        const copies = rows.map(t => ({ uid: t.uid, text: t.text, due: t.due, priority: t.priority, created: t.created,
            reminded: t.reminded, pinned: t.pinned }))
        openTasks.clear()
        for (const t of copies)
            _insertOpen(t, false)
        _recount()
    }

    // A new day, and one toast for tasks due today or tomorrow that weren't reminded today
    function _tick() {
        const now = dateKey(new Date())
        if (now !== _today) {
            _today = now
            _regroup()
        }
        if (!reminders || filePath === "")
            return
        const todayList = []
        const tomorrowList = []
        for (let i = 0; i < openTasks.count; i++) {
            const t = openTasks.get(i)
            if (t.reminded === _today || (t.due !== _today && t.due !== tomorrow))
                continue
            (t.due === _today ? todayList : tomorrowList).push({ text: t.text, priority: t.priority })
            openTasks.setProperty(i, "reminded", _today)
        }
        if (todayList.length === 0 && tomorrowList.length === 0)
            return
        Notifier.toast(..._toastText(todayList, tomorrowList))
        _changed()
    }

    // Title and text of the reminder toast, high priority first
    function _toastText(todayList, tomorrowList) {
        const names = list => list.map((t, i) => ({ t, i })).sort((a, b) => b.t.priority - a.t.priority || a.i - b.i)
            .map(x => x.t.text.replace(/\s+/g, " "))
        const lines = list => list.length <= 4 ? list : list.slice(0, 3).concat(ColorSchemes.translate("tasks.andMore").arg(list.length - 3))
        const todayNames = names(todayList)
        const tomorrowNames = names(tomorrowList)
        if (tomorrowNames.length === 0)
            return [todayNames.length === 1 ? ColorSchemes.translate("tasks.dueToday") : ColorSchemes.translate("tasks.tasksDueToday").arg(todayNames.length),
                lines(todayNames).join("\n")]
        if (todayNames.length === 0)
            return [tomorrowNames.length === 1 ? ColorSchemes.translate("tasks.dueTomorrowVenceamanha")
                : ColorSchemes.translate("tasks.tasksDueTomorrow").arg(tomorrowNames.length), lines(tomorrowNames).join("\n")]
        return [ColorSchemes.translate("tasks.dueTodayAndTomorrow"),
            ColorSchemes.translate("tasks.today").arg(todayNames.join(", ")) + "\n" + ColorSchemes.translate("tasks.dueTomorrow").arg(tomorrowNames.join(", "))]
    }
}
