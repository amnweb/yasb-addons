import QtQuick
import QtQuick.Controls
import Yasb.Themes

Item {
    id: button

    required property Theme theme
    property string glyph
    property int iconSize: 14
    property int boxSize: 30
    property int cornerRadius: Math.round(boxSize / 2)
    property color iconColor: theme.colors.text
    property string tip: ""
    property bool active: false

    signal clicked

    implicitWidth: boxSize
    implicitHeight: boxSize
    opacity: enabled ? 1 : 0.4
    scale: buttonArea.pressed ? 0.90 : 1
    Accessible.role: Accessible.Button
    Accessible.name: tip
    Accessible.onPressAction: button.clicked()

    Behavior on scale {
        NumberAnimation { duration: ControlBus.motionPressDuration; easing.type: Easing.OutCubic }
    }

    Rectangle {
        anchors.fill: parent
        radius: button.cornerRadius
        color: button.active
            ? Qt.alpha(button.theme.colors.accent, button.theme.dark ? 0.20 : 0.14)
            : buttonArea.pressed
                ? button.theme.colors.pressed
                : buttonArea.containsMouse
                    ? button.theme.colors.hover
                    : "transparent"

        Behavior on color {
            ColorAnimation { duration: ControlBus.motionHoverDuration }
        }
    }

    SbGlyph {
        theme: button.theme
        anchors.centerIn: parent
        text: button.glyph
        color: button.active ? button.theme.colors.accent : button.iconColor
        font.pixelSize: button.iconSize

        Behavior on color {
            ColorAnimation { duration: ControlBus.motionHoverDuration }
        }
    }

    ToolTip {
        popupType: Popup.Window
        visible: button.tip !== "" && buttonArea.containsMouse && !buttonArea.pressed
        delay: 420
        text: button.tip
        y: button.height + 6
        font.family: button.theme.popup.font.family
        font.pixelSize: 11
        font.weight: Font.Medium
        padding: 7
        leftPadding: 10
        rightPadding: 10
        palette.text: button.theme.colors.text

        contentItem: Text {
            text: button.tip
            textFormat: Text.PlainText
            color: button.theme.colors.text
            font.family: button.theme.popup.font.family
            font.pixelSize: 11
            font.weight: Font.Medium
        }

        background: Rectangle {
            color: button.theme.popup.background
            radius: Math.min(10, button.theme.popup.radius)
            border.width: 1
            border.color: button.theme.colors.border
        }

        enter: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: ControlBus.motionFadeDuration; easing.type: Easing.OutCubic }
                NumberAnimation { property: "scale"; from: 0.94; to: 1; duration: ControlBus.motionFadeDuration; easing.type: Easing.OutCubic }
            }
        }
        exit: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; from: 1; to: 0; duration: Math.round(ControlBus.motionFadeDuration * ControlBus.motionExitScale); easing.type: Easing.InCubic }
                NumberAnimation { property: "scale"; from: 1; to: 0.96; duration: Math.round(ControlBus.motionFadeDuration * ControlBus.motionExitScale); easing.type: Easing.InCubic }
            }
        }
    }

    MouseArea {
        id: buttonArea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }
}
