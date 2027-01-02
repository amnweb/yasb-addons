import QtQuick
import Yasb
import QtQuick.Controls.Basic as Basic

// Qt's own Slider under a drop of glass. Pointer, keyboard and value stay native; the rail and the drop are one
// drawing on the graphics card, so the glass really bends the part of the rail that lies under it.
Basic.Slider {
    id: slider
    property color accent: "#eeeeee"
    property bool darkSurface: true
    property color railInk: darkSurface ? Qt.rgba(1,1,1,0.20) : Qt.rgba(0,0,0,0.23)
    property color fillInk: Qt.alpha(accent, 0.90)
    readonly property bool opticalSlider: true
    property bool systemReducedMotion: false
    readonly property bool reducedMotion: systemReducedMotion || Qt.styleHints.accessibility?.motionPreference === 1 || Environment.value("LIQUIDYASB_REDUCED_MOTION") === "1"
    // A fixed carrier gives identical native pointer mapping at either end.
    readonly property real carrierWidth: 28
    readonly property real carrierHeight: 18
    readonly property real railLength: Math.max(0, availableWidth - carrierWidth)
    readonly property real railStart: leftPadding + carrierWidth/2
    readonly property real visualAmount: Math.max(0,Math.min(1,visualPosition))
    readonly property real fillLength: railLength * (mirrored ? 1-drawnAmount : drawnAmount)
    readonly property real fillStart: mirrored ? railLength-fillLength : 0
    // A mouse reports up to a thousand times a second. Every report used to be drawn and sent on, which kept
    // Windows composing the screen all the time. While it is held the slider draws 60 times a second and tells
    // the widget 15 times a second; where it is let go is always told.
    signal steered(real value)
    property bool steering: false
    property real aim: 0
    property real held: 0
    property real wanted: 0
    property real told: NaN
    // Something to tell, and the beats since the last time
    property bool due: false
    property int since: 0
    readonly property real drawnAmount: steering ? held : visualAmount
    function tell() {
        due = false
        since = 0
        if (Math.round(wanted) === Math.round(told)) return
        told = wanted
        steered(wanted)
    }
    onMoved: {
        aim = visualAmount
        wanted = value
        if (!pressed) { told = NaN; tell() }
        else due = true
    }
    onPressedChanged: {
        if (pressed) { letGo.stop(); told = NaN; aim = held = visualAmount; stage.speed = 0; stage.trail = stage.at; steering = true; due = false; since = 4; pacer.start() }
        else { pacer.stop(); if (due) tell(); held = aim; letGo.restart() }
    }
    // The value comes back from Windows a little later, so the drop waits where it was let go
    Timer { id: letGo; interval: 200; onTriggered: slider.steering = false }
    Pacer { id: pacer; onBeat: { slider.held = slider.aim; stage.follow(); if (++slider.since >= 4 && slider.due) slider.tell() } }
    padding: 0
    implicitHeight: 32
    implicitWidth: 84
    hoverEnabled: true

    background: Item {
        id: stage
        readonly property real at: slider.railStart + slider.drawnAmount*slider.railLength
        // 0 at rest, 1 while held. The spring lets the drop swell a little too far and settle.
        readonly property real press: swell.value
        Spring { id: swell; goal: slider.pressed ? 1 : 0; on: !slider.reducedMotion; spring: 5; damping: 0.32; epsilon: 0.004 }
        // What trails behind the pointer: the drop is drawn out along its way and rounds itself again
        property real trail: 0
        property real speed: 0
        // A spring of 6 with a damping of 0.36, stepped together with the drop so both share one frame
        function follow() {
            speed += 6*(at-trail) - 0.36*speed
            if (Math.abs(at-trail) < 0.05 && Math.abs(speed) < 3) { speed = 0; trail = at } else trail += speed*0.016
        }
        readonly property real pull: slider.reducedMotion || !slider.pressed ? 0 : Math.min(1, Math.abs(at-trail)/26)

        ShaderEffect {
            id: glass
            // Room for the swollen drop and its shadow around the control
            readonly property real room: 14
            x: -room; y: -room
            width: slider.width + 2*room
            height: slider.height + 2*room
            visible: !plain.visible
            opacity: slider.enabled ? 1 : 0.45
            fragmentShader: Qt.resolvedUrl("shaders/slider.frag.qsb")
            readonly property size size: Qt.size(width, height)
            readonly property point rail: Qt.point(room+slider.railStart-3, room+slider.railStart+slider.railLength+3)
            readonly property point filled: slider.mirrored ? Qt.point(room+stage.at, rail.y) : Qt.point(rail.x, room+stage.at)
            readonly property size lens: Qt.size(13 + 7*stage.press + 5*stage.pull, 9 + 5*stage.press - 2*stage.pull)
            readonly property real at: room + stage.at
            readonly property real railHalf: 3
            readonly property real press: Math.max(0, Math.min(1, stage.press))
            readonly property real hover: slider.hovered ? 1 : 0
            readonly property real ring: slider.visualFocus ? 1 : 0
            readonly property real bright: slider.darkSurface ? 0 : 1
            readonly property color railInk: slider.railInk
            readonly property color fillInk: slider.fillInk
        }
        // Without a graphics card there are no shaders, so a plain rail and knob stand in
        Item {
            id: plain
            anchors.fill: parent
            visible: GraphicsInfo.api === GraphicsInfo.Software || glass.status === ShaderEffect.Error
            opacity: glass.opacity
            Rectangle {
                x: slider.railStart; anchors.verticalCenter: parent.verticalCenter
                width: slider.railLength; height: 6; radius: 3; color: slider.railInk
                Rectangle { x: slider.fillStart; width: slider.fillLength; height: 6; radius: 3; color: slider.fillInk }
            }
            Rectangle {
                x: stage.at - width/2; anchors.verticalCenter: parent.verticalCenter
                width: 24; height: 16; radius: 8; color: "#e4e4e4"
                border.width: slider.visualFocus ? 2 : 1; border.color: slider.visualFocus ? "#111111" : Qt.rgba(0,0,0,0.35)
            }
        }
    }
    // Only Qt's pointer mapping uses it. Its size never changes, also not at 0 and 100 or in RTL.
    handle: Item {
        width: slider.carrierWidth; height: slider.carrierHeight
        implicitWidth: slider.carrierWidth; implicitHeight: slider.carrierHeight
        x: slider.leftPadding + slider.drawnAmount*slider.railLength
        y: slider.topPadding + slider.availableHeight/2-height/2
        Accessible.ignored: true
    }
}
