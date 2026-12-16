import QtQuick
import Yasb.Widgets
import "../../lib"

// YASB's CPU at Catelier's third level
Cpu {
    id: cpu

    // A click opens a popup or menu, so the Taboret layout highlights it while the pointer is over it
    readonly property bool hoverHighlight: true

    settings {
        textColor: theme.colors.textTertiary
    }

    // 9% takes the room of 10%, so the metrics after it don't shift
    FigurePadding {
        widget: cpu
    }

    CatelierTooltip {
        bar: cpu.bar
        text: cpu.format(qsTr("CPU {info[percent][total]:.0f}% · {info[freq][current]:.0f} MHz"))
    }
}
