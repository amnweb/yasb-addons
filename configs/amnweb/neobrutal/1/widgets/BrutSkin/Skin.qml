pragma Singleton
import QtQuick
import Yasb
import Yasb.Common

// The color sets and the one in use, shared by the theme, the layout and the widgets on every screen.
// To add one, copy a block below and give it a new id. YASB reads this file once: restart it after a change.
// "text" is for the paper and neutral buttons, "onFill" for the colored fills, "ink" for outlines and shadows.
QtObject {
    id: skin

    readonly property var themes: [
        {
            id: "paper", name: "Paper",
            paper: "#F8EEE2", face: "#FFFAF3", inset: "#EEDFCF", ink: "#15110E",
            text: "#15110E", secondary: "#453D36", tertiary: "#756A61", disabled: "#A89C92", onFill: "#15110E",
            accent: "#8FBBFF", highlight: "#FFE08A", pressed: "#FFCF4D",
            success: "#2F7A34", warning: "#945F00", critical: "#C0362C",
            slab: "#FF7A45", yellow: "#FFD24A", pink: "#FFB7CD", green: "#B4EA9F", purple: "#CDBBFF", coral: "#FF9D8C",
            tray: "#35302B", trayText: "#F8EEE2"
        },
        {
            id: "night", name: "Night",
            paper: "#34313E", face: "#474351", inset: "#292732", ink: "#0C0B10",
            text: "#F7F1E8", secondary: "#D8D2DD", tertiary: "#ADA6B7", disabled: "#7C7688", onFill: "#15110E",
            accent: "#8FBBFF", highlight: "#5D586B", pressed: "#69637A",
            success: "#8CE99A", warning: "#FFD43B", critical: "#FF8A80",
            slab: "#C4F042", yellow: "#FFD24A", pink: "#FF9EC4", green: "#9FE88D", purple: "#C3ADFF", coral: "#FF9485",
            tray: "#1E1C25", trayText: "#F7F1E8"
        },
        {
            id: "mint", name: "Mint",
            paper: "#E2F6E9", face: "#FFFFFF", inset: "#C8EBD4", ink: "#0F2018",
            text: "#0F2018", secondary: "#2F4A3D", tertiary: "#5B786A", disabled: "#96AFA3", onFill: "#0F2018",
            accent: "#7FDDD2", highlight: "#FFF0A0", pressed: "#FFE45C",
            success: "#1F7A45", warning: "#8A5A00", critical: "#C2255C",
            slab: "#FF5CA8", yellow: "#FFE45C", pink: "#FF9ECF", green: "#A5E86A", purple: "#BCAAFF", coral: "#FF957A",
            tray: "#1F3A2E", trayText: "#E2F6E9"
        },
        {
            id: "latte", name: "Latte", catppuccin: true,
            paper: "#e6e9ef", face: "#eff1f5", inset: "#dce0e8", ink: "#4c4f69", text: "#4c4f69", secondary: "#5c5f77", tertiary: "#6c6f85", disabled: "#9ca0b0", onFill: "#11111b", accent: "#04a5e5", highlight: "#ccd0da", pressed: "#bcc0cc", success: "#40a02b", warning: "#df8e1d", critical: "#d20f39", slab: "#8839ef", yellow: "#df8e1d", pink: "#ea76cb", green: "#40a02b", purple: "#7287fd", coral: "#fe640b", tray: "#4c4f69", trayText: "#eff1f5"
        },
        {
            id: "frappe", name: "Frappé", catppuccin: true,
            paper: "#414559", face: "#51576d", inset: "#303446", ink: "#232634", text: "#c6d0f5", secondary: "#b5bfe2", tertiary: "#a5adce", disabled: "#737994", onFill: "#232634", accent: "#8caaee", highlight: "#626880", pressed: "#737994", success: "#a6d189", warning: "#e5c890", critical: "#e78284", slab: "#ef9f76", yellow: "#e5c890", pink: "#f4b8e4", green: "#a6d189", purple: "#ca9ee6", coral: "#e78284", tray: "#232634", trayText: "#c6d0f5"
        },
        {
            id: "macchiato", name: "Macchiato", catppuccin: true,
            paper: "#363a4f", face: "#494d64", inset: "#24273a", ink: "#181926", text: "#cad3f5", secondary: "#b8c0e0", tertiary: "#a5adcb", disabled: "#6e738d", onFill: "#181926", accent: "#8aadf4", highlight: "#5b6078", pressed: "#6e738d", success: "#a6da95", warning: "#eed49f", critical: "#ed8796", slab: "#8bd5ca", yellow: "#eed49f", pink: "#f5bde6", green: "#a6da95", purple: "#c6a0f6", coral: "#f5a97f", tray: "#181926", trayText: "#cad3f5"
        },
        {
            id: "mocha", name: "Mocha", catppuccin: true,
            paper: "#313244", face: "#45475a", inset: "#1e1e2e", ink: "#11111b", text: "#cdd6f4", secondary: "#bac2de", tertiary: "#a6adc8", disabled: "#6c7086", onFill: "#11111b", accent: "#89b4fa", highlight: "#585b70", pressed: "#6c7086", success: "#a6e3a1", warning: "#f9e2af", critical: "#f38ba8", slab: "#cba6f7", yellow: "#f9e2af", pink: "#f5c2e7", green: "#a6e3a1", purple: "#b4befe", coral: "#fab387", tray: "#11111b", trayText: "#cdd6f4"
        }
    ]
    property string currentId: "paper"
    readonly property var current: themes.find(entry => entry.id === currentId) ?? themes[0]

    readonly property DataFolder dataFolder: DataFolder {}
    readonly property string file: dataFolder.file("theme.json")

    function select(id: string) {
        currentId = id
        FileStore.write(file, JSON.stringify({ theme: id }))
    }

    function next() {
        select(themes[(themes.indexOf(current) + 1) % themes.length].id)
    }

    Component.onCompleted: {
        const saved = FileStore.read(file)
        if (saved)
            currentId = JSON.parse(saved).theme ?? "paper"
    }
}
