import QtQuick
import Yasb.Widgets

// YASB's Bluetooth at Catelier's second level, in every state: off, on and connected look alike on the bar, as the
// other controls don't change color with their state either, and Segoe Fluent Icons has no connected glyph. The
// tooltip and popup say what's connected
Bluetooth {
    // A click opens a popup or menu, so the Taboret layout highlights it while the pointer is over it
    readonly property bool hoverHighlight: true

    settings {
        textColor: theme.colors.textSecondary
        connectedColor: theme.colors.textSecondary
    }
}
