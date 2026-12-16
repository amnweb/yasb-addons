import QtQuick
import QtQuick.Controls
import Yasb.Themes

// A slider that looks the same in every Qt Quick Controls style: a rounded track filled to the value, and a round
// handle in the accent
Slider {
    id: slider

    required property Theme theme
    property color fillColor: theme.colors.accent
    property color trackColor: theme.colors.card
    property color ringColor: theme.popup.background

    implicitHeight: 24
    leftPadding: 0
    rightPadding: 0
    topPadding: 0
    bottomPadding: 0
    opacity: enabled ? 1 : 0.5

    background: Rectangle {
        x: slider.leftPadding
        y: slider.topPadding + (slider.availableHeight - height) / 2
        width: slider.availableWidth
        height: 4
        radius: 2
        color: slider.trackColor

        Rectangle {
            width: slider.visualPosition * parent.width
            height: parent.height
            radius: parent.radius
            color: slider.fillColor
        }
    }

    handle: Rectangle {
        x: slider.leftPadding + slider.visualPosition * (slider.availableWidth - width)
        y: slider.topPadding + (slider.availableHeight - height) / 2
        width: slider.pressed || slider.hovered ? 16 : 14
        height: width
        radius: width / 2
        color: slider.fillColor
        border.width: 3
        border.color: slider.ringColor

        Behavior on width {
            NumberAnimation { duration: 100 }
        }
    }
}
