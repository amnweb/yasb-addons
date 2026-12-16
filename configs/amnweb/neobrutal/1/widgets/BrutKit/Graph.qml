import QtQuick
import QtQuick.Shapes

// A history of percentages in a sunken box
Rectangle {
    id: graph

    required property Look look
    property list<real> history
    property color fill: look.accent

    implicitHeight: 84
    radius: 10
    color: look.inset
    border.width: 2
    border.color: look.ink

    Item {
        id: plot

        readonly property string line: {
            const count = graph.history.length
            if (count === 0)
                return ""
            // One reading so far draws a level line
            if (count === 1) {
                const y = 1 + (height - 2) * (1 - Math.max(0, Math.min(graph.history[0], 100)) / 100)
                return `M 0 ${y} L ${width} ${y}`
            }
            return graph.history.map((value, index) => `${index ? "L" : "M"} ${index * width / (count - 1)} ${1 + (height - 2) * (1 - Math.max(0, Math.min(value, 100)) / 100)}`).join(" ")
        }

        anchors.fill: parent
        anchors.margins: 6

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeWidth: -1
                fillColor: graph.fill

                PathSvg {
                    path: plot.line ? `${plot.line} L ${plot.width} ${plot.height} L 0 ${plot.height} Z` : ""
                }
            }

            ShapePath {
                fillColor: "transparent"
                strokeColor: graph.look.ink
                strokeWidth: 2
                joinStyle: ShapePath.RoundJoin

                PathSvg {
                    path: plot.line
                }
            }
        }
    }
}
