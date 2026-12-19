pragma Singleton

import QtQuick
import Yasb

QtObject {
    id: migration

    property var queued: []
    property var active: []
    property var subscribers: []

    readonly property Process worker: Process {
        shell: false
        timeout: 15000
        format: "json"
        encoding: "utf-8"
        onFinished: {
            const result = data
            Qt.callLater(() => migration.finish(result))
        }
        onFailed: Qt.callLater(() => migration.finish(null))
    }

    function enqueue(target: PreferenceFile, revision: string) {
        queued.push({ target: target, path: target.path, revision: revision })
        Qt.callLater(dispatch)
    }

    function subscribe(target: PreferenceFile) {
        subscribers.push(target)
    }

    function unsubscribe(target: PreferenceFile) {
        subscribers = subscribers.filter(entry => entry && entry !== target)
    }

    function save(target: PreferenceFile, text: string): bool {
        const file = target.path + ".edit-" + Date.now().toString(36) + "-" + Math.random().toString(36).slice(2) + ".json"
        if (queued.concat(active).some(job => job.path === target.path && job.edit))
            return false
        if (!FileStore.write(file, JSON.stringify({ text: text, expected: target.baseline, missing: target.state === "missing" })))
            return false
        queued.push({ target: target, path: target.path, edit: file })
        Qt.callLater(dispatch)
        return true
    }

    function dispatch() {
        if (active.length > 0 || queued.length === 0)
            return
        active = queued
        queued = []
        // Batch startup inspections so opening several widgets does not launch one process per widget.
        const jobs = active.map(job => ({ path: job.path, revision: job.revision, edit: job.edit }))
        const request = encodeURIComponent(JSON.stringify(jobs))
        worker.command = [
            FileStore.resolve("%SystemRoot%/System32/WindowsPowerShell/v1.0/powershell.exe"),
            "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass",
            "-File", FileStore.resolve(Qt.resolvedUrl("AdoptPreferences.ps1").toString()), "-Request", request
        ]
        worker.run()
    }

    function finish(results: var) {
        const batch = active
        active = []
        for (let index = 0; index < batch.length; index++) {
            const job = batch[index]
            const result = results?.[index]
            if (job.edit) {
                job.target?.finishEdit(result)
                if (result?.status === "destination") {
                    for (const entry of subscribers) {
                        if (entry && entry !== job.target && entry.path === job.path)
                            entry.finish(result)
                    }
                }
            } else {
                job.target?.finish(result)
            }
        }
        dispatch()
    }
}
