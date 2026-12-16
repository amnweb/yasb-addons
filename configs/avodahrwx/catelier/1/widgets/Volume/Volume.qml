import QtQuick
import Yasb.Widgets
import "../../lib"

// YASB's Volume at Catelier's second level. Its tooltip says what the built-in announces for the bar: the level, or
// that it's muted
Volume {
    id: volume

    // A click opens a popup or menu, so the Taboret layout highlights it while the pointer is over it
    readonly property bool hoverHighlight: true

    settings {
        textColor: theme.colors.textSecondary
    }

    CatelierTooltip {
        bar: volume.bar
        text: volume.Accessible.name || qsTr("Volume")
    }
}
