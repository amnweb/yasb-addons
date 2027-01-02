import QtQuick

// The soft shadow around a box of glass. It is drawn only when its window is drawn anyway.
ShaderEffect {
    // The box in this item, and how round it is
    property rect body
    property real radius: 0
    property real soft: 26
    property real drop: 12
    property real strength: 0.34
    // Where the window ends before the shadow does it runs out over this many pixels
    property point ends: Qt.point(0, 0)
    readonly property size size: Qt.size(width, height)
    readonly property vector4d box: Qt.vector4d(body.x, body.y, body.width, body.height)
    visible: GraphicsInfo.api !== GraphicsInfo.Software && status !== ShaderEffect.Error && strength > 0
    blending: true
    fragmentShader: Qt.resolvedUrl("shaders/shadow.frag.qsb")
}
