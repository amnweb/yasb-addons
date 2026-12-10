import QtQuick
import Yasb.Themes

// SimplyBar theme — fully transparent bar, flat (gradient-free) surfaces,
// Google Sans typography and Material Symbols Rounded (Apache-2.0) icons.
//
// FONT INSTALL (one-time, automatic in SimplyBar Welcome Wizard):
//   • Google Sans — downloaded from the official Google Fonts repository:
//     https://github.com/google/fonts/tree/main/ofl/googlesans
//   • Material Symbols Rounded — downloaded from Google's official icon repository:
//     https://github.com/google/material-design-icons/tree/master/variablefont
//   The installer saves them as GoogleSans.ttf and MaterialSymbolsRounded.ttf
//   in the current user's Windows Fonts directory. The font family names below
//   remain Google Sans and Material Symbols Rounded.
//
// FALLBACKS: if you remove these fonts later, restore the Segoe lines
// (font.family: "Segoe UI Variable Text", iconFont.family: "Segoe Fluent Icons")
// and re-download the original widget files — the icon names below are
// Material Symbols ligatures, not Segoe codepoints.
Theme {
    id: premiumTheme

    colors {
        // Follows Windows accent — until the Wallpapers widget's adaptive
        // sampler (sample-accent.ps1) takes it over at runtime with the
        // wallpaper's dominant colour. Enable "Automatically pick an accent
        // color from my background" in Windows Personalization → Colors as
        // the fallback for grey-only wallpapers.
        accent: system.accent
        success: dark ? "#4ADE80" : "#16A34A"
        warning: dark ? "#FBBF24" : "#D97706"
        critical: dark ? "#FB7185" : "#E11D48"

        // High-legibility text hierarchy
        text: dark ? "#F8FAFC" : Qt.alpha("#0F172A", 0.95)
        textSecondary: dark ? Qt.alpha("#F8FAFC", 0.72) : Qt.alpha("#0F172A", 0.62)
        textTertiary: dark ? Qt.alpha("#F8FAFC", 0.48) : Qt.alpha("#0F172A", 0.42)
        textDisabled: dark ? Qt.alpha("#F8FAFC", 0.32) : Qt.alpha("#0F172A", 0.28)
        textOnAccent: dark ? "#0F172A" : "#FFFFFF"

        // Deep neutral base — flat colours only, no tints or gradients
        background: dark ? "#11151D" : "#F2F4F7"
        backgroundSecondary: dark ? Qt.alpha("#FFFFFF", 0.055) : Qt.alpha("#000000", 0.045)
        card: dark ? Qt.alpha("#FFFFFF", 0.065) : Qt.alpha("#FFFFFF", 0.72)
        cardBorder: dark ? Qt.alpha("#FFFFFF", 0.10) : Qt.alpha("#000000", 0.075)
        border: dark ? Qt.alpha("#FFFFFF", 0.16) : Qt.alpha("#000000", 0.11)
        divider: dark ? Qt.alpha("#FFFFFF", 0.085) : Qt.alpha("#000000", 0.07)

        hover: dark ? Qt.alpha("#FFFFFF", 0.09) : Qt.alpha("#000000", 0.05)
        pressed: dark ? Qt.alpha("#FFFFFF", 0.055) : Qt.alpha("#000000", 0.035)
        // Follows the accent — including the wallpaper-sampled one
        selected: Qt.alpha(colors.accent, dark ? 0.22 : 0.16)

        control: dark ? Qt.alpha("#FFFFFF", 0.075) : Qt.alpha("#FFFFFF", 0.82)
        controlHover: dark ? Qt.alpha("#FFFFFF", 0.12) : Qt.alpha("#F8FAFC", 0.94)
        controlPressed: dark ? Qt.alpha("#FFFFFF", 0.055) : Qt.alpha("#F1F5F9", 0.78)
        controlBorder: dark ? Qt.alpha("#FFFFFF", 0.11) : Qt.alpha("#000000", 0.09)

        smoke: Qt.alpha("#000000", 0.45)
    }

    bar {
        // The bar layout paints the shared translucent glass island.
        background: "transparent"
        border: "transparent"

        // One family everywhere: Google Sans for text, Material Symbols
        // Rounded for every glyph — the widgets, the drawer, the popouts,
        // the hover tips and the menus all resolve through these.
        font.family: "Google Sans"
        font.pixelSize: 13
        font.weight: Font.Normal
        font.letterSpacing: 0.3

        iconFont.family: "Material Symbols Rounded"
        iconFont.pixelSize: 16
    }

    popup {
        // Semi-transparent glass shared by menus, hover popouts and drawers.
        // The bar and native popup windows use the same surface family.
        // Exact shared glass surface used by the visible bar and Control Center.
        background: Qt.alpha(colors.background, 0.70)
        border: colors.border
        radius: 18
        gap: 8
        // YASBElestia's tempo: quick, flat fades — the big motion belongs to the
        // popouts and the edge drawer
        openDuration: 180
        closeDuration: 140

        font.family: "Google Sans"
        font.pixelSize: 13

        iconFont.family: "Material Symbols Rounded"
    }

    menu {
        // Menus use the same material as the bar and its popout panels.
        background: premiumTheme.popup.background
        border: colors.border
        radius: 14
        // One tempo with popups and morphs
        openDuration: 150

        font.family: "Google Sans"
        font.pixelSize: 13
    }
}
