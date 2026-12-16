import QtQuick
import Yasb.Bar
import "../widgets/PlKit"

// The Powerline config's bar, for a bar at the top or bottom of the screen. The bar's window runs the whole edge and is
// clear; the bar is drawn inside it, floating clear of the screen's edges or across all of it, as picked in the
// control center. Floating, its corners are the segments' caps plus the gap around them, so the caps sit evenly in it.
// Four slots: left and right for chains of segments, center for one in the middle, and tray for widgets that aren't
// segments, such as Systray, left of the right chain with room for its first point.
BarBase {
    id: bar

    readonly property bool floating: !Powerline.fullWidth
    // The bar as drawn: inset from the screen's edge and sides while floating, the whole window otherwise
    readonly property rect frame: floating
        ? Qt.rect(Powerline.floatSide, edge === "bottom" ? 0 : Powerline.floatGap,
            width - 2 * Powerline.floatSide, height - Powerline.floatGap)
        : Qt.rect(0, 0, width, height)
    // The row the segments sit in: inside the floating bar's gap, or the whole bar at full width, where the segments
    // fill it from the screen's sides
    readonly property real rowInset: floating ? Powerline.inset : 0
    readonly property real rowHeight: frame.height
    readonly property real rowY: frame.y
    readonly property real rowSide: frame.x + rowInset

    color: "transparent"
    border.width: 0
    radius: 0
    padding: 0
    spacing: Powerline.gap
    backdropShapes: [{ x: frame.x, y: frame.y, width: frame.width, height: frame.height, radius: surface.radius }]

    Rectangle {
        id: surface

        parent: bar.background
        x: bar.frame.x
        y: bar.frame.y
        width: bar.frame.width
        height: bar.frame.height
        color: bar.theme.bar.background
        radius: bar.floating ? Powerline.capRadius + Powerline.inset : 0
        border.width: bar.floating ? 1 : 0
        border.color: bar.theme.bar.border

        // Full width, a line on the side away from the screen's edge
        Rectangle {
            visible: !bar.floating
            width: parent.width
            height: 1
            y: bar.edge === "bottom" ? 0 : parent.height - 1
            color: bar.theme.bar.border
        }
    }

    WidgetSlot {
        name: "left"
        x: bar.rowSide
        y: bar.rowY
        height: bar.rowHeight
    }

    WidgetSlot {
        name: "center"
        anchors.horizontalCenter: parent.horizontalCenter
        y: bar.rowY
        height: bar.rowHeight
    }

    WidgetSlot {
        id: rightSlot

        name: "right"
        anchors.right: parent.right
        anchors.rightMargin: bar.rowSide
        y: bar.rowY
        height: bar.rowHeight
    }

    WidgetSlot {
        name: "tray"
        anchors.right: rightSlot.left
        anchors.rightMargin: Powerline.depth(bar.rowHeight - 2 * bar.rowInset, Powerline.separator) + 10
        y: bar.rowY
        height: bar.rowHeight
        spacing: 6
    }
}
