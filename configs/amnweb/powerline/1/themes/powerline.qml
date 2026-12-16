import QtQuick
import Yasb.Themes
import "../widgets/PlKit"

// The Powerline config's theme. Its colours come from the scheme picked in the session popup, in
// widgets/PlKit/Powerline.qml, so YASB's own widgets and menus change with the segments. The schemes are fixed colours:
// they don't follow Windows' light and dark mode, pick Latte for a light bar.
Theme {
    colors {
        text: Powerline.scheme.text
        textSecondary: Powerline.scheme.subtext
        textTertiary: Powerline.scheme.muted
        textDisabled: Qt.alpha(Powerline.scheme.muted, 0.7)
        textOnAccent: Powerline.scheme.onAccent
        background: Powerline.scheme.base
        backgroundSecondary: Powerline.scheme.mantle
        card: Powerline.scheme.surface
        cardBorder: Qt.alpha(Powerline.scheme.overlay, 0.5)
        border: Powerline.scheme.overlay
        divider: Qt.alpha(Powerline.scheme.overlay, 0.6)
        hover: Qt.alpha(Powerline.scheme.text, 0.08)
        pressed: Qt.alpha(Powerline.scheme.text, 0.05)
        selected: Qt.alpha(Powerline.scheme.accent, 0.18)
        control: Qt.alpha(Powerline.scheme.text, 0.06)
        controlHover: Qt.alpha(Powerline.scheme.text, 0.1)
        controlPressed: Qt.alpha(Powerline.scheme.text, 0.04)
        controlBorder: Qt.alpha(Powerline.scheme.text, 0.08)
        smoke: Qt.alpha("#000000", 0.35)
        accent: Powerline.scheme.accent
        success: Powerline.scheme.success
        warning: Powerline.scheme.warning
        critical: Powerline.scheme.critical
    }

    bar {
        background: Powerline.scheme.base
        border: Powerline.scheme.overlay
        font.family: Powerline.fontFamily
        font.pixelSize: 13
        font.weight: Font.DemiBold
        iconFont.pixelSize: 15
    }

    popup {
        background: Powerline.scheme.mantle
        border: Powerline.scheme.overlay
        radius: 10
        gap: 6
        openDuration: 170
        closeDuration: 120
        font.family: Powerline.fontFamily
    }

    menu {
        background: Powerline.scheme.mantle
        border: Powerline.scheme.overlay
        radius: 8
        font.family: Powerline.fontFamily
        font.pixelSize: 13
    }
}
