import QtQuick
import Yasb.Themes
import "../BrutSkin"

// The colors, fonts and shapes the popup pieces in this folder share.
QtObject {
    required property Theme theme

    property color paper: theme.popup.background
    property color face: theme.colors.card
    property color inset: theme.colors.backgroundSecondary
    property color ink: theme.popup.border
    property color text: theme.colors.text
    // Text on a colored fill
    property color onFill: theme.colors.textOnAccent
    property color secondary: theme.colors.textSecondary
    property color tertiary: theme.colors.textTertiary
    property color accent: theme.colors.accent
    property color highlight: theme.colors.controlHover
    property color danger: theme.colors.critical
    // The colored slab under each card
    property color slab: Skin.current.slab
    property color yellow: Skin.current.yellow
    property color pink: Skin.current.pink
    property color green: Skin.current.green
    property color purple: Skin.current.purple
    property color coral: Skin.current.coral
    property real radius: theme.popup.radius
    property int shadow: 6

    property font bigFont
    bigFont.family: theme.popup.font.family
    bigFont.pixelSize: 42
    bigFont.weight: 800
    property font titleFont
    titleFont.family: theme.popup.font.family
    titleFont.pixelSize: 17
    titleFont.weight: 800
    property font strongFont
    strongFont.family: theme.popup.font.family
    strongFont.pixelSize: 13
    strongFont.weight: 700
    property font smallFont
    smallFont.family: theme.popup.font.family
    smallFont.pixelSize: 11
    smallFont.weight: 600
    property font iconFont
    iconFont.family: theme.popup.iconFont.family
    iconFont.pixelSize: 13
}
