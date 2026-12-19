import QtQuick

WheelHandler {
    property real step: 2
    signal adjust(real delta)

    target: null
    blocking: true
    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    onWheel: event => {
        const pixels = event.pixelDelta.y || event.pixelDelta.x
        const angle = event.angleDelta.y || event.angleDelta.x
        const delta = step * (pixels ? pixels / 30 : angle / 120)
        if (delta)
            adjust(delta)
        event.accepted = delta !== 0
    }
}
