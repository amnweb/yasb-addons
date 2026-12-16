import QtQuick

// A colored tile with a name and a value
Item {
    id: tile

    required property Look look
    property string label
    property string value
    property color fill: look.face

    readonly property bool colored: String(fill) !== String(look.face)

    implicitHeight: 56

    Rectangle {
        x: 3
        y: 3
        width: parent.width
        height: parent.height
        radius: 10
        color: tile.look.ink
    }

    Rectangle {
        anchors.fill: parent
        radius: 10
        color: tile.fill
        border.width: 2
        border.color: tile.look.ink

        Column {
            x: 10
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 20
            spacing: 2

            Text {
                width: parent.width
                elide: Text.ElideRight
                text: tile.label
                font: tile.look.smallFont
                color: tile.colored ? tile.look.onFill : tile.look.secondary
            }

            Text {
                width: parent.width
                elide: Text.ElideRight
                text: tile.value
                font: tile.look.titleFont
                color: tile.colored ? tile.look.onFill : tile.look.text
            }
        }
    }
}
