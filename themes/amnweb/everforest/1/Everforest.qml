import QtQuick
import Yasb.Themes

// Everforest dark when Windows is dark, Everforest light when it is light, each at its medium contrast
Theme {
    id: everforest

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

    // Green is the accent, so success is aqua to tell the two apart
    readonly property Palette darkPalette: Palette {
        accent: "#A7C080"
        onAccent: "#2D353B"
        red: "#E67E80"
        yellow: "#DBBC7F"
        green: "#83C092"
        text: "#D3C6AA"
        subtext: "#9DA9A0"
        overlay1: "#859289"
        overlay0: "#7A8478"
        surface2: "#56635F"
        surface1: "#475258"
        surface0: "#343F44"
        base: "#2D353B"
        mantle: "#232A2E"
        crust: Qt.darker("#232A2E", 1.2)
    }

    readonly property Palette lightPalette: Palette {
        accent: "#8DA101"
        onAccent: "#FDF6E3"
        red: "#F85552"
        yellow: "#DFA000"
        green: "#35A77C"
        text: "#5C6A72"
        subtext: "#829181"
        overlay1: "#939F91"
        overlay0: "#A6B0A0"
        surface2: "#BDC3AF"
        surface1: "#E6E2CC"
        surface0: "#F4F0D9"
        base: "#FDF6E3"
        mantle: "#EFEBD4"
        crust: "#E0DCC7"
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
