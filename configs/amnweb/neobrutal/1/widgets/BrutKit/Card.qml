import QtQuick

// An outlined card on its colored slab. Its children stack in a column.
Item {
    id: card

    required property Look look
    default property alias content: body.data
    property alias spacing: body.spacing
    property int inset: 16
    property color fill: look.paper

    implicitHeight: body.implicitHeight + 2 * inset

    Rectangle {
        x: card.look.shadow
        y: card.look.shadow
        width: card.width
        height: card.height
        radius: card.look.radius
        color: card.look.slab
        border.width: 2
        border.color: card.look.ink
    }

    Rectangle {
        anchors.fill: parent
        radius: card.look.radius
        color: card.fill
        border.width: 2
        border.color: card.look.ink
    }

    Column {
        id: body

        x: card.inset
        y: card.inset
        width: card.width - 2 * card.inset
    }
}
