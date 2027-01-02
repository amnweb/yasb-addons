import QtQuick

// Lies in a box and draws its edge, under the same switch as the panel's
Loader {
    id: tile
    // A box that is filled says by that that it is on, and gets no edge
    property bool off: false
    readonly property Item box: parent
    anchors.fill: parent
    active: !off && Edge.light && GraphicsInfo.api !== GraphicsInfo.Software
    sourceComponent: ShaderEffect {
        readonly property size size: Qt.size(width, height)
        readonly property real radius: tile.box?.radius ?? 0
        blending: true
        fragmentShader: Qt.resolvedUrl("shaders/tile.frag.qsb")
    }
}
