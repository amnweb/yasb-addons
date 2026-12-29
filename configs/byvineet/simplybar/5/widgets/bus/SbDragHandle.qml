import QtQuick

// Arrange-mode overlay: drag `target` among its siblings. Siblings are items whose
// objectName is "arr:<group>:<id>"; the move is applied when the pointer is released.
Rectangle {
    id: handle

    required property Item target
    required property string group
    required property string itemId
    property bool horizontal: false
    property color accent: "#7aa2f7"

    visible: ControlBus.arrangeMode
    z: 100
    radius: 8
    color: Qt.alpha(accent, area.pressed ? 0.28 : 0.08)
    border.width: 1
    border.color: Qt.alpha(accent, area.pressed ? 1 : 0.55)

    Translate { id: shift }
    Component.onCompleted: target.transform = shift

    // Id of the sibling to insert before, or "" for the end
    function dropBefore(point: point): string {
        const prefix = "arr:" + group + ":"
        const at = horizontal ? point.x : point.y
        const others = []
        for (const item of target.parent.children) {
            if (item !== target && item.visible && item.objectName.indexOf(prefix) === 0)
                others.push({ id: item.objectName.slice(prefix.length),
                    mid: horizontal ? item.x + item.width / 2 : item.y + item.height / 2 })
        }
        others.sort((a, b) => a.mid - b.mid)
        const next = others.find(other => other.mid > at)
        return next ? next.id : ""
    }

    // Connectivity and the sliders can be dropped onto each other to sit side by side
    function joins(point: point): bool {
        if (group !== "sections" || (itemId !== "sliders" && itemId !== "connectivity"))
            return false
        const other = "arr:sections:" + (itemId === "sliders" ? "connectivity" : "sliders")
        for (const item of target.parent.children)
            if (item.objectName === other && item.visible)
                return point.y > item.y + item.height * 0.2 && point.y < item.y + item.height * 0.8
        return false
    }

    MouseArea {
        id: area

        property point start

        anchors.fill: parent
        preventStealing: true
        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor

        // Positions are taken in the parent of the target, which does not move with it
        onPressed: mouse => start = mapToItem(handle.target.parent, mouse.x, mouse.y)
        onPositionChanged: mouse => {
            const now = mapToItem(handle.target.parent, mouse.x, mouse.y)
            if (handle.horizontal)
                shift.x = now.x - start.x
            else
                shift.y = now.y - start.y
            ControlBus.arrangeJoinHover = handle.joins(now)
        }
        onReleased: mouse => {
            const now = mapToItem(handle.target.parent, mouse.x, mouse.y)
            const moved = Math.abs(handle.horizontal ? now.x - start.x : now.y - start.y)
            shift.x = 0
            shift.y = 0
            ControlBus.arrangeJoinHover = false
            if (moved > 6 && handle.joins(now)) {
                Qt.callLater(ControlBus.arrangeJoin, handle.itemId)
                return
            }
            // Deferred: the move may rebuild the item that owns this handler
            if (moved > 6) {
                const group = handle.group, id = handle.itemId, before = handle.dropBefore(now)
                Qt.callLater(ControlBus.arrangeMove, group, id, before)
            }
        }
        onCanceled: { shift.x = 0; shift.y = 0; ControlBus.arrangeJoinHover = false }
    }
}
