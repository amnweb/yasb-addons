import QtQuick
import Yasb
import "../../layouts/scartoni.felidbar" as Addon
import "../../themes/ColorSchemes"

QtObject {
    id: store

    required property string kind
    readonly property string folder: kind === "notes" ? "Notes" : "Todo"
    readonly property string defaultPath: Addon.Storage.file(folder + "/" + kind + ".json")
    readonly property string viewPath: Addon.Storage.file(folder + "/view.txt")
    required property var serialize
    required property var load
    property bool listMode
    property string path: ""
    property string requestedPath: ""
    property var revision: null
    property bool dirty: false
    property int generation: 0
    property var transaction: null
    property var deferredAdoption: null
    property bool resumeSwitch: false
    property int sequence: 0
    readonly property string session: Date.now().toString(36) + "-" + Math.random().toString(36).slice(2)
    property string switchError: ""
    property string writeError: ""
    property string viewError: ""
    property var failedView: null
    property var queuedView: null
    property bool viewLoaded: false
    property string viewRevision: ""
    readonly property bool pending: transaction !== null || runner.running
    readonly property string error: [switchError, writeError, viewError].filter(message => message !== "").join("\n")
    readonly property string status: transaction?.switching || (pending && requestedPath !== path)
        ? ColorSchemes.translate("storage.switching") : ""
    signal saved()
    signal activated()

    readonly property Timer debounce: Timer {
        interval: 500
        onTriggered: store.save()
    }

    readonly property Connections quit: Connections {
        target: Qt.application
        function onAboutToQuit() { store.flushOnQuit() }
    }

    readonly property Process exitWriter: Process { shell: false }

    readonly property Process runner: Process {
        shell: false
        timeout: 30000
        format: "json"
        encoding: "utf-8"
        onFinished: store.finish(store.runner.data)
        onFailed: store.finish(null)
    }

    function changed() {
        dirty = true
        generation++
        if (path)
            debounce.restart()
    }

    function writeRequest(job: var): string {
        const file = Addon.Storage.file(`${folder}/recovery/${kind}-${session}-${++sequence}.json`)
        return file !== "" && FileStore.write(file, JSON.stringify(Object.assign({ kind: kind }, job)))
            ? FileStore.resolve(file) : ""
    }

    function commandFor(file: string): var {
        return [FileStore.resolve("%SystemRoot%\\System32\\WindowsPowerShell\\v1.0\\powershell.exe"),
            "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-File",
            FileStore.resolve(Qt.resolvedUrl("../../integrations/CommitStore.ps1").toString()), "-Request", file]
    }

    function flushOnQuit() {
        if (!dirty)
            return
        const file = writeRequest({ operation: "write", path: path || requestedPath,
            revision: revision, text: serialize() })
        if (!file) {
            console.warn("Could not create the " + kind + " shutdown recovery copy.")
            return
        }
        // A detached commit survives shutdown. Leave the journal alone if another job may be publishing.
        if (path && !pending) {
            exitWriter.command = commandFor(file)
            exitWriter.start()
        }
    }

    function start(job: var) {
        const file = writeRequest(job)
        transaction = job
        job.requestFile = file
        if (!file) {
            finish(null)
            return
        }
        runner.command = commandFor(file)
        runner.run()
    }

    function use(next: string) {
        const custom = next.trim()
        const address = FileStore.resolve(custom || defaultPath)
        if (address === "") {
            switchError = ColorSchemes.translate("common.fileChangedOrUnreadable")
            return
        }
        if (address === requestedPath && pending)
            return
        if (address !== requestedPath) {
            deferredAdoption = null
            switchError = ""
        }
        requestedPath = address
        advance()
    }

    function advance() {
        if (pending || !requestedPath)
            return
        if (requestedPath === path) {
            resumeSwitch = false
            switchError = ""
            return
        }
        if (path && dirty) {
            resumeSwitch = true
            save()
            return
        }
        resumeSwitch = false
        start({ operation: "read", path: requestedPath, switching: true, readView: !viewLoaded })
    }

    function retry() {
        if (pending)
            return
        if (writeError && dirty && path)
            save()
        else if (switchError && requestedPath !== path)
            advance()
        else if (failedView !== null)
            setView(failedView)
        else if (viewError)
            start({ operation: "read-view", path: viewPath })
    }

    function save(): bool {
        debounce.stop()
        if (!dirty)
            return true
        if (pending || !path)
            return false
        start({ operation: "write", path: path, revision: revision, text: serialize(),
            generation: generation, adoption: deferredAdoption })
        return false
    }

    function setView(next: bool) {
        // Keep the latest selection visible until its write settles.
        queuedView = next
        Qt.callLater(commitView)
    }

    function commitView() {
        if (pending || queuedView === null)
            return
        const next = queuedView
        if (next === listMode && failedView === null) {
            queuedView = null
            return
        }
        start({ operation: "view", path: viewPath, text: next ? "list" : "blocks" })
    }

    function fail(job: var, result: var) {
        const code = result?.status
        const detail = ColorSchemes.translate(code === "reserved" ? "storage.reserved"
            : code === "unsafePath" ? "storage.unsafePath"
            : code === "invalid" ? "storage.invalidRecords" : "common.fileChangedOrUnreadable")
        if (job.switching)
            switchError = ColorSchemes.translate(job.operation === "read" ? "common.couldNotRead" : "storage.migrationFailed")
                .arg(job.path).arg(detail) + "\n"
                + (path ? ColorSchemes.translate("storage.activeFile").arg(path) : ColorSchemes.translate("storage.noActiveFile"))
        else if (job.operation === "view" || job.operation === "read-view" || job.operation === "adopt-view") {
            if (job.operation === "view") {
                failedView = job.text === "list"
                // Roll back only the failed selection, never a newer click.
                if (queuedView === failedView)
                    queuedView = null
            }
            viewError = ColorSchemes.translate("storage.viewFailed").arg(detail)
        } else
            writeError = ColorSchemes.translate("storage.writeFailed").arg(job.path).arg(detail)

        if (job.operation === "write") {
            const locations = [result?.recovery || job.requestFile, result?.backup].filter(location => location).join("\n")
            if (locations) {
                const note = "\n" + ColorSchemes.translate("storage.recovery").arg(locations)
                if (job.switching)
                    switchError += note
                else
                    writeError += note
            }
        }
    }

    function finish(result: var) {
        const job = transaction
        if (!job)
            return
        // Process is allowed to finish unwinding before any follow-up operation starts.
        Qt.callLater(() => {
            if (transaction !== job)
                return
            transaction = null
            handleResult(job, result)
            if (!pending && viewRevision !== "") {
                const sourceRevision = viewRevision
                viewRevision = ""
                start({ operation: "adopt-view", path: viewPath, sourceRevision: sourceRevision })
            } else
                commitView()
        })
    }

    function loadView(result: var) {
        viewLoaded = true
        if (result?.looseConflict)
            console.warn("An alternate view preference was preserved:", kind)
        const mode = result?.text?.trim()
        if (result?.status === "legacy" && (mode === "list" || mode === "blocks")) {
            listMode = mode === "list"
            viewRevision = result.revision
        } else if (result?.status === "ok") {
            listMode = mode === "list"
            viewError = ""
        } else if (result?.status === "missing") {
            viewError = ""
        } else {
            fail({ operation: "read-view" }, result?.status === "legacy" ? { status: "invalid" } : result)
        }
    }

    function handleResult(job: var, result: var) {
        if (job.readView)
            loadView(result?.view)
        if (job.switching && job.path !== requestedPath) {
            advance()
            return
        }
        const code = result?.status
        if (result?.receiptFailed)
            console.warn("Could not record the " + kind + " migration receipt for", job.path)
        if (result?.looseConflict)
            console.warn("An alternate store was preserved:", kind)
        if (result?.orphaned > 0)
            console.warn("Orphaned store temporaries retained:", kind, result.orphaned)
        if (job.operation === "read-view" || job.operation === "adopt-view") {
            loadView(result)
            advance()
            return
        }
        if (job.operation === "read" && code === "legacy") {
            if (!load(result.text, true)) {
                fail(job, { status: "invalid" })
                return
            }
            start({ operation: "adopt", path: job.path, sourceRevision: result.revision, switching: true })
            return
        }
        if (code !== "ok" && !(job.operation === "read" && code === "missing")) {
            fail(job, result)
            if (job.operation !== "write" && dirty && path)
                debounce.restart()
            if (job.operation === "view" && requestedPath !== path && !switchError)
                advance()
            return
        }
        if (job.operation === "view") {
            listMode = job.text === "list"
            failedView = null
            viewError = ""
            if (dirty)
                debounce.restart()
            if (requestedPath !== path)
                advance()
            return
        }
        if (job.operation === "read" || job.operation === "adopt") {
            if (code === "missing" && (path || dirty)) {
                start({ operation: "write", path: job.path, revision: null,
                    switching: true, text: serialize(), generation: generation })
                return
            }
            if (code === "ok" && (dirty || !load(result.text))) {
                fail(job, dirty ? null : { status: "invalid" })
                if (dirty && path)
                    debounce.restart()
                return
            }
            path = job.path
            revision = result.revision
            switchError = ""
            activated()
            return
        }
        if (job.switching && path && generation !== job.generation) {
            // Keep the old file current before making the already published copy active.
            deferredAdoption = { path: job.path, revision: result.revision, generation: job.generation }
            save()
            return
        }
        const adoption = job.adoption?.path === requestedPath ? job.adoption : null
        dirty = generation !== (adoption?.generation ?? job.generation)
        path = adoption?.path ?? job.path
        revision = adoption?.revision ?? result.revision
        writeError = ""
        if (job.switching || adoption) {
            deferredAdoption = null
            switchError = ""
            activated()
        }
        if (dirty)
            debounce.restart()
        else
            saved()
        if (requestedPath !== path && (resumeSwitch || !switchError))
            advance()
    }
}
