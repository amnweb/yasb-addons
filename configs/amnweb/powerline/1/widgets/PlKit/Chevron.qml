import QtQuick
import QtQuick.Shapes

// Powerline's thin separator, a stroked chevron between the parts of a path
Shape {
    id: chevron

    property color color: "white"
    property real lineWidth: 1.4
    // Points left instead of right
    property bool mirrored: false

    // A Shape's implicit size follows its path, which is drawn from the size, so the size is set
    width: 6
    height: 11
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        strokeColor: chevron.color
        strokeWidth: chevron.lineWidth
        fillColor: "transparent"
        joinStyle: ShapePath.RoundJoin
        capStyle: ShapePath.RoundCap
        startX: chevron.mirrored ? chevron.width - chevron.lineWidth : chevron.lineWidth
        startY: chevron.lineWidth

        PathLine {
            x: chevron.mirrored ? chevron.lineWidth : chevron.width - chevron.lineWidth
            y: chevron.height / 2
        }

        PathLine {
            x: chevron.mirrored ? chevron.width - chevron.lineWidth : chevron.lineWidth
            y: chevron.height - chevron.lineWidth
        }
    }
}
