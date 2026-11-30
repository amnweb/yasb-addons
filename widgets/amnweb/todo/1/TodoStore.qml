pragma Singleton

// Tasks shared by every Todo widget on every bar, saved as JSON with FileStore.
import QtQuick
import Yasb

QtObject {
    id: store

    readonly property string defaultPath: "%LOCALAPPDATA%\\YASB\\amnweb.todo.json"
    readonly property int saveDelay: 500

    // Rows: uid, text, done, due ("yyyy-MM-dd" or ""), priority (0 none, 1 low, 2 high), created,
    // reminded ("yyyy-MM-dd" or "")
    readonly property ListModel tasks: ListModel {}
    readonly property int count: tasks.count
    readonly property int openCount: _openCount
    readonly property int doneCount: tasks.count - _openCount
    readonly property int overdueCount: _overdueCount
    readonly property int todayCount: _todayCount
    readonly property int upcomingCount: _upcomingCount
    readonly property int noDateCount: _openCount - _overdueCount - _todayCount - _upcomingCount
    readonly property string today: _today
    readonly property string tomorrow: _dayAfter(_today, 1)
    readonly property string yesterday: _dayAfter(_today, -1)
    readonly property string filePath: _filePath
    readonly property string error: _error
    // Set by the widget: a toast once a day for tasks due today or tomorrow
    property bool reminders: true

    property int _openCount: 0
    property int _overdueCount: 0
    property int _todayCount: 0
    property int _upcomingCount: 0
    property string _today: dateKey(new Date())
    property string _filePath: ""
    property string _path: ""
    property string _error: ""
    property bool _readFailed: false

    readonly property Timer _saveTimer: Timer {
        interval: store.saveDelay
        onTriggered: store.save()
    }

    readonly property Timer _clock: Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: store._tick()
    }

    readonly property Connections _quit: Connections {
        target: Qt.application
        function onAboutToQuit() {
            if (store._saveTimer.running)
                store.save()
        }
    }

    function dateKey(date: date): string {
        return Qt.formatDate(date, "yyyy-MM-dd")
    }

    function toDate(key: string): date {
        const [y, m, d] = key.split("-").map(Number)
        return new Date(y, m - 1, d)
    }

    // Uses the file at path, "" for the default
    function use(path: string) {
        const target = path.trim() === "" ? defaultPath : path.trim()
        const full = FileStore.resolve(target)
        if (full === _filePath)
            return
        if (_filePath !== "" && _saveTimer.running)
            save()
        _path = target
        _filePath = full
        _error = ""
        _readFailed = false
        const raw = FileStore.read(target)
        if (raw.trim() !== "")
            _load(raw)
        else if (tasks.count > 0)
            save()
        _tick()
    }

    function indexOf(uid: string): int {
        for (let i = 0; i < tasks.count; i++) {
            if (tasks.get(i).uid === uid)
                return i
        }
        return -1
    }

    function add(text: string, due: string, priority: int): string {
        const uid = Date.now().toString(36) + Math.random().toString(36).slice(2, 8)
        // No reminder for a date set today
        tasks.insert(0, { uid: uid, text: text, done: false, due: due, priority: priority, created: Date.now(),
            reminded: _today })
        _changed()
        return uid
    }

    function setText(uid: string, text: string) {
        _set(uid, "text", text)
    }

    // Done tasks go to the end, reopened ones to the top
    function setDone(uid: string, done: bool) {
        const i = indexOf(uid)
        if (i < 0 || tasks.get(i).done === done)
            return
        tasks.setProperty(i, "done", done)
        tasks.move(i, done ? tasks.count - 1 : 0, 1)
        _changed()
    }

    function setDue(uid: string, due: string) {
        const i = indexOf(uid)
        if (i < 0)
            return
        tasks.setProperty(i, "due", due)
        tasks.setProperty(i, "reminded", _today)
        _changed()
    }

    function setPriority(uid: string, priority: int) {
        _set(uid, "priority", priority)
    }

    function remove(uid: string) {
        const i = indexOf(uid)
        if (i < 0)
            return
        tasks.remove(i)
        _changed()
    }

    function clearDone() {
        for (let i = tasks.count - 1; i >= 0; i--) {
            if (tasks.get(i).done)
                tasks.remove(i)
        }
        _changed()
    }

    function save() {
        _saveTimer.stop()
        if (_filePath === "" || _readFailed)
            return
        const list = []
        for (let i = 0; i < tasks.count; i++) {
            const t = tasks.get(i)
            list.push({ uid: t.uid, text: t.text, done: t.done, due: t.due, priority: t.priority, created: t.created,
                reminded: t.reminded })
        }
        if (FileStore.write(_path, JSON.stringify({ version: 1, tasks: list }, null, 2)))
            _error = ""
        else
            _error = qsTr("%1 could not be written. YASB's log says why.").arg(_filePath)
    }

    function _set(uid: string, role: string, value: var) {
        const i = indexOf(uid)
        if (i < 0 || tasks.get(i)[role] === value)
            return
        tasks.setProperty(i, role, value)
        _changed()
    }

    // A file that can't be read is never written over
    function _load(raw: string) {
        let list
        try {
            list = JSON.parse(raw).tasks
            if (!Array.isArray(list))
                throw new Error(qsTr("it holds no list of tasks"))
        } catch (e) {
            _error = qsTr("%1 could not be read: %2").arg(_filePath).arg(e.message)
            _readFailed = true
            console.warn("Todo:", _error)
            return
        }
        tasks.clear()
        tasks.append(list)
        _recount()
    }

    function _changed() {
        _recount()
        if (!_readFailed)
            _saveTimer.restart()
    }

    function _recount() {
        let open = 0
        let overdue = 0
        let today = 0
        let upcoming = 0
        for (let i = 0; i < tasks.count; i++) {
            const t = tasks.get(i)
            if (t.done)
                continue
            open++
            if (t.due === "")
                continue
            if (t.due < _today)
                overdue++
            else if (t.due === _today)
                today++
            else
                upcoming++
        }
        _openCount = open
        _overdueCount = overdue
        _todayCount = today
        _upcomingCount = upcoming
    }

    function _dayAfter(key: string, days: int): string {
        const d = toDate(key)
        d.setDate(d.getDate() + days)
        return dateKey(d)
    }

    // A new day, and one toast for tasks due today or tomorrow that weren't reminded today
    function _tick() {
        const now = dateKey(new Date())
        if (now !== _today) {
            _today = now
            _recount()
        }
        if (!reminders || _filePath === "" || _readFailed)
            return
        const todayList = []
        const tomorrowList = []
        for (let i = 0; i < tasks.count; i++) {
            const t = tasks.get(i)
            if (t.done || t.reminded === _today || (t.due !== _today && t.due !== tomorrow))
                continue
            (t.due === _today ? todayList : tomorrowList).push({ text: t.text, priority: t.priority })
            tasks.setProperty(i, "reminded", _today)
        }
        if (todayList.length === 0 && tomorrowList.length === 0)
            return
        Notifier.toast(..._toastText(todayList, tomorrowList))
        _saveTimer.restart()
    }

    // Title and text of the reminder toast, high priority first
    function _toastText(todayList, tomorrowList) {
        const names = list => list.map((t, i) => ({ t, i })).sort((a, b) => b.t.priority - a.t.priority || a.i - b.i)
            .map(x => x.t.text)
        const lines = list => list.length <= 4 ? list : list.slice(0, 3).concat(qsTr("and %1 more").arg(list.length - 3))
        const todayNames = names(todayList)
        const tomorrowNames = names(tomorrowList)
        if (tomorrowNames.length === 0)
            return [todayNames.length === 1 ? qsTr("Due today") : qsTr("%1 tasks due today").arg(todayNames.length),
                lines(todayNames).join("\n")]
        if (todayNames.length === 0)
            return [tomorrowNames.length === 1 ? qsTr("Due tomorrow")
                : qsTr("%1 tasks due tomorrow").arg(tomorrowNames.length), lines(tomorrowNames).join("\n")]
        return [qsTr("Due today and tomorrow"),
            qsTr("Today: %1").arg(todayNames.join(", ")) + "\n" + qsTr("Tomorrow: %1").arg(tomorrowNames.join(", "))]
    }
}
