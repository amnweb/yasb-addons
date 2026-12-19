pragma ComponentBehavior: Bound

import QtQuick
import Yasb.Common

BackdropPopup {
    id: popup

    required property Item dragHandle
    readonly property bool manuallyPositioned: dragState.moved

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
