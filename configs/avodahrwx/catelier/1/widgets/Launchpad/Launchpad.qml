import QtQuick
import Yasb.Widgets
import "../../lib"

// YASB's Launchpad as Catelier's launcher: a diamond with an X (U+2756) as its icon, at the second level, with group
// corners and tile spacing from the theme. Segoe Fluent Icons has no such glyph, so the icon takes Segoe UI Symbol,
// which ships with Windows
Launchpad {
    id: launchpad

    // A click opens a popup or menu, so the Taboret layout highlights it while the pointer is over it
    readonly property bool hoverHighlight: true

    settings {
        // No hotkey by default: YASB's alt+l clashes with the alt+h/j/k/l focus keys many tiling setups use. Set one here, such as "win+a"
        hotkey: ""
        icon: "\u2756"
        iconFont.family: "Segoe UI Symbol"
        // Segoe UI Symbol draws it smaller than Fluent icons at the same size
        iconSize: Math.round(theme.bar.iconFont.pixelSize * 1.25)
        textColor: theme.colors.textSecondary
        groupRadius: (theme["purrlescence"]?.radius ?? 8) * 1.5 // qmllint disable missing-property
        tilePadding: theme["purrlescence"]?.compact ? 24 : 32 // qmllint disable missing-property
    }

    CatelierTooltip {
        bar: launchpad.bar
        text: qsTr("Apps")
    }
}
