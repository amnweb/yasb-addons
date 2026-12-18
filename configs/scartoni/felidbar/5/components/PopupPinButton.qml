pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Yasb.Common
import "../themes/ColorSchemes"

Button {
    id: pinButton

    required property BackdropPopup panelWindow
    readonly property color accent: panelWindow.theme.colors.accent

    implicitWidth: 36
    implicitHeight: 36
    leftPadding: 0
    rightPadding: 0
    topPadding: 0
    bottomPadding: 0
    Accessible.name: panelWindow.pinned ? ColorSchemes.translate("popup.unpinPanel") : ColorSchemes.translate("popup.pinPanel")
    Accessible.checkable: true
    Accessible.checked: panelWindow.pinned
    onClicked: panelWindow.pinned = !panelWindow.pinned

    HoverHandler { cursorShape: Qt.PointingHandCursor }

    background: Rectangle {
        radius: height / 2
        color: pinButton.panelWindow.pinned ? pinButton.accent
            : pinButton.hovered ? pinButton.panelWindow.theme.colors.controlHover : pinButton.panelWindow.theme.colors.card
        border.width: pinButton.visualFocus ? 1 : 0
        border.color: pinButton.panelWindow.pinned ? pinButton.panelWindow.theme.colors.textOnAccent : pinButton.accent
    }

    contentItem: Text {
        text: pinButton.panelWindow.pinned ? "\ue6f9" : "\uf10d"
        color: pinButton.panelWindow.pinned ? pinButton.panelWindow.theme.colors.textOnAccent : pinButton.accent
        font.family: pinButton.panelWindow.theme.popup.iconFont.family
        font.pixelSize: 15
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }

    Connections {
        target: pinButton.panelWindow

        function onVisibleChanged() {
            if (!pinButton.panelWindow.visible)
                pinButton.panelWindow.pinned = false
        }
    }
}
