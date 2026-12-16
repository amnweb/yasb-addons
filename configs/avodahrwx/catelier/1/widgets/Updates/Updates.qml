import QtQuick
import Yasb.Widgets

// YASB's Updates, shown only while updates wait, at Catelier's second level. A dot in the theme's warning color sits
// on the icon's corner, the same dot Notifications and Github show when something waits. YASB gives it its own
// tooltip, listing the updates by source
Updates {
    id: updates

    // A click opens a popup or menu, so the Taboret layout highlights it while the pointer is over it
    readonly property bool hoverHighlight: true

    // bySource counts the updates of Windows Update, winget and scoop, the three sources there are
    readonly property bool waiting: Object.values(bySource).some(count => count > 0)

    settings {
        hideWhenNone: true
        textColor: theme.colors.textSecondary
    }

    // Placed as Notifications places its dot: on the top right of the icon's square, which sits at the widget's left
    // edge, centered in its height
    Rectangle {
        x: updates.settings.iconSize - 6
        y: Math.round((updates.height - updates.settings.iconSize) / 2) - 1
        width: 6
        height: 6
        radius: 3
        visible: updates.waiting
        color: updates.theme.colors.warning
    }
}
