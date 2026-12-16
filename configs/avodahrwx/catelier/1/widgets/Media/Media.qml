import QtQuick
import Yasb.Widgets
import "../../lib"

// YASB's Media at Catelier's second level. Its playing color was a fixed green; here it's the accent
Media {
    id: media

    // A click opens a popup or menu, so the Taboret layout highlights it while the pointer is over it
    readonly property bool hoverHighlight: true

    settings {
        textColor: theme.colors.textSecondary
        activeColor: theme.colors.accent
        maxLabelWidth: 180
        imageRadius: (theme["purrlescence"]?.radius ?? 8) * 1.5 // qmllint disable missing-property
    }

    CatelierTooltip {
        bar: media.bar
        text: media.label
    }
}
