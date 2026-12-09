// Orrery: a floating bar with soft corners and a thin accent seam along its inner side, brightest in the middle and
// fading out at both ends. Its corners and seam are set in Orrery's settings window.
// Three slots that keep their names on any edge, so the bar can move between edges without changing config.yaml's
// widget lists: start (top or left), middle and end (bottom or right).
import QtQuick
import Yasb.Bar
import "../widgets/OrreryHub"

BarBase {
    id: bar

    color: theme.bar.background
    border.width: 1
    border.color: theme.bar.border
    radius: Math.min(OrreryStore.radius, Math.min(width, height) / 2)
    padding: vertical ? 14 : 16
    spacing: 14

    WidgetSlot {
        name: "start"
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.right: bar.vertical ? parent.right : undefined
        anchors.bottom: bar.vertical ? undefined : parent.bottom
    }

    WidgetSlot {
        name: "middle"
        anchors.centerIn: parent
        width: bar.vertical ? parent.width : implicitWidth
        height: bar.vertical ? implicitHeight : parent.height
    }

    WidgetSlot {
        name: "end"
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.left: bar.vertical ? parent.left : undefined
        anchors.top: bar.vertical ? undefined : parent.top
    }

    // The seam: on the side away from the screen edge, inset from the corners
    Rectangle {
        parent: bar.background
        readonly property real inset: bar.radius + 6

        visible: OrreryStore.seam
        x: bar.vertical ? (bar.edge === "left" ? parent.width - width - 1 : 1) : inset
        y: bar.vertical ? inset : (bar.edge === "bottom" ? 1 : parent.height - height - 1)
        width: bar.vertical ? 1 : parent.width - inset * 2
        height: bar.vertical ? parent.height - inset * 2 : 1
        opacity: bar.theme.colors.background.hslLightness < 0.5 ? 0.55 : 0.45

        gradient: Gradient {
            orientation: bar.vertical ? Gradient.Vertical : Gradient.Horizontal
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 0.5; color: bar.theme.colors.accent }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }
}
