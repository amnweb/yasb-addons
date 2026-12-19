import QtQuick

Item {
    id: caption

    required property string text
    required property color ink
    required property font labelFont
    property bool sideways: false

    anchors.horizontalCenter: parent.horizontalCenter
    anchors.bottom: parent.bottom
    width: 24
    implicitHeight: text === "" ? 0 : sideways ? value.width + 4 : value.implicitHeight
    visible: text !== ""

    Text {
        id: value
        anchors.centerIn: parent
        width: caption.sideways ? Math.min(implicitWidth, 70) : caption.width
        rotation: caption.sideways ? 90 : 0
        horizontalAlignment: Text.AlignHCenter
        font.family: caption.labelFont.family
        font.weight: caption.labelFont.weight
        font.pixelSize: caption.sideways ? 11 : 10
        fontSizeMode: caption.sideways ? Text.FixedSize : Text.HorizontalFit
        minimumPixelSize: 8
        elide: Text.ElideRight
        textFormat: Text.PlainText
        maximumLineCount: 1
        color: caption.ink
        text: caption.text
        Accessible.ignored: true
    }
}
