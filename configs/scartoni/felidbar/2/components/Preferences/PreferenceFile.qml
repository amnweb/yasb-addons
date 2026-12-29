import QtQuick
import Yasb

QtObject {
    id: preference

    required property string path
    required property var accepts
    readonly property string fileName: path.split(/[\\/]/).pop() ?? ""
    property string text: initialText()
    property string state: "checking"
    property string baseline: ""
    property string failedState: ""
    readonly property bool writable: state === "ready" || state === "missing"
    signal settled()

    Component.onCompleted: {
        PreferenceMigration.subscribe(preference)
        if (path === "")
            fail("inaccessible")
        else if (text !== "" && !hasLooseCopy()) {
            baseline = text
            state = "ready"
            settled()
        } else
            PreferenceMigration.enqueue(preference, "")
    }
    Component.onDestruction: PreferenceMigration.unsubscribe(preference)

    function hasLooseCopy(): bool {
        const parts = path.split(/[\\/]/)
        const folder = parts[parts.length - 2]
        return folder !== "scartoni.felidbar"
            && FileStore.exists("%LOCALAPPDATA%/YASB/data/" + folder + "/" + fileName)
    }

    function valid(raw: string): bool {
        try {
            return accepts(fileName.endsWith(".txt") ? raw.trim() : JSON.parse(raw)) === true
        } catch (_) {
            return false
        }
    }

    function initialText(): string {
        if (path === "")
            return ""
        const raw = FileStore.read(path)
        return valid(raw) ? raw : ""
    }

    function finish(result: var) {
        if (result?.looseConflict)
            console.warn("Loose widget preference was preserved:", fileName)
        if (result?.receiptFailed)
            console.warn("Could not record widget preference migration:", fileName)
        const status = result?.status ?? "inaccessible"
        if (status === "legacy" && valid(result.text)) {
            text = result.text
            PreferenceMigration.enqueue(preference, result.revision)
        } else if (status === "destination" && valid(result.text)) {
            baseline = result.text
            text = baseline
            state = "ready"
            settled()
        } else if (status === "missing") {
            text = ""
            state = status
            settled()
        } else {
            text = ""
            fail(status === "legacy" || status === "destination" ? "invalid" : status)
        }
    }

    function fail(status: string) {
        state = status
        console.warn("Widget preference is read-only:", fileName, status)
        settled()
    }

    function finishEdit(result: var) {
        if (result?.orphaned > 0)
            console.warn("Orphaned store temporaries retained:", fileName, result.orphaned)
        if (result?.status === "destination") {
            failedState = ""
            finish(result)
            return
        }
        failedState = result?.status ?? "publication-failed"
        text = baseline
        fail(failedState)
    }

    function retry() {
        if (!writable && state !== "saving" && state !== "checking" && path !== "") {
            state = "checking"
            PreferenceMigration.enqueue(preference, "")
        }
    }

    function refresh(): bool {
        if (!writable) {
            retry()
            return false
        }
        if (state === "missing" && !FileStore.exists(path))
            return true
        const raw = FileStore.read(path)
        if (!valid(raw)) {
            fail(raw === "" ? "inaccessible" : "invalid")
            return false
        }
        baseline = raw
        text = raw
        state = "ready"
        return true
    }

    function save(raw: string): bool {
        if (!writable || !valid(raw)) {
            retry()
            return false
        }
        if (!PreferenceMigration.save(preference, raw))
            return false
        failedState = ""
        state = "saving"
        text = raw
        return true
    }
}
