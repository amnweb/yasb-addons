import QtQuick
import QtQuick.Templates as T

T.Slider {
    id: slider

    required property Look look
    property color fill: look.accent

    implicitWidth: 120
    implicitHeight: 24
    opacity: enabled ? 1 : 0.45

    background: Rectangle {
        x: slider.leftPadding
        y: slider.topPadding + (slider.availableHeight - height) / 2
        width: slider.availableWidth
        height: 14
        radius: 7
        color: slider.look.face
        border.width: 2
        border.color: slider.look.ink

        Rectangle {
            width: Math.max(height, slider.visualPosition * parent.width)
            height: parent.height
            radius: parent.radius
            color: slider.fill
            border.width: 2
            border.color: slider.look.ink
        }
    }

    handle: Item {
        x: slider.leftPadding + slider.visualPosition * (slider.availableWidth - width)
        y: slider.topPadding + (slider.availableHeight - height) / 2
        implicitWidth: 18
        implicitHeight: 20

        Rectangle {
            x: 2
            y: 2
            width: parent.width
            height: parent.height
            radius: 6
            color: slider.look.ink
        }

        Rectangle {
            anchors.fill: parent
            radius: 6
            color: slider.pressed ? slider.look.highlight : slider.look.paper
            border.width: 2
            border.color: slider.look.ink
        }
    }
}
