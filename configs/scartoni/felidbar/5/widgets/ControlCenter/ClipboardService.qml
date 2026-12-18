import QtQuick
import Yasb

Process {
    required property var baseCommand
    property var entries: []
    property string status: ""
    property string copyStatus: ""
    property bool preview: false
    property bool copying: false
    readonly property bool fallback: status !== "" && status !== "Success"

    format: "json"
    timeout: 15000
    Component.onCompleted: refresh()
    onFinished: complete(data)
    onFailed: complete(null)

    function refresh() {
        if (running)
            return
        copying = false
        copyStatus = ""
        command = [...baseCommand, "Clipboard"].concat(preview ? ["-Preview"] : [])
        run()
    }

    function togglePreview() {
        if (running)
            return
        preview = !preview
        // Hide clipboard contents immediately, even if the refresh fails.
        if (!preview)
            entries = entries.map(item => Object.assign({}, item, { preview: "" }))
        refresh()
    }

    function copy(id: string) {
        if (running)
            return
        copying = true
        copyStatus = ""
        command = [...baseCommand, "Clipboard", "-ItemId", id]
        run()
    }

    function complete(result: var) {
        if (copying) {
            copyStatus = result?.status ?? "Error"
            return
        }
        status = result?.status ?? "Error"
        entries = status === "Success" ? result.items ?? [] : []
    }
}
