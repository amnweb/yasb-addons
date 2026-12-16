import QtQuick
import Yasb.Widgets
import "../../lib"

// YASB's PowerMenu with its icon in the critical color, as in every Catelier flavor. The full-screen menu keeps YASB's
// white text over the darkened screen
PowerMenu {
    id: powerMenu

    // A click opens a popup or menu, so the Taboret layout highlights it while the pointer is over it
    readonly property bool hoverHighlight: true

    settings {
        textColor: theme.colors.critical
    }

    CatelierTooltip {
        bar: powerMenu.bar
        text: qsTr("Power")
    }
}
