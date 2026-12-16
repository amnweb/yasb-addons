import QtQuick
import Yasb.Widgets
import "../../lib"

// YASB's Memory at Catelier's third level
Memory {
    id: memory

    // A click opens a popup or menu, so the Taboret layout highlights it while the pointer is over it
    readonly property bool hoverHighlight: true

    settings {
        textColor: theme.colors.textTertiary
    }

    // 9% takes the room of 10%, so the metrics after it don't shift
    FigurePadding {
        widget: memory
    }

    CatelierTooltip {
        bar: memory.bar
        text: memory.format(qsTr("Memory {virtual_mem_percent:.0f}% · {virtual_mem_used} of {virtual_mem_total}"))
    }
}
