import QtQuick
import QtQuick.Controls

// The popup window can be taller than its screen. Measure the bar's screen,
// and leave room for the bar, its gap and the native popup edge clearance.
Flickable {
    id: view
    required property Item trigger
    required property real gap
    readonly property real limit: Math.max(1, Math.min(trigger.Screen.height, trigger.Screen.desktopAvailableHeight)
        - trigger.bar.height - gap - 10)
    anchors.fill: parent
    contentWidth: width
    clip: contentHeight > height
    interactive: clip
    flickableDirection: Flickable.VerticalFlick
    boundsBehavior: Flickable.StopAtBounds
    ScrollBar.vertical: ScrollBar { policy: view.clip ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff }

    onVisibleChanged: if (!visible) contentY = 0
    onContentHeightChanged: if (contentY + height > contentHeight) contentY = Math.max(0, contentHeight - height)

    // Keep keyboard navigation usable when a control moves out of view.
    Connections {
        target: view.Window.window
        function onActiveFocusItemChanged() {
            const item = view.Window.window?.activeFocusItem
            if (!item || !view.clip) return
            let node = item
            while (node && node !== view.contentItem) node = node.parent
            if (!node) return
            const y = item.mapToItem(view.contentItem, 0, 0).y
            if (y < view.contentY) view.contentY = Math.max(0, y)
            else if (y + item.height > view.contentY + view.height)
                view.contentY = Math.min(view.contentHeight - view.height, y + item.height - view.height)
        }
    }
}
