import QtQuick
import QtQuick.Shapes

// A ring that empties as the time runs
Item {
    id: ring
    property real amount: 1
    property real thickness: 3
    property color ink: "white"
    property color track: Qt.alpha("#ffffff", 0.16)
    component Arc: ShapePath {
        id: arc
        property real sweep: 360
        fillColor: "transparent"
        strokeWidth: ring.thickness
        capStyle: ShapePath.RoundCap
        PathAngleArc {
            centerX: ring.width / 2; centerY: ring.height / 2
            radiusX: (ring.width - ring.thickness) / 2; radiusY: (ring.height - ring.thickness) / 2
            startAngle: -90; sweepAngle: arc.sweep
        }
    }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        Arc { strokeColor: ring.track }
        Arc { strokeColor: ring.amount > 0 ? ring.ink : "transparent"; sweep: 360 * Math.max(0.001, Math.min(1, ring.amount)) }
    }
}
