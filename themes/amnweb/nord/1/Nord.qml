import QtQuick
import Yasb.Themes

// Polar Night when Windows is dark, Snow Storm when it is light, from the Nord palette
Theme {
    id: nord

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

    // Nord has no shade darker than nord0, so mantle and crust darken it
    readonly property Palette polarNight: Palette {
        accent: "#88C0D0"
        onAccent: "#2E3440"
        red: "#BF616A"
        yellow: "#EBCB8B"
        green: "#A3BE8C"
        text: "#ECEFF4"
        subtext: "#D8DEE9"
        overlay1: Qt.alpha("#D8DEE9", 0.6)
        overlay0: "#616E88"
        surface2: "#4C566A"
        surface1: "#434C5E"
        surface0: "#3B4252"
        base: "#2E3440"
        mantle: Qt.darker("#2E3440", 1.15)
        crust: Qt.darker("#2E3440", 1.3)
    }

    // Nord's yellow is too light to read on Snow Storm, so warnings use its orange
    readonly property Palette snowStorm: Palette {
        accent: "#5E81AC"
        onAccent: "#ECEFF4"
        red: "#BF616A"
        yellow: "#D08770"
        green: "#A3BE8C"
        text: "#2E3440"
        subtext: "#3B4252"
        overlay1: "#4C566A"
        overlay0: Qt.alpha("#4C566A", 0.6)
        surface2: Qt.darker("#D8DEE9", 1.1)
        surface1: "#D8DEE9"
        surface0: "#E5E9F0"
        base: "#ECEFF4"
        mantle: "#E5E9F0"
        crust: "#D8DEE9"
    }

    readonly property Palette palette: dark ? polarNight : snowStorm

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
