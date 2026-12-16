import QtQuick

// A raised button, which sinks into its shadow while pressed. It shows an image, a glyph and a label.
Item {
    id: raised

    required property Look look
    property string label
    property string glyph
    property int glyphSize: 13
    property string image
    property color fill: look.face
    property real radius: 8

    // Hovered or plain it is a neutral button; with a color of its own it takes the text for colored fills
    readonly property color labelColor: area.containsMouse || String(fill) === String(look.face) ? look.text : look.onFill

    signal clicked

    implicitWidth: Math.max(30, content.implicitWidth + 18)
    implicitHeight: 30
    opacity: enabled ? 1 : 0.45
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.onPressAction: raised.clicked()
    Keys.onReturnPressed: raised.clicked()
    Keys.onSpacePressed: raised.clicked()

    Rectangle {
        x: 3
        y: 3
        width: parent.width
        height: parent.height
        radius: raised.radius
        color: raised.look.ink
    }

    Rectangle {
        x: area.pressed ? 2 : 0
        y: area.pressed ? 2 : 0
        width: parent.width
        height: parent.height
        radius: raised.radius
        color: area.containsMouse ? raised.look.highlight : raised.fill
        border.width: raised.activeFocus ? 3 : 2
        border.color: raised.look.ink

        Row {
            id: content

            anchors.centerIn: parent
            spacing: 6

            Image {
                id: picture

                anchors.verticalCenter: parent.verticalCenter
                visible: raised.image !== ""
                width: 18
                height: 18
                sourceSize: Qt.size(36, 36)
                source: raised.image
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: text !== ""
                text: raised.glyph
                font.family: raised.look.iconFont.family
                font.pixelSize: raised.glyphSize
                color: raised.labelColor
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: text !== ""
                width: Math.min(implicitWidth, Math.max(0, raised.width - 18 - (picture.visible ? 24 : 0)))
                elide: Text.ElideRight
                text: raised.label
                textFormat: Text.PlainText
                font: raised.look.strongFont
                color: raised.labelColor
            }
        }
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: raised.clicked()
    }
}
