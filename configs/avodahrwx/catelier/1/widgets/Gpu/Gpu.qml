import QtQuick
import Yasb.Widgets
import "../../lib"

// YASB's GPU at Catelier's third level. Its temperature color was a fixed orange; here it's the theme's warning color
Gpu {
    id: gpu

    // A click opens a popup or menu, so the Taboret layout highlights it while the pointer is over it
    readonly property bool hoverHighlight: true

    settings {
        textColor: theme.colors.textTertiary
        temperatureColor: theme.colors.warning
    }

    // 9% takes the room of 10%, so the metrics after it don't shift
    FigurePadding {
        widget: gpu
    }

    CatelierTooltip {
        bar: gpu.bar
        // A card without a temperature sensor reports 0, so the temperature is left out then, as in YASB's popup
        text: gpu.format(Number(gpu.format("{info[temp]}")) > 0
            ? qsTr("GPU {info[utilization]:.0f}% · {info[temp]} °C · {info[mem_used]} of {info[mem_total]}")
            : qsTr("GPU {info[utilization]:.0f}% · {info[mem_used]} of {info[mem_total]}"))
    }
}
