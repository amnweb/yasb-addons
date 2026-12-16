import QtQuick
import QtQuick.Shapes

// A line of recent values, newest at the right, with the area under it filled. The Shape sits in an Item, as a
// Shape's implicit size follows its path, which is drawn from the size: in a layout that would never settle.
Item {
    id: spark

    // The values, oldest first; only the last `count` are drawn
    property list<real> values
    property int count: 30
    // The value at the top; 0 scales to the largest value drawn
    property real maximum: 100
    property color color: "white"
    property real fillOpacity: 0.22
    property real lineWidth: 1.5

    readonly property var points: {
        const shown = Array.from(values).slice(-count)
        if (shown.length < 2 || width <= 0 || height <= 0)
            return []
        const top = maximum > 0 ? maximum : Math.max(1, ...shown)
        const step = width / Math.max(1, count - 1)
        const start = (count - shown.length) * step
        const room = height - lineWidth
        return shown.map((value, index) => Qt.point(start + index * step,
            lineWidth / 2 + room - Math.max(0, Math.min(1, value / top)) * room))
    }

    implicitWidth: 60
    implicitHeight: 20

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeWidth: -1
            strokeColor: "transparent"
            fillColor: Qt.alpha(spark.color, spark.fillOpacity)

            PathPolyline {
                path: spark.points.length < 2 ? []
                    : [Qt.point(spark.points[0].x, spark.height), ...spark.points,
                        Qt.point(spark.points[spark.points.length - 1].x, spark.height)]
            }
        }

        ShapePath {
            strokeColor: spark.color
            strokeWidth: spark.lineWidth
            fillColor: "transparent"
            joinStyle: ShapePath.RoundJoin
            capStyle: ShapePath.RoundCap

            PathPolyline { path: spark.points }
        }
    }
}
