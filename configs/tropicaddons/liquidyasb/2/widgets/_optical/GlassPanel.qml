import QtQuick
import QtQuick.Layouts
import Yasb.Bar
import Yasb.Common

// The popup of a widget: Windows' blur, the bar's light and movement, and a column for what the widget shows
BackdropPopup {
    id: panel
    // The widget, with its bar and reducedMotion
    required property Item owner
    // The part of it that the panel hangs from
    property Item stand: owner
    readonly property BarBase glassBar: owner.bar
    readonly property bool still: owner.reducedMotion
    property real margin: 16
    property alias spacing: column.spacing
    // Drawn on the glass, under the content
    property alias underlay: under.data
    property real reveal: 0
    // How much of it is seen, when it opens on another curve
    property real shown: reveal
    // What is drawn here stands still while the panel grows
    readonly property Item body: surface.parent
    default property alias items: column.data

    function toggle() {
        if (visible && !closing) { close(); return }
        settle()
        open()
    }
    function settle() { place(stand, glassBar.edge, theme.popup.gap, "center") }

    theme: glassBar.theme
    anchor: stand
    font.family: theme.popup.font.family
    font.pixelSize: 13
    height: Math.min(column.implicitHeight + 2 * margin, viewport.limit)
    backdropItem: surface
    enter: Move { target: panel; name: "reveal"; to: 1; duration: panel.still ? 0 : panel.theme.popup.openDuration; curve: Easing.OutCubic }
    exit: Move { target: panel; name: "reveal"; to: 0; duration: panel.still ? 0 : panel.theme.popup.closeDuration; curve: Easing.InCubic }
    onVisibleChanged: if (!visible) reveal = 0
    onHeightChanged: if (visible) settle()

    readonly property Connections follow: Connections {
        target: panel.owner.Window.window
        function onVisibleChanged() { if (!panel.owner.Window.window?.visible) panel.hide() }
        function onXChanged() { if (panel.visible) panel.settle() }
        function onYChanged() { if (panel.visible) panel.settle() }
    }

    content: Rectangle {
        id: surface
        anchors.fill: parent
        radius: panel.theme.popup.radius
        color: panel.theme.popup.background
        border.width: 1
        border.color: panel.theme.popup.border
        palette.active.accent: panel.theme.colors.accent
        palette.inactive.accent: panel.theme.colors.accent
        opacity: panel.shown
        scale: 0.90 + panel.shown * 0.10
        transformOrigin: panel.glassBar.edge === "bottom" ? Item.Bottom : Item.Top
        PopupLight { systemReducedMotion: panel.still }
        Item { id: under; anchors.fill: parent }
        PopupViewport {
            id: viewport
            trigger: panel.owner
            gap: panel.theme.popup.gap
            contentHeight: column.implicitHeight + 2 * panel.margin
            ColumnLayout {
                id: column
                x: panel.margin; y: panel.margin
                width: viewport.width - 2 * panel.margin
                spacing: 10
            }
        }
    }
}
