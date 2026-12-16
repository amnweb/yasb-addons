import QtQuick
import Yasb.Widgets
import "../../lib"

// YASB's Clock with the time, at Catelier's first level, bold and a size up from the bar's font. The theme's bar font
// has tabular figures, so the width holds
Clock {
    id: clock

    // A click opens a popup or menu, so the Taboret layout highlights it while the pointer is over it
    readonly property bool hoverHighlight: true

    property date now: new Date()

    settings {
        format: "HH:mm"
        font.pixelSize: 14
        font.weight: Font.Bold
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: clock.now = new Date()
    }

    CatelierTooltip {
        bar: clock.bar
        text: clock.now.toLocaleDateString(Qt.locale(), "dddd d MMMM yyyy")
    }
}
