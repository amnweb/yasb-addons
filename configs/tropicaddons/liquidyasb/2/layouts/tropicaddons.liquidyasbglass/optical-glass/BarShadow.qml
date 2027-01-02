import QtQuick
import "../../../widgets/_optical" as Optical

// The part of the bar's shadow that falls past its window. A narrow window of its own beside the bar, never over or under
// it, which lets every click through. It is gone while something fills the screen, and the bar hides or slides with it.
Window {
    id: fall

    required property Item glass
    readonly property var barWindow: glass.Window.window
    readonly property bool low: glass.edge === "bottom"
    readonly property bool wanted: glass.shadowWanted && !glass.behindFullScreen && barWindow !== null && barWindow.visible
        && glass.docked < 1 && seen > 0
    // How much of the bar is on the screen: with Auto Hide it slides over the edge
    readonly property real seen: !barWindow ? 0 : Math.max(0, Math.min(1, (low ? Screen.virtualY + Screen.height - barWindow.y
        : barWindow.y + barWindow.height - Screen.virtualY) / Math.max(1, barWindow.height)))
    // What the bar's own window leaves of it. Above a bar at the bottom less is seen, as the shadow falls down.
    readonly property int reach: low ? 10 : 18

    flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.WindowTransparentForInput
        | Qt.WindowDoesNotAcceptFocus | Qt.NoDropShadowWindowHint
    color: "transparent"
    transientParent: null
    visible: wanted
    x: barWindow ? barWindow.x : 0
    y: barWindow ? (low ? barWindow.y - reach : barWindow.y + barWindow.height) : 0
    width: Math.max(1, barWindow?.width ?? 1)
    height: reach

    Optical.Shadow {
        anchors.fill: parent
        body: Qt.rect(fall.glass.insetX, fall.low ? fall.reach + fall.glass.insetY : fall.glass.insetY - fall.glass.height,
            fall.glass.width - 2*fall.glass.insetX, fall.glass.height - 2*fall.glass.insetY)
        radius: body.height/2
        soft: fall.glass.shadowSoft; drop: fall.glass.shadowDrop; strength: fall.glass.shadowStrength
        opacity: (1 - fall.glass.docked)*fall.seen
    }
}
