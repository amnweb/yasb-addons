import QtQuick
import Yasb
import Yasb.Common

// With Auto Hide the bar stays away when there is something to tell, and only its capsule comes in from the edge
Window {
    id: drop
    required property var bar
    readonly property bool low: bar.edge === "bottom"
    readonly property int gap: 6
    property real reveal: 0
    property bool wanted: false
    readonly property bool hovered: visible && island.hovered

    function appear(what) { island.news = what; wanted = true; show(); raise(); slide.to = 1; slide.restart() }
    function leave() { if (!wanted) return; wanted = false; slide.to = 0; slide.restart() }

    title: "LiquidYASB"
    color: "transparent"
    transientParent: null
    // Never takes the focus while you type
    flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.NoDropShadowWindowHint | Qt.WindowDoesNotAcceptFocus
    width: Math.ceil(island.implicitWidth) + 8
    height: 32 + gap
    x: Math.round(bar.Screen.virtualX + (bar.Screen.width - width)/2)
    y: low ? bar.Screen.virtualY + bar.Screen.height - height : bar.Screen.virtualY

    Move {
        id: slide
        target: drop; name: "reveal"
        duration: drop.bar.reducedMotion ? 0 : to === 1 ? 260 : 200
        curve: to === 1 ? Easing.OutCubic : Easing.InCubic
        onFinished: if (to === 0) drop.hide()
    }
    Backdrop { bar: drop.visible ? drop.bar.Window.window : null; item: capsule }
    Rectangle {
        id: capsule
        width: parent.width; height: 32
        y: drop.low ? (1-drop.reveal)*drop.height : drop.gap - (1-drop.reveal)*drop.height
        radius: 16
        color: Qt.alpha(drop.bar.theme.popup.background, drop.bar.denser(0.25))
        border.width: 1
        border.color: drop.bar.theme.popup.border
        Island {
            id: island
            anchors.centerIn: parent
            width: implicitWidth; height: 26
            theme: drop.bar.theme
            reducedMotion: drop.bar.reducedMotion
            room: Math.min(460, drop.bar.Screen.width - 40)
            onActed: run => { drop.bar.dismiss(""); run?.() }
        }
    }
}
