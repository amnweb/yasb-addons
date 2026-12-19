import QtQuick

Item {
    id: badge

    property string label
    required property string glyph
    required property color foreground
    required property font labelFont
    required property font iconFont
    property bool tinted: false
    property color tone: foreground

    readonly property int iconGap: glyph && label ? 3 : 0
    readonly property int inset: tinted ? (glyph && label ? 8 : 6) : 0
    implicitWidth: icon.width + iconGap + (label ? caption.implicitWidth : 0) + 2 * inset
    implicitHeight: 24

    Rectangle {
        anchors.fill: parent
        visible: badge.tinted
        radius: height / 2
        color: Qt.alpha(badge.tone, 0.14)
    }

    Text {
        id: icon
        anchors.left: parent.left
        anchors.leftMargin: badge.inset
        anchors.verticalCenter: parent.verticalCenter
        visible: badge.glyph !== ""
        width: badge.glyph ? implicitWidth : 0
        text: badge.glyph
        color: badge.foreground
        font.family: badge.iconFont.family
        font.weight: badge.iconFont.weight
        font.variableAxes: badge.iconFont.variableAxes
        font.pixelSize: 15
    }

    Text {
        id: caption
        anchors.left: icon.right
        anchors.leftMargin: badge.iconGap
        anchors.right: parent.right
        anchors.rightMargin: badge.inset
        anchors.verticalCenter: parent.verticalCenter
        visible: badge.label !== ""
        text: badge.label
        textFormat: Text.PlainText
        horizontalAlignment: badge.glyph ? Text.AlignLeft : Text.AlignHCenter
        elide: Text.ElideRight
        color: badge.foreground
        font: badge.labelFont
    }
}
