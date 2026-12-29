import QtQuick

Item {
    id: reader

    required property string endpoint
    property bool polling: false
    property bool active: polling
    property int interval: 0
    required property int timeout
    property var pending: null
    signal sample(var tree)

    function read() {
        if (!active || pending !== null)
            return
        const request = new XMLHttpRequest()
        pending = request
        deadline.restart()
        request.onreadystatechange = () => {
            if (request.readyState !== XMLHttpRequest.DONE || reader?.pending !== request)
                return
            reader.pending = null
            deadline.stop()
            let tree = null
            if (request.status === 200) {
                try {
                    tree = JSON.parse(request.responseText)
                } catch (error) {
                    // Do not synthesize sensor values from an invalid response.
                }
            }
            reader.sample(tree && typeof tree === "object" ? tree : null)
        }
        request.open("GET", endpoint)
        request.send()
    }

    function cancel() {
        const request = pending
        pending = null
        deadline.stop()
        if (request !== null)
            request.abort()
    }

    onActiveChanged: { if (!active) cancel() }
    Component.onDestruction: cancel()

    Timer {
        interval: reader.interval
        running: reader.active && reader.polling
        repeat: true
        triggeredOnStart: true
        onTriggered: reader.read()
    }

    Timer {
        id: deadline
        interval: reader.timeout
        onTriggered: {
            reader.cancel()
            reader.sample(null)
        }
    }
}
