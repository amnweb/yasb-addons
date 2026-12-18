pragma Singleton

import QtQuick
import Yasb
import "../../themes/ColorSchemes"

QtObject {
    id: state

    property var viewers: []
    readonly property BluetoothMonitor monitor: BluetoothMonitor {
        watching: state.viewers.length > 0
        Component.onCompleted: refresh()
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
    readonly property list<string> batteryIcons: ["\uebdc", "\uf09c", "\uf09e", "\uf0a0", "\ue1a5"]

    function watch(owner: QtObject, active: bool) {
        const watching = viewers.includes(owner)
        if (active !== watching)
            viewers = active ? [...viewers, owner] : viewers.filter(viewer => viewer !== owner)
    }

    function batteryIcon(percent: int, icons: var): string {
        const band = [10, 30, 60, 90].findIndex(ceiling => percent <= ceiling)
        return icons[Math.min(band < 0 ? 4 : band, icons.length - 1)] ?? ""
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

    function activateDevice(address: string, connected: bool, known: bool, canConnect: bool, openSettings: var) {
        if (!monitor.radioOn || monitor.pending === address)
            return
        if (!known || !canConnect) {
            if (openSettings)
                openSettings()
            return
        }
        if (monitor.pending !== "" || monitor.busy)
            return
        if (connected)
            monitor.disconnectDevice(address)
        else
            monitor.connectDevice(address)
    }
}
