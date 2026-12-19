import QtQuick

MouseArea {
    anchors.fill: parent
    enabled: parent !== null
    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.SizeAllCursor
    preventStealing: true

    property point lastPosition
    property bool moving: false
    signal moved(real dx, real dy)

    onPressed: mouse => {
        lastPosition = mapToGlobal(mouse.x, mouse.y)
        moving = false
    }
    onPositionChanged: mouse => {
        if (!pressed)
            return
        const position = mapToGlobal(mouse.x, mouse.y)
        const dx = position.x - lastPosition.x
        const dy = position.y - lastPosition.y
        if (!moving && Math.abs(dx) + Math.abs(dy) < Application.styleHints.startDragDistance)
            return
        moving = true
        lastPosition = position
        moved(dx, dy)
    }
}
