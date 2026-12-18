pragma ComponentBehavior: Bound

import QtQuick
import Yasb

Process {
    required property var baseCommand
    required property var readArguments
    readonly property string readKey: readArguments.join("|")
    property var state: ({})
    property string readingGroup: ""
    property string actingOn: ""
    property string feedbackSource: ""
    property string feedbackTarget: ""
    property var feedback: null
    property var argumentsForJob: []

    function read() {
        if (!running && readKey) {
            readingGroup = readKey
            argumentsForJob = readArguments
            run()
        }
    }

    function act(feature: string, action: string, id: string) {
        if (running)
            return
        feedback = null
        feedbackSource = feature
        feedbackTarget = id
        actingOn = feature
        argumentsForJob = action ? [feature, "-Action", action] : [feature]
        if (id)
            argumentsForJob = argumentsForJob.concat([feature === "Tools" ? "-Tool" : "-ProfileId", id])
        run()
    }

    function complete(result: var) {
        const actionFinished = actingOn !== ""
        if (actionFinished) {
            feedback = result?.operation?.requested ? null : result?.operation ?? { error: "tileReadFailed" }
            if (!result && actingOn !== "ClipboardShortcut") {
                const key = actingOn.toLowerCase()
                state = Object.assign({}, state, { [key]: null })
            }
            actingOn = ""
        }
        if (result)
            state = Object.assign({}, state, result)
        else if (!actionFinished)
            state = ({})
        if (readKey !== readingGroup || (!result && actionFinished))
            Qt.callLater(read)
    }

    onReadKeyChanged: read()
    command: [...baseCommand, ...argumentsForJob]
    format: "json"
    timeout: 60000
    onFinished: complete(data)
    onFailed: complete(null)
}
