import QtQuick

Timer {
    required property Flickable target
    required property bool dragging
    required property real pointerY
    readonly property real limit: Math.max(0, target.contentHeight - target.height)
    readonly property int step: pointerY < 42 ? -8 : pointerY > target.height - 42 ? 8 : 0
    signal scrolled()

    interval: 16
    repeat: true
    running: dragging && (step < 0 ? target.contentY > 0 : step > 0 && target.contentY < limit)
    onTriggered: {
        target.contentY = Math.max(0, Math.min(limit, target.contentY + step))
        scrolled()
    }
}
