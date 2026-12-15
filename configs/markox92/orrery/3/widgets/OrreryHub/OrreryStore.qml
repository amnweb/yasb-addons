pragma Singleton

// Orrery's look, shared by every bar, the theme and the layout: the colour scheme, light or dark, the accent, the
// bar's opacity, its corners and its seam. Kept in Orrery's data folder; the settings window changes it, and the
// theme and layout follow at once.
import QtQuick
import Yasb
import Yasb.Common

QtObject {
    id: store

    readonly property DataFolder dataFolder: DataFolder {}
    readonly property string file: dataFolder.file("settings.json")
    readonly property var saved: JSON.parse(FileStore.read(file) || "{}")

    // One of the names in schemes
    property string scheme: saved.scheme ?? "brass"
    // system follows Windows; dark or light keeps that one
    property string mode: saved.mode ?? "system"
    // Uses the accent colour set in Windows instead of the scheme's
    property bool systemAccent: saved.systemAccent ?? false
    // How solid the bar is, 0.5 to 1
    property real barOpacity: saved.barOpacity ?? 0.9
    // The bar's corner radius in pixels
    property int radius: saved.radius ?? 16
    // The thin accent line along the bar's inner side
    property bool seam: saved.seam ?? true
    // metric or imperial, for the dashboard's weather
    property string weatherUnits: saved.weatherUnits ?? "metric"
    // Folders the dashboard's wallpapers come from; empty for the Pictures folder
    property list<string> wallpaperFolders: saved.wallpaperFolders ?? []

    // The id the dashboard and the settings share their weather place under
    readonly property string weatherLocationId: "orrery"

    function save() {
        FileStore.write(file, JSON.stringify({
            scheme: scheme,
            mode: mode,
            systemAccent: systemAccent,
            barOpacity: barOpacity,
            radius: radius,
            seam: seam,
            weatherUnits: weatherUnits,
            wallpaperFolders: [...wallpaperFolders]
        }, null, 2))
    }

    // The palette of a scheme, in dark or light
    function palette(name: string, night: bool): var {
        const s = schemes.find(item => item.name === name) ?? schemes[0]
        return night ? s.dark : s.light
    }

    readonly property var schemes: [
        {
            name: "brass", title: qsTr("Brass"),
            dark: { bg: "#12131A", text: "#ECE6DA", accent: "#E8B86D", border: "#272938", barBorder: "#2C2F40", menu: "#1A1C25",
                success: "#9ED3A6", warning: "#F2CF7E", critical: "#F28B82" },
            light: { bg: "#F4EFE6", text: "#1F1D24", accent: "#A8701F", border: "#DDD3C2", barBorder: "#D8CDBA", menu: "#FBF7F0",
                success: "#3E7D4A", warning: "#93650A", critical: "#B5382C" }
        },
        {
            name: "nebula", title: qsTr("Nebula"),
            dark: { bg: "#15121F", text: "#E9E4FA", accent: "#B7A1FF", border: "#2A2540", barBorder: "#322C4B", menu: "#1C1829",
                success: "#8FD6B4", warning: "#F4D58A", critical: "#FF8FA3" },
            light: { bg: "#F3F0FA", text: "#211C33", accent: "#6A4BD6", border: "#DCD5EE", barBorder: "#D3CBE8", menu: "#FAF8FE",
                success: "#2F7F5B", warning: "#8A6410", critical: "#B83A55" }
        },
        {
            name: "tide", title: qsTr("Tide"),
            dark: { bg: "#0E1719", text: "#DCEFEC", accent: "#5FD3C3", border: "#1F3134", barBorder: "#24393C", menu: "#132023",
                success: "#9BD88C", warning: "#F0D27A", critical: "#F59289" },
            light: { bg: "#EDF5F3", text: "#14262A", accent: "#11806F", border: "#CFE2DE", barBorder: "#C4DAD5", menu: "#F7FBFA",
                success: "#3A7D2F", warning: "#8C6A0E", critical: "#B23F33" }
        },
        {
            name: "ember", title: qsTr("Ember"),
            dark: { bg: "#171110", text: "#F3E6DE", accent: "#FF8D5C", border: "#33231F", barBorder: "#3B2925", menu: "#201715",
                success: "#A9D38F", warning: "#F6CC6E", critical: "#FF7F86" },
            light: { bg: "#FBF1EA", text: "#2A1A15", accent: "#C24E22", border: "#EBD6C9", barBorder: "#E3CBBC", menu: "#FFF8F3",
                success: "#4D7A2E", warning: "#956209", critical: "#B32D3A" }
        },
        {
            name: "moss", title: qsTr("Moss"),
            dark: { bg: "#111510", text: "#E3EBDC", accent: "#AAD46C", border: "#232B20", barBorder: "#2A3326", menu: "#171C15",
                success: "#7FD3B0", warning: "#EBD27A", critical: "#F0907E" },
            light: { bg: "#F0F3EA", text: "#1B2216", accent: "#557F18", border: "#D6DFCA", barBorder: "#CBD6BC", menu: "#F8FAF4",
                success: "#2C7A5B", warning: "#8A6A0A", critical: "#AF3F2C" }
        },
        {
            name: "rose", title: qsTr("Rose"),
            dark: { bg: "#181216", text: "#F2E4EC", accent: "#F4A6C8", border: "#33252D", barBorder: "#3B2B34", menu: "#21181D",
                success: "#9FD4AE", warning: "#F2D08A", critical: "#FF8C8C" },
            light: { bg: "#FBF0F4", text: "#2A1820", accent: "#C2457E", border: "#EDD5DF", barBorder: "#E5C9D5", menu: "#FFF8FA",
                success: "#3B7D4F", warning: "#8E650C", critical: "#B8323A" }
        },
        {
            name: "cobalt", title: qsTr("Cobalt"),
            dark: { bg: "#0E121C", text: "#E2E8F6", accent: "#6FA4FF", border: "#1F2740", barBorder: "#25304C", menu: "#141A28",
                success: "#8FD8A8", warning: "#F0D27E", critical: "#FF8E99" },
            light: { bg: "#EEF2FA", text: "#141B2C", accent: "#2C5FD0", border: "#D2DBEE", barBorder: "#C6D1E9", menu: "#F8FAFE",
                success: "#2E7A4C", warning: "#8A660C", critical: "#B53442" }
        },
        {
            name: "graphite", title: qsTr("Graphite"),
            dark: { bg: "#121212", text: "#EAEAEA", accent: "#D9D9D9", border: "#2A2A2A", barBorder: "#323232", menu: "#1A1A1A",
                success: "#A5D6A7", warning: "#E9D18A", critical: "#F19A9A" },
            light: { bg: "#F4F4F4", text: "#1C1C1C", accent: "#3A3A3A", border: "#DCDCDC", barBorder: "#D0D0D0", menu: "#FBFBFB",
                success: "#3A7A45", warning: "#85660F", critical: "#B23A3A" }
        },
        {
            name: "frost", title: qsTr("Frost"),
            dark: { bg: "#101216", text: "#E7EAF0", accent: "#9DB7E5", border: "#242833", barBorder: "#2B303C", menu: "#171A20",
                success: "#9BD2A9", warning: "#EED38A", critical: "#F2949A" },
            light: { bg: "#F2F4F7", text: "#1A1E26", accent: "#3F61A0", border: "#D9DEE7", barBorder: "#CFD5E0", menu: "#FBFCFD",
                success: "#327A4A", warning: "#86680E", critical: "#B23A45" }
        }
    ]
}
