pragma Singleton

import QtQuick
import Yasb
import "../../../themes/ColorSchemes"

QtObject {
    id: state

    property var viewers: []
    // YASB loads radio status at startup and refreshes devices whenever watching becomes true.
    // Keep one live subscription across quick reopens, without extending the original deadline.
    readonly property Timer reuseWindow: Timer { interval: 3000 }
    readonly property BluetoothMonitor monitor: BluetoothMonitor {
        watching: state.viewers.length > 0 || state.reuseWindow.running
        onStatusChanged: if (!radioOn) state.reuseWindow.stop()
        onStateChanged: if (busy || error !== "" || pending !== "") state.reuseWindow.stop()
    }
    readonly property BluetoothPairing pairing: BluetoothPairing {
        onCompleted: state.monitor.refresh()
    }
    readonly property bool working: monitor.busy || monitor.pending !== "" || pairing.active
    readonly property string errorText: monitor.error === "Failed to connect device. Is it powered on and in range?"
        ? ColorSchemes.translate("bluetooth.connectFailedOutOfRange") : monitor.error
    readonly property var deviceIcons: ({
        headphones: "\uf01f", headset: "\ue311", speaker: "\ue32d", phone: "\ue7ba",
        tablet: "\ue331", laptop: "\ue31e", computer: "\ue30c", keyboard: "\ue312",
        mouse: "\ue323", controller: "\uea28", watch: "\ue334", camera: "\ue412", generic: "\ue1a7"
    })

    function watch(owner: QtObject, active: bool) {
        if (active === viewers.includes(owner))
            return
        if (active) {
            const opening = !monitor.watching
            viewers = [...viewers, owner]
            // The initial read may still be in flight. Later manual actions invalidate reuse.
            if (opening && monitor.radioOn && monitor.error === "")
                reuseWindow.start()
        } else {
            if (viewers.length === 1 && pairing.active)
                reuseWindow.stop()
            viewers = viewers.filter(viewer => viewer !== owner)
        }
    }

    function radioDetail(count: int): string {
        if (!monitor.radioOn)
            return ColorSchemes.translate("bluetooth.turnOnToUseYourDevices")
        if (count === 0)
            return ColorSchemes.translate("bluetooth.noDeviceConnected")
        if (count === 1)
            return ColorSchemes.translate("bluetooth.value1DeviceConnected")
        return ColorSchemes.translate("bluetooth.devicesConnected").arg(count)
    }

    function deviceStatus(address: string, connected: bool, known: bool, profiles: var): string {
        if (monitor.pending === address)
            return ColorSchemes.translate(connected ? "bluetooth.disconnecting" : "bluetooth.connecting")
        if (!connected)
            return ColorSchemes.translate(known ? "bluetooth.savedInWindows" : "bluetooth.availableToPair")
        const labels = { audio: ColorSchemes.translate("bluetooth.audio"), mic: ColorSchemes.translate("bluetooth.microphone"),
            input: ColorSchemes.translate("bluetooth.input") }
        const roles = Array.from(profiles, profile => labels[profile] ?? profile)
        return roles.length > 0 ? ColorSchemes.translate("bluetooth.connected").arg(roles.join(", "))
            : ColorSchemes.translate("common.connected")
    }

    function actionKey(connected: bool, known: bool, canConnect: bool): string {
        return !known ? "pair" : !canConnect ? "manage" : connected ? "disconnect" : "connect"
    }

    function activateDevice(address: string, connected: bool, known: bool, canConnect: bool) {
        if (!monitor.radioOn || !known || !canConnect || working)
            return
        if (connected)
            monitor.disconnectDevice(address)
        else
            monitor.connectDevice(address)
    }
}
