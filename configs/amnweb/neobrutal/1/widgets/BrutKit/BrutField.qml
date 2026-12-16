import QtQuick
import QtQuick.Controls

TextField {
    id: field

    required property Look look

    implicitHeight: 34
    leftPadding: 10
    rightPadding: 10
    topPadding: 6
    bottomPadding: 6
    verticalAlignment: TextInput.AlignVCenter
    color: look.text
    placeholderTextColor: look.tertiary
    selectionColor: look.accent
    selectedTextColor: look.text
    font: look.strongFont

    background: Rectangle {
        radius: 8
        color: field.look.face
        border.width: field.activeFocus ? 3 : 2
        border.color: field.look.ink
    }
}
