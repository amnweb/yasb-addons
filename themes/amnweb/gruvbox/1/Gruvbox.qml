import QtQuick
import Yasb.Themes

// Gruvbox dark when Windows is dark, Gruvbox light when it is light, each at its medium contrast
Theme {
    id: gruvbox

    component Palette: QtObject {
        property color accent
        property color onAccent
        property color red
        property color yellow
        property color green
        property color text
        property color subtext
        property color overlay1
        property color overlay0
        property color surface2
        property color surface1
        property color surface0
        property color base
        property color mantle
        property color crust
    }

    // The bright colours, made for the dark background
    readonly property Palette darkPalette: Palette {
        accent: "#FE8019"
        onAccent: "#1D2021"
        red: "#FB4934"
        yellow: "#FABD2F"
        green: "#B8BB26"
        text: "#EBDBB2"
        subtext: "#BDAE93"
        overlay1: "#A89984"
        overlay0: "#928374"
        surface2: "#665C54"
        surface1: "#504945"
        surface0: "#3C3836"
        base: "#282828"
        mantle: "#1D2021"
        crust: "#1D2021"
    }

    // The faded colours, made for the light background
    readonly property Palette lightPalette: Palette {
        accent: "#AF3A03"
        onAccent: "#FBF1C7"
        red: "#9D0006"
        yellow: "#B57614"
        green: "#79740E"
        text: "#3C3836"
        subtext: "#665C54"
        overlay1: "#7C6F64"
        overlay0: "#928374"
        surface2: "#BDAE93"
        surface1: "#D5C4A1"
        surface0: "#EBDBB2"
        base: "#FBF1C7"
        mantle: "#F2E5BC"
        crust: "#EBDBB2"
    }

    readonly property Palette palette: dark ? darkPalette : lightPalette

    colors {
        text: palette.text
        textSecondary: palette.subtext
        textTertiary: palette.overlay1
        textDisabled: palette.overlay0
        textOnAccent: palette.onAccent
        background: palette.base
        backgroundSecondary: palette.mantle
        card: Qt.alpha(palette.surface0, 0.5)
        cardBorder: Qt.alpha(palette.crust, 0.5)
        border: palette.surface1
        divider: Qt.alpha(palette.surface1, 0.6)
        hover: Qt.alpha(palette.surface1, 0.5)
        pressed: Qt.alpha(palette.surface1, 0.3)
        selected: Qt.alpha(palette.surface1, 0.5)
        control: Qt.alpha(palette.surface0, 0.8)
        controlHover: Qt.alpha(palette.surface1, 0.8)
        controlPressed: Qt.alpha(palette.surface0, 0.5)
        controlBorder: Qt.alpha(palette.surface2, 0.4)
        smoke: Qt.alpha(palette.crust, 0.4)
        accent: palette.accent
        success: palette.green
        warning: palette.yellow
        critical: palette.red
    }

    menu.background: palette.mantle
}
