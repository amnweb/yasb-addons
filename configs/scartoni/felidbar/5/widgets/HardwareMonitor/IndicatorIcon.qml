pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes

Item {
    id: icon

    required property QtObject theme
    required property font diskFont
    required property var glyphs

    required property color ink
    property font glyphFont: icon.theme.popup.iconFont
    required property int size
    property string glyph: ""
    property string indicatorKey: ""
    readonly property bool graphicsCard: indicatorKey === "gpu"
    readonly property font symbolFont: indicatorKey === "disk" ? icon.diskFont
        : indicatorKey ? icon.theme.bar.iconFont : glyphFont

    implicitWidth: graphicsCard ? size : symbol.implicitWidth
    implicitHeight: graphicsCard ? size : symbol.implicitHeight
    Accessible.ignored: true

    Text {
        id: symbol
        anchors.centerIn: parent
        visible: !icon.graphicsCard
        text: icon.indicatorKey ? icon.glyphs[icon.indicatorKey] ?? "" : icon.glyph
        color: icon.ink
        font.family: icon.symbolFont.family
        font.weight: icon.symbolFont.weight
        font.variableAxes: icon.symbolFont.variableAxes
        font.pixelSize: icon.size
    }

    Shape {
        anchors.centerIn: parent
        visible: icon.graphicsCard
        width: 24
        height: 24
        scale: icon.size / width
        antialiasing: true
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: icon.ink
            strokeWidth: 2
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            fillColor: "transparent"
            PathSvg {
                path: "M 4,6 V 18 "
                    + "M 4,7.5 H 18 Q 20,7.5 20,9.5 V 14.5 Q 20,16.5 18,16.5 H 4 "
                    + "M 9,16.5 V 18.5 H 15 V 16.5 "
                    + "M 10.5,12 A 1.5,1.5 0 1 1 7.5,12 A 1.5,1.5 0 1 1 10.5,12 Z "
                    + "M 16.5,12 A 1.5,1.5 0 1 1 13.5,12 A 1.5,1.5 0 1 1 16.5,12 Z"
            }
        }
    }
}
