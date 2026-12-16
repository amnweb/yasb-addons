import QtQuick
import Yasb.Widgets
import "../../lib"

// YASB's Network at Catelier's second level
Network {
    id: network

    // A click opens a popup or menu, so the Taboret layout highlights it while the pointer is over it
    readonly property bool hoverHighlight: true

    settings {
        textColor: theme.colors.textSecondary
    }

    CatelierTooltip {
        bar: network.bar
        text: [network.connectionName, network.connectionStatus].filter(part => part !== "").join(" · ")
    }
}
