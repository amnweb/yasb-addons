import QtQuick

QtObject {
    id: channel

    required property int actual
    required property string deviceName
    property real targetLevel: -1
    readonly property int displayLevel: targetLevel < 0 ? actual : Math.round(targetLevel)
    signal commit(int value)

    // Keep fractional touchpad steps until the device catches up with the last write.
    function adjust(delta: real) {
        const before = displayLevel
        const current = targetLevel < 0 ? actual : targetLevel
        targetLevel = Math.max(0, Math.min(100, current + delta))
        if (displayLevel !== before)
            flush.restart()
        settle.restart()
    }

    function reset() {
        flush?.stop()
        settle?.stop()
        targetLevel = -1
    }

    onDeviceNameChanged: reset()

    readonly property Timer flush: Timer {
        interval: 25
        onTriggered: channel.commit(channel.displayLevel)
    }

    readonly property Timer settle: Timer {
        interval: 240
        onTriggered: channel.targetLevel = -1
    }
}
