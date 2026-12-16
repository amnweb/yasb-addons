import QtQuick

// A small outlined tag with a shadow
Item {
    id: tag

    required property Look look
    property string label
    property color fill: look.face

    implicitWidth: caption.implicitWidth + 16
    implicitHeight: 22

    Rectangle {
        x: 2
        y: 2
        width: parent.width
        height: parent.height
        radius: 7
        color: tag.look.ink
    }

    Rectangle {
        anchors.fill: parent
        radius: 7
        color: tag.fill
        border.width: 2
        border.color: tag.look.ink

        Text {
            id: caption

            anchors.centerIn: parent
            text: tag.label
            textFormat: Text.PlainText
            font: tag.look.smallFont
            color: String(tag.fill) === String(tag.look.face) ? tag.look.text : tag.look.onFill
        }
    }
}
