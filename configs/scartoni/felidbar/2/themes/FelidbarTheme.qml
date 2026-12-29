import QtQuick
import Yasb.Themes
import "ColorSchemes"

Theme {
    id: catppuccin

    readonly property Theme windowsTheme: Theme {}
    readonly property var nativeColors: windowsTheme.colors
    readonly property bool previewingAccent: !!ColorSchemes.accentPreview
    readonly property bool useMaterialYou: !previewingAccent && ColorSchemes.materialYouEnabled === true && !!ColorSchemes.wallpaperPalettes
    readonly property bool materialYouDark: ColorSchemes.options.materialYouVariant === "auto"
        ? dark : ColorSchemes.options.materialYouVariant === "dark"
    readonly property var activeScheme: useMaterialYou
        ? ColorSchemes.wallpaperPalettes[materialYouDark ? "dark" : "light"] : ColorSchemes.activePalette
    readonly property var popupCornerRadius: ColorSchemes.options.popupRadius
    readonly property bool useWindowsColors: !previewingAccent && !useMaterialYou && ColorSchemes.mode === "system"
    readonly property bool useSystemAccent: useWindowsColors || (!previewingAccent && !useMaterialYou && ColorSchemes.options.systemAccent)
    readonly property color paletteAccent: useSystemAccent ? system.accent : activeScheme.accent
    readonly property color processorAccent: useWindowsColors ? colors.accent : activeScheme.blue
    readonly property color weatherAccent: useWindowsColors ? colors.accent : activeScheme.sky
    readonly property color clockAccent: useWindowsColors ? colors.accent : activeScheme.mauve
    readonly property bool popupOutline: ColorSchemes.options.popupOutline

    function windowsSurface(overlay: color): color {
        return Qt.tint(nativeColors.background, overlay)
    }

    function linearChannel(channel: real): real {
        return channel <= 0.04045 ? channel / 12.92 : Math.pow((channel + 0.055) / 1.055, 2.4)
    }

    function luminance(ink: color): real {
        return 0.2126 * linearChannel(ink.r)
            + 0.7152 * linearChannel(ink.g)
            + 0.0722 * linearChannel(ink.b)
    }

    function contrastRatio(first: color, second: color): real {
        const a = luminance(first)
        const b = luminance(second)
        return (Math.max(a, b) + 0.05) / (Math.min(a, b) + 0.05)
    }

    function contrastingText(fill: color): color {
        return luminance(fill) >= 0.179 ? "#000000" : "#ffffff"
    }

    function readableText(ink: color, fill: color): color {
        return contrastRatio(ink, fill) >= 4.5 ? ink : contrastingText(fill)
    }

    function adjustContrast(value: color, against: color, toward: color): color {
        if (contrastRatio(value, against) >= 4.5)
            return value
        let low = 0
        let high = 1
        for (let step = 0; step < 8; ++step) {
            const middle = (low + high) / 2
            // Leave a small margin for rounding during rendering.
            if (contrastRatio(Qt.tint(value, Qt.alpha(toward, middle)), against) >= 4.55)
                high = middle
            else
                low = middle
        }
        return Qt.tint(value, Qt.alpha(toward, high))
    }

    function barSurface(fill: color): color {
        const extreme = contrastingText(colors.text)
        return adjustContrast(fill, colors.accent, extreme)
    }

    function cardInk(value: color): color {
        const fill = activeScheme.surface0
        return adjustContrast(value, fill, contrastingText(fill))
    }

    colors {
        text: catppuccin.useWindowsColors ? catppuccin.nativeColors.text : catppuccin.cardInk(catppuccin.activeScheme.text)
        textSecondary: catppuccin.useWindowsColors ? catppuccin.nativeColors.textSecondary : catppuccin.cardInk(catppuccin.activeScheme.subtext)
        textTertiary: catppuccin.useWindowsColors ? catppuccin.nativeColors.textTertiary : Qt.alpha(catppuccin.activeScheme.subtext, 0.7)
        textDisabled: catppuccin.useWindowsColors ? catppuccin.nativeColors.textDisabled : Qt.alpha(catppuccin.activeScheme.text, 0.38)
        textOnAccent: catppuccin.useSystemAccent ? catppuccin.contrastingText(catppuccin.colors.accent)
            : catppuccin.readableText(catppuccin.activeScheme.onAccent, catppuccin.colors.accent)
        background: catppuccin.useWindowsColors ? catppuccin.nativeColors.background : catppuccin.activeScheme.base
        backgroundSecondary: catppuccin.useWindowsColors ? catppuccin.windowsSurface(catppuccin.nativeColors.backgroundSecondary) : catppuccin.activeScheme.mantle
        card: catppuccin.useWindowsColors ? catppuccin.windowsSurface(catppuccin.nativeColors.card) : catppuccin.activeScheme.surface0
        cardBorder: catppuccin.useWindowsColors ? catppuccin.nativeColors.border : catppuccin.activeScheme.surface1
        border: catppuccin.useWindowsColors ? catppuccin.nativeColors.border : catppuccin.activeScheme.surface0
        divider: catppuccin.useWindowsColors ? catppuccin.nativeColors.divider : Qt.alpha(catppuccin.activeScheme.surface1, 0.6)
        hover: catppuccin.useWindowsColors ? catppuccin.windowsSurface(catppuccin.nativeColors.hover)
            : catppuccin.activeScheme.hover ?? catppuccin.activeScheme.surface0
        pressed: catppuccin.useWindowsColors ? catppuccin.nativeColors.pressed : Qt.alpha(catppuccin.activeScheme.text, 0.12)
        selected: catppuccin.useWindowsColors ? catppuccin.nativeColors.selected : Qt.alpha(catppuccin.activeScheme.text, 0.1)
        control: catppuccin.useWindowsColors ? catppuccin.windowsSurface(catppuccin.nativeColors.control) : catppuccin.activeScheme.surface0
        controlHover: catppuccin.useWindowsColors ? catppuccin.windowsSurface(catppuccin.nativeColors.controlHover)
            : catppuccin.activeScheme.hover ?? catppuccin.activeScheme.surface1
        controlPressed: catppuccin.useWindowsColors ? catppuccin.windowsSurface(catppuccin.nativeColors.controlPressed) : catppuccin.activeScheme.surface2
        controlBorder: catppuccin.useWindowsColors ? catppuccin.nativeColors.controlBorder : Qt.alpha(catppuccin.activeScheme.surface1, 0.5)
        smoke: catppuccin.useWindowsColors ? catppuccin.nativeColors.smoke : Qt.alpha(catppuccin.activeScheme.crust, 0.45)
        accent: {
            // An accent too close to the bar's lightness cannot be fixed by the surface alone.
            const surfaceLimit = catppuccin.contrastingText(catppuccin.colors.text)
            return catppuccin.adjustContrast(catppuccin.paletteAccent, surfaceLimit,
                catppuccin.contrastingText(surfaceLimit))
        }
        success: catppuccin.useWindowsColors ? catppuccin.nativeColors.success : catppuccin.activeScheme.green
        warning: catppuccin.useWindowsColors ? catppuccin.nativeColors.warning : catppuccin.activeScheme.yellow
        critical: catppuccin.useWindowsColors ? catppuccin.nativeColors.critical : catppuccin.activeScheme.red
    }

    bar {
        background: colors.background
        border: colors.border
        font.family: "Segoe UI Variable"
        font.pixelSize: 12
        font.weight: 600
        iconFont.family: "Material Symbols Rounded"
        iconFont.pixelSize: 18
        iconFont.weight: 400
        iconFont.variableAxes: ({ "opsz": 20, "wght": 450 })
    }

    popup {
        background: colors.background
        border: colors.border
        radius: 6
        gap: 6
        openDuration: 180
        closeDuration: 140
        font.family: "Segoe UI Variable"
        font.pixelSize: 13
        iconFont.family: catppuccin.bar.iconFont.family
        iconFont.weight: catppuccin.bar.iconFont.weight
        iconFont.variableAxes: catppuccin.bar.iconFont.variableAxes
    }

    menu {
        background: colors.background
        border: colors.border
        radius: 6
        font.family: "Segoe UI Variable"
        font.pixelSize: 12
        openDuration: 150
    }
}
