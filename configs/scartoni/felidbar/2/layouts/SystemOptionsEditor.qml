import QtQuick
import Yasb
import "TopBarConfig.js" as BarConfig
import "scartoni.felidbar" as Addon

QtObject {
    required property string barName
    property var saved: null
    property string screenMode: ""
    property bool updateCheck: false
    property string messageKey: ""
    readonly property bool screensModified: saved?.screens != null && screenMode !== saved.screens.value
    readonly property bool updatesModified: saved?.updates != null && updateCheck !== saved.updates.value
    readonly property bool modified: screensModified || updatesModified
    signal reloadRequested()

    function load() {
        saved = BarConfig.systemOptions(FileStore.read("config.yaml"), barName)
        screenMode = saved.screens?.value ?? ""
        updateCheck = saved.updates?.value ?? false
        messageKey = ""
    }

    function apply() {
        const text = FileStore.read("config.yaml")
        const current = BarConfig.systemOptions(text, barName)
        if ((screensModified && current.screens?.token !== saved.screens.token)
                || (updatesModified && current.updates?.token !== saved.updates.token)) {
            load()
            messageKey = "appearance.systemConfigChanged"
            return
        }

        const restartYasb = updatesModified
        const updated = BarConfig.withSystemOptions(text, current,
            screensModified ? screenMode : current.screens?.value,
            updatesModified ? updateCheck : current.updates?.value)
        if (updated !== text && !Addon.Storage.saveConfig(updated, text)) {
            messageKey = "appearance.systemSaveFailed"
            return
        }
        load()
        if (Addon.Storage.exportOnly) {
            messageKey = "appearance.configExported"
            return
        }
        // The updater starts with the application; rebuilding just the bars does not restart it.
        if (restartYasb && updated !== text)
            reloadRequested()
    }
}
