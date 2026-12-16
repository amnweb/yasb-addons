pragma Singleton

import QtQuick
import Yasb
import Yasb.Common

// The Powerline config's colour schemes and segment style, shared by its theme, its layout and its widgets on every
// bar. The scheme, separator, spacing, bar style and window manager picked in the control center are kept in this
// kit's data folder.
// YASB reads this file once: restart YASB after you change it.
//
// A scheme's `segments` are the segment colours by tone, from the bar's outer ends inwards, and `inks` the text on
// each. To add a scheme, copy one below and give it a new id.
QtObject {
    id: powerline

    readonly property var schemes: [
        {
            id: "classic", name: "Classic", dark: true,
            base: "#1c1c1c", mantle: "#232323", surface: "#303030", overlay: "#4a4a4a",
            text: "#eeeeee", subtext: "#bcbcbc", muted: "#808080",
            accent: "#afd700", onAccent: "#005f00", success: "#87d75f", warning: "#ffaf00", critical: "#ff5f5f",
            segments: ["#afd700", "#767676", "#5f5f5f", "#4e4e4e", "#424242", "#363636", "#0087af"],
            inks: ["#005f00", "#ffffff", "#f0f0f0", "#e4e4e4", "#d0d0d0", "#c6c6c6", "#ffffff"]
        },
        {
            id: "rainbow", name: "Rainbow", dark: true,
            base: "#1e2127", mantle: "#21252b", surface: "#2c313a", overlay: "#3e4451",
            text: "#dcdfe4", subtext: "#abb2bf", muted: "#5c6370",
            accent: "#61afef", onAccent: "#1e2127", success: "#98c379", warning: "#e5c07b", critical: "#e06c75",
            segments: ["#c678dd", "#61afef", "#56b6c2", "#98c379", "#e5c07b", "#d19a66", "#e06c75"],
            inks: ["#1e2127", "#1e2127", "#1e2127", "#1e2127", "#1e2127", "#1e2127", "#1e2127"]
        },
        {
            id: "mocha", name: "Mocha", dark: true,
            base: "#1e1e2e", mantle: "#181825", surface: "#313244", overlay: "#45475a",
            text: "#cdd6f4", subtext: "#bac2de", muted: "#7f849c",
            accent: "#cba6f7", onAccent: "#11111b", success: "#a6e3a1", warning: "#f9e2af", critical: "#f38ba8",
            segments: ["#cba6f7", "#89b4fa", "#74c7ec", "#a6e3a1", "#f9e2af", "#fab387", "#f5c2e7"],
            inks: ["#11111b", "#11111b", "#11111b", "#11111b", "#11111b", "#11111b", "#11111b"]
        },
        {
            id: "nord", name: "Nord", dark: true,
            base: "#2e3440", mantle: "#2b303b", surface: "#3b4252", overlay: "#4c566a",
            text: "#eceff4", subtext: "#d8dee9", muted: "#7b88a1",
            accent: "#88c0d0", onAccent: "#2e3440", success: "#a3be8c", warning: "#ebcb8b", critical: "#bf616a",
            segments: ["#88c0d0", "#81a1c1", "#5e81ac", "#4c566a", "#434c5e", "#3b4252", "#b48ead"],
            inks: ["#2e3440", "#2e3440", "#eceff4", "#eceff4", "#e5e9f0", "#d8dee9", "#2e3440"]
        },
        {
            id: "gruvbox", name: "Gruvbox", dark: true,
            base: "#282828", mantle: "#1d2021", surface: "#3c3836", overlay: "#504945",
            text: "#ebdbb2", subtext: "#d5c4a1", muted: "#928374",
            accent: "#fe8019", onAccent: "#282828", success: "#b8bb26", warning: "#fabd2f", critical: "#fb4934",
            segments: ["#d65d0e", "#d79921", "#689d6a", "#458588", "#665c54", "#504945", "#b16286"],
            inks: ["#fbf1c7", "#fbf1c7", "#fbf1c7", "#fbf1c7", "#ebdbb2", "#ebdbb2", "#fbf1c7"]
        },
        {
            id: "tokyo", name: "Tokyo Night", dark: true,
            base: "#1a1b26", mantle: "#16161e", surface: "#24283b", overlay: "#414868",
            text: "#c0caf5", subtext: "#a9b1d6", muted: "#565f89",
            accent: "#7aa2f7", onAccent: "#15161e", success: "#9ece6a", warning: "#e0af68", critical: "#f7768e",
            segments: ["#7aa2f7", "#3d59a1", "#394b70", "#3b4261", "#2f3549", "#292e42", "#bb9af7"],
            inks: ["#15161e", "#c0caf5", "#c0caf5", "#c0caf5", "#a9b1d6", "#a9b1d6", "#15161e"]
        },
        {
            id: "dracula", name: "Dracula", dark: true,
            base: "#282a36", mantle: "#21222c", surface: "#343746", overlay: "#44475a",
            text: "#f8f8f2", subtext: "#d6d6cf", muted: "#6272a4",
            accent: "#bd93f9", onAccent: "#282a36", success: "#50fa7b", warning: "#f1fa8c", critical: "#ff5555",
            segments: ["#bd93f9", "#ff79c6", "#6272a4", "#4d5168", "#44475a", "#3a3c4e", "#50fa7b"],
            inks: ["#282a36", "#282a36", "#f8f8f2", "#f8f8f2", "#f8f8f2", "#e9e9e4", "#282a36"]
        },
        {
            id: "latte", name: "Latte", dark: false,
            base: "#eff1f5", mantle: "#e6e9ef", surface: "#dce0e8", overlay: "#bcc0cc",
            text: "#4c4f69", subtext: "#5c5f77", muted: "#8c8fa1",
            accent: "#8839ef", onAccent: "#eff1f5", success: "#40a02b", warning: "#df8e1d", critical: "#d20f39",
            segments: ["#8839ef", "#1e66f5", "#209fb5", "#40a02b", "#df8e1d", "#fe640b", "#ea76cb"],
            inks: ["#eff1f5", "#eff1f5", "#eff1f5", "#eff1f5", "#303446", "#303446", "#303446"]
        }
    ]
    // How two segments meet: "arrow", "round", "slant" or "block"
    readonly property var separators: [
        { id: "arrow", name: "Arrow" },
        { id: "round", name: "Round" },
        { id: "slant", name: "Slant" },
        { id: "block", name: "Block" }
    ]
    // How the bar sits on the screen: floating clear of its edges, or running the whole edge
    readonly property var barStyles: [
        { id: "floating", name: "Floating" },
        { id: "full", name: "Full width" }
    ]
    // Where the workspaces segment gets its workspaces
    readonly property var windowManagers: [
        { id: "windows", name: "Windows" },
        { id: "komorebi", name: "Komorebi" },
        { id: "glazewm", name: "GlazeWM" }
    ]

    // The picks, until the control center saves others
    property string schemeId: "classic"
    property string separator: "arrow"
    // A thin gap between segments, so the bar shows between them; block segments always have it
    property bool spaced: false
    property string windowManager: "windows"
    property string barStyle: "floating"
    // The bar runs the whole edge, and its segments fill it from end to end and top to bottom
    readonly property bool fullWidth: barStyle === "full"

    // Pixels between the bar's top and bottom and its segments; the layout pads the bar's ends by the same
    property int inset: 3
    // Pixels between a floating bar and the screen's edge it's on, and between its ends and the screen's sides. The
    // first is part of config.yaml's thickness, which a full-width bar fills
    property int floatGap: 4
    property int floatSide: 8
    // Corner radius of the segments at the bar's two ends
    property real capRadius: 7
    // Corner radius of block segments
    property real blockRadius: 5
    // Pixels between segments while spaced
    property int gapSize: 3
    // How far a point reaches into the next segment, times the segment's height, for each separator
    readonly property var depthRatios: ({ arrow: 0.46, round: 0.38, slant: 0.5, block: 0 })
    // How much lighter the top of a segment is than its bottom, 0 for flat segments
    property real gloss: 0.07
    // The font of the bar's labels and of the popups: JetBrains Mono when it's installed, otherwise Cascadia Mono,
    // which comes with Windows 11
    property string fontFamily: Qt.fontFamilies().includes("JetBrains Mono") ? "JetBrains Mono" : "Cascadia Mono"

    readonly property var scheme: schemes.find(entry => entry.id === schemeId) ?? schemes[0]
    readonly property int gap: gapFor(separator)

    readonly property DataFolder dataFolder: DataFolder {}
    readonly property string file: dataFolder.file("powerline.json")

    function gapFor(style: string): int {
        return spaced || style === "block" ? gapSize : 0
    }

    function depth(height: real, style: string): real {
        return Math.round(height * (depthRatios[style] ?? 0))
    }

    function wrap(list: var, tone: int): var {
        return list[((tone % list.length) + list.length) % list.length]
    }

    // The colour of a segment of this tone, and of the text on it
    function fill(tone: int): color {
        return wrap(scheme.segments, tone)
    }

    function ink(tone: int): color {
        return wrap(scheme.inks, tone)
    }

    function setScheme(id: string) {
        schemeId = id
        save()
    }

    function setSeparator(id: string) {
        separator = id
        save()
    }

    function setSpaced(on: bool) {
        spaced = on
        save()
    }

    function setBarStyle(id: string) {
        barStyle = id
        save()
    }

    function setWindowManager(id: string) {
        windowManager = id
        save()
    }

    function save() {
        FileStore.write(file, JSON.stringify({
            scheme: schemeId,
            separator: separator,
            spaced: spaced,
            barStyle: barStyle,
            windowManager: windowManager
        }, null, 2))
    }

    Component.onCompleted: {
        const text = FileStore.read(file)
        if (!text)
            return
        try {
            const saved = JSON.parse(text)
            if (schemes.some(entry => entry.id === saved.scheme))
                schemeId = saved.scheme
            if (separators.some(entry => entry.id === saved.separator))
                separator = saved.separator
            spaced = saved.spaced === true
            if (barStyles.some(entry => entry.id === saved.barStyle))
                barStyle = saved.barStyle
            if (windowManagers.some(entry => entry.id === saved.windowManager))
                windowManager = saved.windowManager
        } catch (error) {
            console.warn(`Powerline: ${file} is not valid JSON, using the defaults`)
        }
    }
}
