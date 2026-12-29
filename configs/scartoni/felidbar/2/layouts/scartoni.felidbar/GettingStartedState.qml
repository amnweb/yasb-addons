pragma Singleton

import QtQuick
import Yasb
import "../../components/Preferences" as Preferences

QtObject {
    id: guideState

    readonly property string filePath: Storage.file("getting-started.json")
    property bool appearanceChecked: false
    property bool appearanceProfile: false
    // Installing from the catalog can leave notes and preferences from the default bar.
    readonly property bool shouldAutoOpen: appearanceChecked && (status === "pending"
        || (storage.state === "missing" && filePath !== "" && !FileStore.exists(filePath)))
    readonly property string resumePage: status === "pending" ? JSON.parse(storage.baseline).page ?? "" : ""

    readonly property string resumeRoute: status === "pending" ? JSON.parse(storage.baseline).route ?? "" : ""
    readonly property string status: readStatus(storage.baseline)
    readonly property bool saving: storage.state === "saving"
    readonly property bool saveFailed: storage.failedState !== ""
    signal saved(string result)
    property bool attempted: false
    property Window panel: null

    readonly property Preferences.PreferenceFile storage: Preferences.PreferenceFile {
        path: guideState.filePath
        accepts: saved => saved?.version === 1 && ["pending", "skipped", "completed"].includes(saved.status)
        onSettled: {
            if (guideState.status !== "unknown" && guideState.storage.state === "ready")
                guideState.saved(guideState.status)
        }
    }

    function readStatus(raw: string): string {
        if (raw === "")
            return "unknown"
        try {
            const saved = JSON.parse(raw)
            if (saved?.version === 1 && ["pending", "skipped", "completed"].includes(saved.status))
                return saved.status
        } catch (error) {
            console.warn("Could not read the Getting Started status:", error)
        }
        return "unknown"
    }

    function ensurePending(): bool {
        if (status !== "unknown")
            return true
        if (storage.state !== "missing") {
            storage.retry()
            return false
        }
        if (!shouldAutoOpen)
            return true
        save("pending")
        return false
    }

    function save(result: string, page = "", route = ""): bool {
        if (result === "skipped" && status === "completed")
            return true
        return storage.save(JSON.stringify({ version: 1, status: result, page, route }))
    }
}
