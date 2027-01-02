import QtQuick
import QtQuick.Controls
import Yasb.Themes

// One line to write a name on
TextField {
    id: line
    required property Theme theme
    property bool opticalHover: true
    property real opticalCornerRadius: 13
    implicitHeight: 36
    leftPadding: 13
    rightPadding: 13
    maximumLength: 100
    verticalAlignment: TextInput.AlignVCenter
    color: theme.colors.text
    placeholderTextColor: theme.colors.textTertiary
    Accessible.name: placeholderText
    ContextMenu.menu: null
    background: Rectangle {
        radius: 13
        color: Qt.alpha("#ffffff", 0.065)
        border.width: line.activeFocus ? 1.5 : 1
        border.color: Qt.alpha("#ffffff", line.activeFocus ? 0.35 : 0.115)
    }
}
