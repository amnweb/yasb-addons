import QtQuick
import Yasb.Themes
import "../widgets/BrutSkin"

// Neo-brutalism: paper, ink and flat colors. The colors come from widgets\BrutSkin\Skin.qml, where the
// set in use is switched from the bar.
Theme {
    // JetBrains Mono if it is installed, otherwise the monospace font that comes with Windows 11
    readonly property string mono: Qt.fontFamilies().includes("JetBrains Mono") ? "JetBrains Mono" : "Cascadia Mono"

    colors {
        text: Skin.current.text
        textSecondary: Skin.current.secondary
        textTertiary: Skin.current.tertiary
        textDisabled: Skin.current.disabled
        textOnAccent: Skin.current.onFill

        background: Skin.current.paper
        backgroundSecondary: Skin.current.inset
        card: Skin.current.face
        cardBorder: Skin.current.ink
        border: Skin.current.ink
        divider: Skin.current.ink

        hover: Qt.alpha(Skin.current.text, 0.08)
        pressed: Qt.alpha(Skin.current.text, 0.15)
        selected: Qt.alpha(Skin.current.text, 0.14)

        control: Skin.current.face
        controlHover: Skin.current.highlight
        controlPressed: Skin.current.pressed
        controlBorder: Skin.current.ink
        smoke: Qt.alpha("#000000", 0.4)

        accent: Skin.current.accent
        success: Skin.current.success
        warning: Skin.current.warning
        critical: Skin.current.critical
    }

    bar {
        background: colors.background
        border: colors.border
        font.family: mono
        font.pixelSize: 13
        font.weight: Font.Bold
        iconFont.family: "Segoe Fluent Icons"
        iconFont.pixelSize: 15
    }

    popup {
        background: colors.background
        border: colors.border
        radius: 14
        gap: 12
        openDuration: 140
        closeDuration: 100
        font.family: mono
    }

    menu {
        background: colors.background
        border: colors.border
        radius: 10
        font.family: mono
        font.pixelSize: 13
        openDuration: 90
    }
}
