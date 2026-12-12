// A round gauge: a faint full circle and an arc over it from the top, clockwise, for value from 0 to 1.
// The arc eases to each new value. Anything inside the ring, such as an icon, goes in as children.
import QtQuick
import QtQuick.Shapes

Item {
    id: ring

    // From 0 to 1
    property real value: 0
    property real thickness: 3
    property color color: "white"
    property color trackColor: Qt.alpha(color, 0.18)
    property int duration: 450

    readonly property real radius: Math.max(0, (Math.min(width, height) - thickness) / 2)
    property real shown: Math.max(0, Math.min(1, value))

    Behavior on shown {
        NumberAnimation { duration: ring.duration; easing.type: Easing.OutCubic }
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: "transparent"
            strokeColor: ring.trackColor
            strokeWidth: ring.thickness

            PathAngleArc {
                centerX: ring.width / 2
                centerY: ring.height / 2
                radiusX: ring.radius
                radiusY: ring.radius
                startAngle: 0
                sweepAngle: 360
            }
        }

        ShapePath {
            fillColor: "transparent"
            strokeColor: ring.shown > 0.005 ? ring.color : "transparent"
            strokeWidth: ring.thickness
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: ring.width / 2
                centerY: ring.height / 2
                radiusX: ring.radius
                radiusY: ring.radius
                startAngle: -90
                sweepAngle: 360 * ring.shown
            }
        }
    }
}
