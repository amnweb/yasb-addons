pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Dialogs
import QtQuick.Layouts

// The guide's Colours & wallpaper settings: the colours drawn from the wallpaper, applied as soon as
// they're picked, and where the wallpapers come from and how the picker shows them
ColumnLayout {
    id: colours

    // The guide (FrameWelcome): its colours, checks and functions
    required property var guide
    // While matugen draws the colours again
    required property bool applying

    component Setting: SettingCard {
        guide: colours.guide
    }
    component Label: GuideText {
        guide: colours.guide
    }
    component Pill: GuidePill {
        guide: colours.guide
    }

    spacing: 8

    Setting {
        title: qsTr("Mode")
        description: qsTr("Dark or light colours.")

        Row {
            spacing: 6

            Repeater {
                model: [{ id: "dark", name: qsTr("Dark"), glyph: "dark_mode" },
                    { id: "light", name: qsTr("Light"), glyph: "light_mode" }]

                Pill {
                    required property var modelData

                    implicitHeight: 28
                    restColor: colours.guide.fieldColor
                    glyph: modelData.glyph
                    label: modelData.name
                    filled: ThemeSettings.schemeMode === modelData.id
                    enabled: !colours.applying && colours.guide.checks.matugen !== false
                    onClicked: if (!filled) colours.guide.applyScheme(ThemeSettings.scheme, modelData.id)
                }
            }
        }
    }
    Setting {
        title: qsTr("Colour scheme")
        description: colours.guide.checks.matugen === false
            ? qsTr("Needs matugen: cargo install matugen")
            : qsTr("How the colours are drawn from your wallpaper.")

        Flow {
            Layout.fillWidth: true
            spacing: 6

            Repeater {
                model: colours.guide.schemes

                Pill {
                    required property var modelData

                    implicitHeight: 28
                    restColor: colours.guide.fieldColor
                    label: modelData.name
                    filled: ThemeSettings.scheme === modelData.id
                    enabled: !colours.applying && colours.guide.checks.matugen !== false
                    onClicked: if (!filled) colours.guide.applyScheme(modelData.id, ThemeSettings.schemeMode)
                }
            }
        }
    }
    Setting {
        title: qsTr("Wallpaper source")
        description: qsTr("Automatic uses Wallpaper Engine when it's installed, your pictures otherwise.")
        key: "wallpaperSource"
        options: [{ id: "auto", name: qsTr("Automatic") }, { id: "folders", name: qsTr("Pictures") }]
            .concat(colours.guide.checks.wallpaperEngine ? [{ id: "wallpaperengine", name: "Wallpaper Engine" }] : [])
    }
    // The folder of pictures, when they don't come from Wallpaper Engine
    Setting {
        visible: ThemeSettings.wallpaperSource !== "wallpaperengine"
        title: qsTr("Wallpaper folder")
        description: qsTr("Where the picker (%1) finds pictures.").arg(colours.guide.keyText(ThemeSettings.wallpapersHotkey))

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Label {
                Layout.fillWidth: true
                text: ThemeSettings.wallpaperFolder || qsTr("Your Pictures folder")
                color: colours.guide.secondaryColor
                font.pixelSize: 11
                elide: Text.ElideMiddle
                wrapMode: Text.NoWrap
            }
            Pill {
                implicitHeight: 28
                restColor: colours.guide.fieldColor
                label: qsTr("Choose…")
                onClicked: folderDialog.open()
            }
            Pill {
                implicitHeight: 28
                restColor: colours.guide.fieldColor
                visible: ThemeSettings.wallpaperFolder !== ""
                label: qsTr("Reset")
                onClicked: ThemeSettings.set("wallpaperFolder", "")
            }
            FolderDialog {
                id: folderDialog

                title: qsTr("Folder of wallpapers")
                onAccepted: ThemeSettings.set("wallpaperFolder",
                    decodeURIComponent(selectedFolder.toString().replace("file:///", "")).replace(/\//g, "\\"))
            }
        }
    }
    Setting {
        title: qsTr("Picker layout")
        description: qsTr("How the picker shows them: slices in a carousel, a grid, a wall that keeps their shapes, or a honeycomb.")
        key: "wallpaperLayout"
        options: [{ id: "slices", name: qsTr("Slices") }, { id: "grid", name: qsTr("Grid") }, { id: "wall", name: qsTr("Wall") },
            { id: "hex", name: qsTr("Honeycomb") }]
    }
    // YASB plays it over the desktop for pictures; Wallpaper Engine has its own
    Setting {
        visible: ThemeSettings.wallpaperSource !== "wallpaperengine"
        title: qsTr("Transition")
        description: qsTr("What plays over the desktop before a picture is set.")
        key: "wallpaperTransition"
        options: [{ id: "circle", name: qsTr("Circle") }, { id: "circle_top", name: qsTr("Circle from the top") },
            { id: "diamond", name: qsTr("Diamond") }, { id: "split", name: qsTr("Split") }, { id: "zoom", name: qsTr("Zoom") },
            { id: "hyperspeed", name: qsTr("Hyperspeed") }, { id: "sweep", name: qsTr("Sweep") },
            { id: "drops", name: qsTr("Drops") }, { id: "dive", name: qsTr("Dive") }, { id: "transform", name: qsTr("Transform") },
            { id: "", name: qsTr("None") }]
    }
}
