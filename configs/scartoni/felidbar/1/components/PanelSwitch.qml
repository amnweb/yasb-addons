import QtQuick
import QtQuick.Controls
import Yasb.Themes

Switch {
    id: toggle

    required property Theme theme
    implicitWidth: 46
    implicitHeight: 34
    leftPadding: 0
    rightPadding: 0
    topPadding: 0
    bottomPadding: 0
    opacity: enabled ? 1 : 0.55
    indicator: Rectangle {
        implicitWidth: 46
        implicitHeight: 24
        y: (toggle.height - height) / 2
        radius: height / 2
        color: toggle.checked ? toggle.theme.colors.accent : toggle.theme.colors.background
        border.width: toggle.visualFocus ? 2 : toggle.checked ? 0 : 1
        border.color: toggle.checked ? toggle.theme.colors.textOnAccent : toggle.theme.colors.textSecondary

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            x: toggle.checked ? parent.width - width - 3 : 4
            width: toggle.checked ? 17 : 13
            height: width
            radius: width / 2
            color: toggle.checked ? toggle.theme.colors.textOnAccent : toggle.theme.colors.textSecondary
            Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        }
    }
    contentItem: Item {}
}
