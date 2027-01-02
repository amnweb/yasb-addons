import QtQuick
import QtQuick.Effects
import "../_optical" as Glass

// A record with the cover as its label. The cover turns, the light on the grooves stays where it is, as on a real one.
Item {
    id: vinyl
    property string picture
    property real angle: 0
    property bool playing: false
    property bool reducedMotion: false
    // The ring of light around it
    property color glow: "#ffffff"
    // How far the track is, from 0 to 1: then the ring fills with it. -1 is a whole ring.
    property real progress: -1
    readonly property real label: Math.round(width*0.32)*2
    // How wide the cover is for its height: a video's is wider than 1.3
    readonly property real shape: cover.status === Image.Ready && cover.implicitHeight > 0 ? cover.implicitWidth/cover.implicitHeight : 1
    implicitHeight: implicitWidth
    Accessible.ignored: true

    Canvas {
        id: disc
        anchors.fill: parent
        antialiasing: true
        onWidthChanged: requestPaint()
        onAvailableChanged: requestPaint()
        onPaint: {
            const c = getContext("2d"), m = width/2, r = m-1
            c.reset()
            c.fillStyle = "#0b0b0c"
            c.beginPath(); c.arc(m, m, r, 0, 2*Math.PI); c.fill()
            // Two opposite sheens across the grooves
            const wedge = (from, to, alpha) => {
                c.fillStyle = Qt.rgba(1, 1, 1, alpha)
                c.beginPath(); c.moveTo(m, m); c.arc(m, m, r-0.5, from, to); c.closePath(); c.fill()
            }
            for (const side of [0, Math.PI])
                for (let i = 0; i < 6; ++i) wedge(side - 0.95 + i*0.06, side - 0.15 - i*0.06, 0.045)
            c.lineWidth = Math.max(0.5, width/150)
            const step = Math.max(1.6, width/38)
            for (let q = vinyl.label/2+step; q < r-0.8; q += step) {
                c.strokeStyle = Qt.rgba(1, 1, 1, 0.13)
                c.beginPath(); c.arc(m, m, q, 0, 2*Math.PI); c.stroke()
            }
        }
    }
    Rectangle {
        id: rim
        // Its colour changes in step with what else moves: a ColorAnimation drew the whole panel at the display's
        // rate each time the record came into sight
        readonly property color goal: Qt.alpha(vinyl.glow, vinyl.progress >= 0 ? 0.22 : vinyl.playing ? 0.95 : 0.4)
        property color past: goal
        property color worn: goal
        property real turn: 1
        property bool ready: false
        anchors.fill: parent
        radius: width/2
        color: "transparent"
        antialiasing: true
        border.width: vinyl.progress >= 0 ? 2 : Math.max(1, width/60)
        border.color: worn
        onGoalChanged: {
            if (!ready) return
            if (vinyl.reducedMotion) { Glass.Motion.halt(rim); worn = goal; return }
            past = worn
            turn = 0
            Glass.Motion.glide(rim, "turn", 0, 1, 300, Easing.Linear)
        }
        onTurnChanged: worn = Qt.rgba(past.r+(goal.r-past.r)*turn, past.g+(goal.g-past.g)*turn, past.b+(goal.b-past.b)*turn, past.a+(goal.a-past.a)*turn)
        Component.onCompleted: { worn = goal; ready = true }
        Component.onDestruction: Glass.Motion.halt(rim)
    }
    // Drawn anew only when it grew by a visible step
    Canvas {
        id: arc
        readonly property int step: Math.round(Math.max(0, Math.min(1, vinyl.progress))*Math.PI*width*Screen.devicePixelRatio)
        anchors.fill: parent
        visible: vinyl.progress >= 0
        antialiasing: true
        onStepChanged: requestPaint()
        onVisibleChanged: requestPaint()
        onWidthChanged: requestPaint()
        onAvailableChanged: requestPaint()
        Connections { target: vinyl; function onGlowChanged() { arc.requestPaint() } }
        onPaint: {
            const c = getContext("2d"), m = width/2
            c.reset()
            if (vinyl.progress <= 0) return
            c.strokeStyle = Qt.alpha(vinyl.glow, 0.95)
            c.lineWidth = 2
            c.lineCap = "round"
            c.beginPath(); c.arc(m, m, m-1, -Math.PI/2, -Math.PI/2 + Math.min(1, vinyl.progress)*2*Math.PI); c.stroke()
        }
    }
    Item {
        anchors.centerIn: parent
        width: vinyl.label; height: vinyl.label
        rotation: vinyl.angle
        opacity: vinyl.playing ? 1 : 0.8
        Rectangle {
            anchors.fill: parent
            radius: width/2
            visible: cover.status !== Image.Ready
            color: "#d9d2c3"
            Glass.Symbol { anchors.centerIn: parent; text: "\ue405"; size: parent.width*0.62; color: "#3a3630" }
        }
        Image {
            id: cover
            anchors.fill: parent
            source: vinyl.picture
            sourceSize: Qt.size(width*2, height*2)
            fillMode: Image.PreserveAspectCrop
            visible: status === Image.Ready
            layer.enabled: visible
            layer.smooth: true
            layer.textureSize: Qt.size(width*2, height*2)
            layer.effect: MultiEffect { maskEnabled: true; maskSource: mask; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
        }
        Rectangle { id: mask; anchors.fill: parent; radius: width/2; visible: false; layer.enabled: true; layer.smooth: true; layer.textureSize: Qt.size(width*2, height*2) }
    }
    // The hole in the middle
    Rectangle {
        anchors.centerIn: parent
        width: Math.max(3, Math.round(vinyl.width*0.035)*2); height: width; radius: width/2
        color: "#0b0b0c"
        border.width: 0.5; border.color: Qt.rgba(1, 1, 1, 0.5)
        antialiasing: true
    }
}
