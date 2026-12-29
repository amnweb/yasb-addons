import QtQuick
import QtQuick.Controls
import Yasb.Bar
import "../bus"

// Flat hoverable button shared by workspace chips, layout and binding-mode buttons.
AbstractButton {
    id: chip

    required property BarBase bar

    implicitHeight: 24
    implicitWidth: Math.max(24, implicitContentWidth + leftPadding + rightPadding)
    leftPadding: 7
    rightPadding: 7
    hoverEnabled: true
    scale: pressed ? 0.93 : 1
    Behavior on scale { NumberAnimation { duration: ControlBus.motionPressDuration } }
    HoverHandler { cursorShape: Qt.PointingHandCursor }
    background: Rectangle {
        radius: 8
        color: chip.hovered ? chip.bar.theme.colors.hover : "transparent"
        Behavior on color { ColorAnimation { duration: ControlBus.motionHoverDuration } }
    }
}
