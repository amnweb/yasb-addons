import QtQuick
import QtQuick.Controls

// Arrange mode for the top bar: covers the widgets, so a drag reorders them instead of
// clicking them. Right-click to finish.
Item {
    id: overlay

    required property var bar
    property Item dragged: null
    property point pointer
    property var drop: null   // { slot, before, x, y }

    anchors.fill: parent
    z: 1000
    visible: ControlBus.arrangeMode

    function loaders(slot: var): var {
        return Array.from(slot.content.children).filter(c => c.modelData !== undefined && c.visible
            && (bar.vertical ? c.height : c.width) > 0)
    }

    function rectOf(item: Item): rect {
        return overlay.mapFromItem(item, 0, 0, item.width, item.height)
    }

    function loaderAt(p: point): Item {
        for (const slot of bar.slots) {
            for (const loader of loaders(slot)) {
                if (loader.contains(loader.mapFromItem(overlay, p)))
                    return loader
            }
        }
        return null
    }

    function dropAt(p: point): var {
        const along = bar.vertical ? p.y : p.x
        const slot = bar.slots.find(s => {
            const r = rectOf(s)
            return along >= (bar.vertical ? r.y : r.x) && along <= (bar.vertical ? r.y + r.height : r.x + r.width)
        })
        if (!slot)
            return null
        const items = loaders(slot).filter(l => l !== dragged)
        const index = items.findIndex(l => {
            const r = rectOf(l)
            return along < (bar.vertical ? r.y + r.height / 2 : r.x + r.width / 2)
        })
        const before = index >= 0 ? items[index] : null
        const edge = before ? rectOf(before) : items.length > 0 ? rectOf(items[items.length - 1]) : rectOf(slot)
        const after = !before && items.length > 0
        return { slot: slot.name, before: before ? before.modelData.name : "",
            x: edge.x + (after && !bar.vertical ? edge.width + 2 : -3),
            y: edge.y + (after && bar.vertical ? edge.height + 2 : -3) }
    }

    function highlight(): var {
        const found = []
        for (const slot of (bar.slots ?? []))
            for (const loader of loaders(slot))
                found.push(rectOf(loader))
        return found
    }

    property var outlines: []
    onVisibleChanged: if (visible) refresh.restart()
    Component.onCompleted: if (visible) refresh.restart()

    // Widgets move and resize after a drop, so the outlines are refreshed while arranging
    Timer {
        id: refresh
        interval: 150
        repeat: true
        running: overlay.visible
        triggeredOnStart: true
        onTriggered: {
            const next = overlay.highlight()
            if (JSON.stringify(next) !== JSON.stringify(overlay.outlines))
                overlay.outlines = next
        }
    }

    Repeater {
        model: overlay.outlines
        delegate: Rectangle {
            required property var modelData
            x: modelData.x
            y: modelData.y
            width: modelData.width
            height: modelData.height
            radius: 8
            color: Qt.alpha(overlay.bar.theme.colors.accent, 0.10)
            border.width: 1
            border.color: Qt.alpha(overlay.bar.theme.colors.accent, 0.6)
        }
    }

    // Where the dragged widget will land
    Rectangle {
        visible: overlay.dragged !== null && overlay.drop !== null
        x: overlay.drop ? overlay.drop.x : 0
        y: overlay.drop ? overlay.drop.y : 0
        width: overlay.bar.vertical ? overlay.width : 3
        height: overlay.bar.vertical ? 3 : overlay.height
        radius: 1.5
        color: overlay.bar.theme.colors.accent
    }

    Rectangle {
        visible: overlay.dragged !== null
        x: overlay.pointer.x - width / 2
        y: overlay.pointer.y - height / 2
        width: overlay.dragged ? overlay.dragged.width : 0
        height: overlay.dragged ? overlay.dragged.height : 0
        radius: 8
        color: Qt.alpha(overlay.bar.theme.colors.accent, 0.35)
    }

    ContextMenu.onRequested: {}

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        preventStealing: true
        cursorShape: overlay.dragged ? Qt.ClosedHandCursor : Qt.OpenHandCursor

        onPressed: mouse => {
            if (mouse.button === Qt.RightButton)
                return
            overlay.pointer = Qt.point(mouse.x, mouse.y)
            overlay.dragged = overlay.loaderAt(overlay.pointer)
            overlay.drop = null
        }
        onPositionChanged: mouse => {
            if (!overlay.dragged)
                return
            overlay.pointer = Qt.point(mouse.x, mouse.y)
            overlay.drop = overlay.dropAt(overlay.pointer)
        }
        onReleased: mouse => {
            if (mouse.button === Qt.RightButton) {
                ControlBus.arrangeMode = false
                return
            }
            if (overlay.dragged && overlay.drop)
                overlay.bar.moveWidget(overlay.dragged.modelData.name, overlay.drop.slot, overlay.drop.before)
            overlay.dragged = null
            overlay.drop = null
        }
        onCanceled: overlay.dragged = null
    }
}
