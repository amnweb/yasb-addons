import QtQuick
import QtQuick.Controls

ToolButton {
    property string glyph
    property string tip
    property font iconFont
    property color glyphColor

    implicitWidth: 28
    implicitHeight: 28
    leftPadding: 4
    rightPadding: 4
    topPadding: 4
    bottomPadding: 4
    focusPolicy: Qt.NoFocus
    text: glyph
    font.family: iconFont.family
    font.weight: iconFont.weight
    font.variableAxes: iconFont.variableAxes
    font.pixelSize: 14
    palette.buttonText: glyphColor
    opacity: enabled ? 1 : 0.4
    Accessible.name: tip
    ToolTip.visible: hovered && tip !== ""
    ToolTip.delay: 600
    ToolTip.text: tip
}
