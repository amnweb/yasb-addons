pragma ComponentBehavior: Bound

import QtQuick
import Yasb
import Yasb.Themes

// Purrlescence: Catppuccin for YASB 3, in all four flavors and any of the 14 accents. Its options are read from the
// config's settings file, <config id>.json in Prefs' data folder, %LOCALAPPDATA%\YASB\data\avodahrwx.prefs, which
// updates of Purrlescence or of a config never touch. The config id is the id in the config folder's manifest.json,
// avodahrwx.catelier for Catelier, or "config" when there's none. PrefsReader.qml, from Prefs, reads it. Purrlescence
// keeps its options in a section of its own, and only the ones you change:
//
//   { "avodahrwx.purrlescence": { "accent": "blue", "barBorder": "accent" } }
//
// The theme reads the file when it loads. After editing it by hand, run `yasbc reload`. The Prefs widget
// (avodahrwx.prefs) shows these options, from prefsItems, and applies its changes at once, through prefsReload().
// A theme of your own that wraps Purrlescence can set the options in QML instead, and what it sets wins over the file:
//
//   import "avodahrwx.purrlescence"
//
//   Purrlescence {
//       accent: "blue"
//   }
//
// The palettes are Catppuccin's, from https://github.com/catppuccin/palette (MIT).
Theme {
    id: purr

    // "auto" follows Windows: darkFlavor in dark mode, Latte in light mode. Or "latte", "frappe", "macchiato" or "mocha"
    property string flavor: setting("flavor", "auto")
    property string darkFlavor: setting("darkFlavor", "mocha")
    // rosewater, flamingo, pink, mauve, red, maroon, peach, yellow, green, teal, sky, sapphire, blue or lavender
    property string accent: setting("accent", "mauve")
    // How much of the blurred desktop shows through: "off", "subtle", "medium" or "strong". Needs backdrop: true on the
    // bar in config.yaml, and Windows' transparency effects
    property string translucency: setting("translucency", "off")
    // Corner radius in pixels: 0 is square, 8 the default, 16 or more very round
    property real radius: setting("radius", 8)
    // "relaxed" (the default) or "compact": the space between and inside items
    property string density: setting("density", "relaxed")
    // A 1 px line round the bar: "muted" (surface1, the default), "accent" or "none"
    property string barBorder: setting("barBorder", "muted")

    // The name of this theme's section in the settings file
    readonly property string prefsId: "avodahrwx.purrlescence"
    // This theme's section, read when the theme loads and again by prefsReload()
    readonly property PrefsReader stored: PrefsReader {
        id: reader

        addon: purr.prefsId
    }
    // The config's settings file. Set it only to read another file, such as in a test
    property alias settingsFile: reader.file
    readonly property var prefsValues: stored.values

    // The options as the Prefs widget shows them, under this title. Each accent's swatch is in the flavor in use
    readonly property string prefsTitle: "Purrlescence"
    readonly property var prefsItems: {
        const accents = [["rosewater", "Rosewater"], ["flamingo", "Flamingo"], ["pink", "Pink"], ["mauve", "Mauve"],
            ["red", "Red"], ["maroon", "Maroon"], ["peach", "Peach"], ["yellow", "Yellow"], ["green", "Green"],
            ["teal", "Teal"], ["sky", "Sky"], ["sapphire", "Sapphire"], ["blue", "Blue"], ["lavender", "Lavender"]]
        const choices = pairs => pairs.map(([value, label]) => ({ value: value, label: label }))
        return [
            { section: qsTr("Colors"), label: qsTr("Flavor"), key: "flavor", type: "choice", default: "auto",
              choices: choices([["auto", qsTr("Auto")], ["latte", "Latte"], ["frappe", "Frappé"],
                  ["macchiato", "Macchiato"], ["mocha", "Mocha"]]) },
            { label: qsTr("Dark flavor"), hint: qsTr("What Auto uses in dark mode"), key: "darkFlavor",
              type: "choice", default: "mocha",
              choices: choices([["mocha", "Mocha"], ["macchiato", "Macchiato"], ["frappe", "Frappé"]]) },
            { label: qsTr("Accent"), key: "accent", type: "choice", default: "mauve",
              choices: accents.map(([value, label]) => ({ value: value, label: label,
                  color: purr.flavorPalette[value] ?? "" })) },
            { label: qsTr("Translucency"), key: "translucency", type: "choice", default: "off",
              choices: choices([["off", qsTr("Off")], ["subtle", qsTr("Subtle")], ["medium", qsTr("Medium")],
                  ["strong", qsTr("Strong")]]) },
            { section: qsTr("Bar"), label: qsTr("Corners"), key: "radius", type: "number", min: 0, max: 20, step: 2,
              unit: "px", default: 8 },
            { label: qsTr("Density"), key: "density", type: "choice", default: "relaxed",
              choices: choices([["relaxed", qsTr("Relaxed")], ["compact", qsTr("Compact")]]) },
            { label: qsTr("Border"), key: "barBorder", type: "choice", default: "muted",
              choices: choices([["none", qsTr("None")], ["muted", qsTr("Muted")], ["accent", qsTr("Accent")]]) },
        ]
    }

    // Reads the settings file again, for the Prefs widget after it saves the file
    function prefsReload() {
        stored.reload()
    }

    // An option from the file, or the default when the file doesn't set it or sets it to a value of another type
    function setting(name: string, fallback: var): var {
        const value = prefsValues[name]
        return typeof value === typeof fallback ? value : fallback
    }

    readonly property var palettes: ({
        latte: {
            rosewater: "#dc8a78", flamingo: "#dd7878", pink: "#ea76cb", mauve: "#8839ef", red: "#d20f39", maroon: "#e64553",
            peach: "#fe640b", yellow: "#df8e1d", green: "#40a02b", teal: "#179299", sky: "#04a5e5", sapphire: "#209fb5",
            blue: "#1e66f5", lavender: "#7287fd", text: "#4c4f69", subtext1: "#5c5f77", subtext0: "#6c6f85", overlay2: "#7c7f93",
            overlay1: "#8c8fa1", overlay0: "#9ca0b0", surface2: "#acb0be", surface1: "#bcc0cc", surface0: "#ccd0da", base: "#eff1f5",
            mantle: "#e6e9ef", crust: "#dce0e8",
        },
        frappe: {
            rosewater: "#f2d5cf", flamingo: "#eebebe", pink: "#f4b8e4", mauve: "#ca9ee6", red: "#e78284", maroon: "#ea999c",
            peach: "#ef9f76", yellow: "#e5c890", green: "#a6d189", teal: "#81c8be", sky: "#99d1db", sapphire: "#85c1dc",
            blue: "#8caaee", lavender: "#babbf1", text: "#c6d0f5", subtext1: "#b5bfe2", subtext0: "#a5adce", overlay2: "#949cbb",
            overlay1: "#838ba7", overlay0: "#737994", surface2: "#626880", surface1: "#51576d", surface0: "#414559", base: "#303446",
            mantle: "#292c3c", crust: "#232634",
        },
        macchiato: {
            rosewater: "#f4dbd6", flamingo: "#f0c6c6", pink: "#f5bde6", mauve: "#c6a0f6", red: "#ed8796", maroon: "#ee99a0",
            peach: "#f5a97f", yellow: "#eed49f", green: "#a6da95", teal: "#8bd5ca", sky: "#91d7e3", sapphire: "#7dc4e4",
            blue: "#8aadf4", lavender: "#b7bdf8", text: "#cad3f5", subtext1: "#b8c0e0", subtext0: "#a5adcb", overlay2: "#939ab7",
            overlay1: "#8087a2", overlay0: "#6e738d", surface2: "#5b6078", surface1: "#494d64", surface0: "#363a4f", base: "#24273a",
            mantle: "#1e2030", crust: "#181926",
        },
        mocha: {
            rosewater: "#f5e0dc", flamingo: "#f2cdcd", pink: "#f5c2e7", mauve: "#cba6f7", red: "#f38ba8", maroon: "#eba0ac",
            peach: "#fab387", yellow: "#f9e2af", green: "#a6e3a1", teal: "#94e2d5", sky: "#89dceb", sapphire: "#74c7ec",
            blue: "#89b4fa", lavender: "#b4befe", text: "#cdd6f4", subtext1: "#bac2de", subtext0: "#a6adc8", overlay2: "#9399b2",
            overlay1: "#7f849c", overlay0: "#6c7086", surface2: "#585b70", surface1: "#45475a", surface0: "#313244", base: "#1e1e2e",
            mantle: "#181825", crust: "#11111b",
        },
    })

    readonly property var accents: ["rosewater", "flamingo", "pink", "mauve", "red", "maroon", "peach", "yellow",
        "green", "teal", "sky", "sapphire", "blue", "lavender"]

    // How much of each surface's color stays over the blurred desktop
    readonly property var glassLevels: ({
        off: { bar: 1, pill: 1, popup: 1 },
        subtle: { bar: 0.6, pill: 0.8, popup: 0.95 },
        medium: { bar: 0.4, pill: 0.7, popup: 0.95 },
        strong: { bar: 0.2, pill: 0.6, popup: 0.95 },
    })

    // Spacing in pixels for each density
    readonly property var densities: ({
        relaxed: {
            pillGap: 8, pillPadding: 6, iconPillPadding: 10, widgetSpacing: 12, rowSpacing: 8, popupPadding: 12,
            workspacePaddingX: 8, workspacePaddingY: 4, workspaceSpacing: 4,
        },
        compact: {
            pillGap: 6, pillPadding: 4, iconPillPadding: 8, widgetSpacing: 8, rowSpacing: 4, popupPadding: 8,
            workspacePaddingX: 6, workspacePaddingY: 2, workspaceSpacing: 2,
        },
    })

    // A named flavor wins; "auto" (or anything else) follows Windows: darkFlavor in dark mode, Latte in light mode
    function resolveFlavor(name: string, darkName: string, isDark: bool): string {
        const names = ["latte", "frappe", "macchiato", "mocha"]
        if (names.indexOf(name) >= 0)
            return name
        if (!isDark)
            return "latte"
        return names.indexOf(darkName) >= 0 ? darkName : "mocha"
    }

    function hexByte(value: real): string {
        const text = Math.round(Math.max(0, Math.min(255, value))).toString(16)
        return text.length === 1 ? "0" + text : text
    }

    // The color `amount` of the way from one "#rrggbb" color to another
    function mix(from: string, to: string, amount: real): string {
        let result = "#"
        for (const start of [1, 3, 5]) {
            const a = parseInt(from.substr(start, 2), 16)
            const b = parseInt(to.substr(start, 2), 16)
            result += hexByte(a + (b - a) * amount)
        }
        return result
    }

    // "#rrggbb" with an alpha from 0 to 1, as Qt's "#aarrggbb"
    function withAlpha(color: string, alpha: real): string {
        return "#" + hexByte(alpha * 255) + color.substr(1)
    }

    // Which palette color plays each role. Latte trades shades for contrast: its dim grays are too faint on a light
    // background, so each text level is one step darker and the surfaces are the lightest shades.
    function makeRoles(p: var, light: bool, accentName: string, glass: var): var {
        const surface = light ? p.base : p.mantle
        return {
            text: p.text,
            textSecondary: light ? p.subtext1 : p.subtext0,
            textTertiary: light ? p.subtext0 : p.overlay1,
            textDisabled: light ? p.overlay2 : p.overlay0,
            textOnAccent: light ? p.base : p.crust,
            background: surface,
            backgroundSecondary: light ? p.mantle : p.crust,
            card: light ? p.mantle : withAlpha(p.surface0, 0.5),
            cardBorder: light ? withAlpha(p.surface0, 0.6) : withAlpha(p.crust, 0.5),
            border: p.surface0,
            divider: light ? p.surface0 : withAlpha(p.surface1, 0.6),
            hover: light ? withAlpha(p.surface0, 0.6) : withAlpha(p.surface1, 0.5),
            pressed: light ? withAlpha(p.surface0, 0.4) : withAlpha(p.surface1, 0.3),
            selected: light ? withAlpha(p.surface0, 0.7) : withAlpha(p.surface1, 0.5),
            control: light ? p.mantle : withAlpha(p.surface0, 0.8),
            controlHover: light ? p.crust : withAlpha(p.surface1, 0.8),
            controlPressed: withAlpha(p.surface0, 0.5),
            controlBorder: light ? withAlpha(p.surface1, 0.6) : withAlpha(p.surface2, 0.4),
            smoke: light ? withAlpha(p.text, 0.25) : withAlpha(p.crust, 0.4),
            accent: p[accents.indexOf(accentName) >= 0 ? accentName : "mauve"],
            success: p.green,
            warning: p.peach,
            critical: p.red,
            bar: withAlpha(p.crust, glass.bar),
            // Dark flavors: surface0 at 45% over crust, as one color so the pill can be see-through on its own
            pill: withAlpha(light ? p.base : mix(p.crust, p.surface0, 0.45), glass.pill),
            popup: withAlpha(surface, glass.popup),
            menu: surface,
        }
    }

    // Sizes from the radius and density. Pills get 3/4 of the radius and items inside them half, so the shapes stay in
    // proportion; the layout keeps a pill's radius to half its height.
    function makeMetrics(r: real, densityName: string): var {
        const corner = Math.max(0, Number(r) || 0)
        const spacing = densities[densityName] ?? densities.relaxed
        const result = { radius: corner, pillRadius: corner * 0.75, itemRadius: corner / 2,
            compact: densityName === "compact", pillInset: 4 }
        for (const key in spacing)
            result[key] = spacing[key]
        return result
    }

    readonly property string flavorName: resolveFlavor(flavor, darkFlavor, dark)
    readonly property var flavorPalette: palettes[flavorName]
    readonly property var roles: makeRoles(flavorPalette, flavorName === "latte", accent,
        glassLevels[translucency] ?? glassLevels.off)
    readonly property var metrics: makeMetrics(radius, density)
    readonly property color barBorderColor: barBorder === "accent" ? roles.accent : flavorPalette.surface1
    // Inter when it's installed, otherwise the font that ships with Windows 11
    readonly property string fontFamily: Qt.fontFamilies().indexOf("Inter") >= 0 ? "Inter" : "Segoe UI Variable Text"

    // Values Theme has no place for, read by the Taboret layout and Catelier's widgets as theme["purrlescence"]
    readonly property QtObject purrlescence: QtObject {
        readonly property string flavor: purr.flavorName
        readonly property var palette: purr.flavorPalette
        readonly property color pill: purr.roles.pill
        readonly property real radius: purr.metrics.radius
        readonly property real pillRadius: purr.metrics.pillRadius
        readonly property real itemRadius: purr.metrics.itemRadius
        readonly property bool compact: purr.metrics.compact
        readonly property int pillInset: purr.metrics.pillInset
        readonly property int pillGap: purr.metrics.pillGap
        readonly property int pillPadding: purr.metrics.pillPadding
        readonly property int iconPillPadding: purr.metrics.iconPillPadding
        readonly property int widgetSpacing: purr.metrics.widgetSpacing
        readonly property int rowSpacing: purr.metrics.rowSpacing
        readonly property int popupPadding: purr.metrics.popupPadding
        readonly property int workspacePaddingX: purr.metrics.workspacePaddingX
        readonly property int workspacePaddingY: purr.metrics.workspacePaddingY
        readonly property int workspaceSpacing: purr.metrics.workspaceSpacing
        // The bar's outline; its color is bar.border
        readonly property int barBorderWidth: purr.barBorder === "none" ? 0 : 1
    }

    colors {
        text: purr.roles.text
        textSecondary: purr.roles.textSecondary
        textTertiary: purr.roles.textTertiary
        textDisabled: purr.roles.textDisabled
        textOnAccent: purr.roles.textOnAccent
        background: purr.roles.background
        backgroundSecondary: purr.roles.backgroundSecondary
        card: purr.roles.card
        cardBorder: purr.roles.cardBorder
        border: purr.roles.border
        divider: purr.roles.divider
        hover: purr.roles.hover
        pressed: purr.roles.pressed
        selected: purr.roles.selected
        control: purr.roles.control
        controlHover: purr.roles.controlHover
        controlPressed: purr.roles.controlPressed
        controlBorder: purr.roles.controlBorder
        smoke: purr.roles.smoke
        accent: purr.roles.accent
        success: purr.roles.success
        warning: purr.roles.warning
        critical: purr.roles.critical
    }

    bar {
        background: purr.roles.bar
        border: purr.barBorderColor
        font.family: purr.fontFamily
        font.pixelSize: 13
        font.weight: Font.Medium
        // Tabular figures, so numbers on the bar keep their width as they change
        font.features: { "tnum": 1 }
    }

    popup {
        background: purr.roles.popup
        border: purr.roles.border
        radius: purr.metrics.radius
        font.family: purr.fontFamily
    }

    menu {
        background: purr.roles.menu
        border: purr.roles.border
        radius: purr.metrics.radius
        font.family: purr.fontFamily
    }
}
