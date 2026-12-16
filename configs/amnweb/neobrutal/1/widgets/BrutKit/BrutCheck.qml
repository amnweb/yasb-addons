import QtQuick
import QtQuick.Templates as T

T.CheckBox {
    id: box

    required property Look look

    implicitWidth: caption.implicitWidth
    implicitHeight: 24

    indicator: Rectangle {
        y: 2
        width: 20
        height: 20
        radius: 6
        color: box.checked ? box.look.accent : box.look.face
        border.width: 2
        border.color: box.look.ink

        Text {
            anchors.centerIn: parent
            visible: box.checked
            text: "\ue73e"
            font.family: box.look.iconFont.family
            font.pixelSize: 12
            color: box.look.onFill
        }
    }

    contentItem: Text {
        id: caption

        leftPadding: 28
        verticalAlignment: Text.AlignVCenter
        text: box.text
        font: box.look.smallFont
        color: box.look.text
    }
}
