pragma ComponentBehavior: Bound

import QtQuick
import Yasb.Common

BackdropPopup {
    id: popup

    required property Item dragHandle
    readonly property bool manuallyPositioned: dragState.moved

    // Qt's available desktop can span several monitors, including taller neighbors.
    readonly property real monitorHeight: anchor ? Math.min(anchor.Screen.height, anchor.Screen.desktopAvailableHeight) : 0

    function placeOnMonitor(item: Item, gap: real, alignment: string) {
        place(item, "top", gap, alignment)
        const top = item.Screen.virtualY
        y = Math.round(Math.max(top + 8, Math.min(y, top + monitorHeight - height - 8)))
    }

    QtObject {
        id: dragState
        property bool moved: false
    }

    PopupDragArea {
        parent: popup.dragHandle
        onMoved: (dx, dy) => {
            dragState.moved = true
            popup.x += dx
            popup.y += dy
        }
    }

    Connections {
        target: popup
        function onVisibleChanged() {
            if (!popup.visible)
                dragState.moved = false
        }
    }
}
