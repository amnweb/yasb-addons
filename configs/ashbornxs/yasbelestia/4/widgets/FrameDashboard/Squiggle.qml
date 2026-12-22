pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes

// Progress as a line that waves while the music plays and lies flat when it stops, as Android's player does: the
// part played waves, the rest is a flat track. The Media page and the pinned player both use it
Item {
    id: squiggle

    // 0 to 1
    property real fraction: 0
    property bool waving: false
    property color color
    property color trackColor
    property real thickness: 4
    property real wavelength: 30
    // How far the wave swings each way, eased in and out with the music
    property real amplitude: waving ? thickness * 0.85 : 0
    property real phase: 0
    readonly property real split: Math.max(0, Math.min(1, fraction)) * width
    readonly property real cap: thickness / 2
    readonly property var points: {
        const result = [], middle = height / 2, end = Math.max(cap, split)
        const y = x => middle + amplitude * Math.sin(x / wavelength * 2 * Math.PI - phase)
        for (let x = cap; x < end; x += 3)
            result.push(Qt.point(x, y(x)))
        result.push(Qt.point(end, y(end)))
        return result
    }

    implicitHeight: 16

    Behavior on amplitude {
        NumberAnimation { duration: 450; easing.type: Easing.OutCubic }
    }

    // The wave travels only while it shows and swings
    NumberAnimation on phase {
        from: 0
        to: 2 * Math.PI
        duration: 1600
        loops: Animation.Infinite
        running: squiggle.visible && squiggle.amplitude > 0
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: "transparent"
            strokeColor: squiggle.split + 8 < squiggle.width - squiggle.cap ? squiggle.trackColor : "transparent"
            strokeWidth: squiggle.thickness
            capStyle: ShapePath.RoundCap
            startX: Math.min(squiggle.width - squiggle.cap, squiggle.split + 8)
            startY: squiggle.height / 2

            PathLine { x: squiggle.width - squiggle.cap; y: squiggle.height / 2 }
        }
        ShapePath {
            fillColor: "transparent"
            strokeColor: squiggle.color
            strokeWidth: squiggle.thickness
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin

            PathPolyline { path: squiggle.points }
        }
    }
}
