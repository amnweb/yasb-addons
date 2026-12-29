import QtQuick
import QtQuick.Controls
import Yasb.Themes

Switch {
    id: sw

    required property Theme theme

    implicitWidth: 38
    implicitHeight: 22
    padding: 0

    HoverHandler { cursorShape: Qt.PointingHandCursor }

    indicator: Rectangle {
        implicitWidth: 38
        implicitHeight: 22
        radius: 11
        color: sw.checked
            ? sw.theme.colors.accent
            : Qt.alpha(sw.theme.colors.text, sw.theme.dark ? 0.14 : 0.12)
        border.width: 1
        border.color: sw.checked ? sw.theme.colors.accent : sw.theme.colors.controlBorder

        Behavior on color {
            ColorAnimation { duration: ControlBus.motionHoverDuration }
        }

        Rectangle {
            x: sw.checked ? parent.width - width - 3 : 3
            anchors.verticalCenter: parent.verticalCenter
            width: 16
            height: 16
            radius: 8
            color: sw.checked ? sw.theme.colors.textOnAccent : sw.theme.colors.text

            Behavior on x {
                NumberAnimation { duration: ControlBus.ms(180); easing.type: Easing.OutCubic }
            }
        }
    }
}
