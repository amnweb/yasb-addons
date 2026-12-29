import QtQuick
import Yasb

QtObject {
    id: pairing

    property string address: ""
    property QtObject owner: null
    property string deviceName: ""
    property string status: ""
    property var prompt: null
    property var replyRequest: null
    property bool sending: false
    property bool accepted: false
    property bool cancelled: false
    property string lastPairedAddress: ""
    readonly property bool active: address !== ""
    signal completed()

    function start(target: string, name: string, view: QtObject) {
        if (active || runner.running)
            return
        const normalized = target.replace(/[:-]/g, "").toUpperCase()
        if (!/^[0-9A-F]{12}$/.test(normalized)) {
            status = "NotFound"
            return
        }
        status = ""
        owner = view
        address = normalized
        deviceName = name
        cancelled = false
        accepted = false
        const windows = Environment.value("SystemRoot") || "C:\\Windows"
        runner.command = [windows + "\\System32\\WindowsPowerShell\\v1.0\\powershell.exe",
            "-NoProfile", "-NonInteractive", "-Mta", "-ExecutionPolicy", "Bypass",
            "-File", FileStore.resolve(Qt.resolvedUrl("PairDevice.ps1").toString()), "-Address", normalized]
        runner.run()
    }

    function respond(allow: bool, pin: string, user: string, password: string) {
        if (!prompt || sending || accepted)
            return
        const challenge = prompt
        sending = true
        const request = new XMLHttpRequest()
        replyRequest = request
        request.onreadystatechange = () => {
            if (request.readyState !== XMLHttpRequest.DONE || replyRequest !== request)
                return
            replyRequest = null
            if (request.status >= 400)
                sending = false
        }
        request.open("POST", `http://127.0.0.1:${challenge.port}/`)
        request.setRequestHeader("Content-Type", "application/json")
        request.setRequestHeader("X-Pairing-Token", challenge.token)
        request.send(JSON.stringify({ accept: allow, pin: pin, user: user, password: password }))
    }

    function cancel() {
        if (!active)
            return
        cancelled = true
        if (prompt && !sending && !accepted)
            respond(false, "", "", "")
        else
            runner.kill()
    }

    function finish(failed: bool) {
        if (!failed && !status && runner.data?.type === "result")
            status = runner.data.status
        status = status === "Paired" || status === "AlreadyPaired" ? status
            : cancelled ? "PairingCanceled" : failed || !status ? "Failed" : status
        if (status === "Paired" || status === "AlreadyPaired")
            lastPairedAddress = address
        prompt = null
        replyRequest = null
        sending = false
        accepted = false
        address = ""
        owner = null
        completed()
    }

    readonly property Process process: Process {
        id: runner

        shell: false
        format: "jsonLines"
        encoding: "utf-8"
        timeout: 165000
        onReceived: message => {
            if (message?.type === "prompt" && Number.isInteger(message.port)
                    && message.port > 0 && message.port < 65536 && /^[0-9a-f]{32}$/.test(message.token)) {
                pairing.replyRequest = null
                pairing.sending = false
                pairing.accepted = false
                pairing.prompt = message
                if (pairing.cancelled)
                    pairing.respond(false, "", "", "")
            } else if (message?.type === "ack" && pairing.prompt?.token === message.token) {
                pairing.accepted = true
                pairing.sending = false
            } else if (message?.type === "result") {
                pairing.status = message.status
            }
        }
        onFinished: pairing.finish(false)
        onFailed: reason => {
            if (!pairing.cancelled)
                console.warn("Bluetooth pairing helper: " + reason)
            pairing.finish(true)
        }
    }
}
