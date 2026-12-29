import QtQuick
import Yasb.Themes

// The one text button of the sidebar pages
Rectangle {
    id: button

    required property Theme theme
    property string text
    property bool primary: false
    signal clicked()

    implicitWidth: label.implicitWidth + 24
    implicitHeight: 30
    radius: 9
    opacity: enabled ? 1 : 0.45
    color: primary ? Qt.alpha(theme.colors.accent, area.containsMouse ? 0.88 : 1)
        : area.containsMouse ? theme.colors.controlHover : theme.colors.control
    scale: area.pressed ? 0.95 : 1
    activeFocusOnTab: true
    border.width: activeFocus ? 1 : 0
    border.color: theme.colors.accent
    Accessible.role: Accessible.Button
    Accessible.name: text
    Keys.onReturnPressed: clicked()
    Behavior on color { ColorAnimation { duration: ControlBus.motionHoverDuration } }
    Behavior on scale { NumberAnimation { duration: ControlBus.motionPressDuration; easing.type: Easing.OutCubic } }

    Text {
        id: label
        anchors.centerIn: parent
        text: button.text
        color: button.primary ? button.theme.colors.textOnAccent : button.theme.colors.text
        font.family: button.theme.popup.font.family
        font.pixelSize: ControlBus.fs(11)
        font.weight: Font.DemiBold
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }
}
