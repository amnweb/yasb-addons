import QtQuick

// A bar filled to `value`, from 0 to 1
Rectangle {
    id: meter

    property real value: 0
    property color fillColor: "white"
    property color trackColor: Qt.alpha(fillColor, 0.18)

    implicitWidth: 120
    implicitHeight: 6
    radius: height / 2
    color: trackColor

    Rectangle {
        width: Math.max(meter.height, meter.width * Math.max(0, Math.min(1, meter.value)))
        height: parent.height
        radius: parent.radius
        color: meter.fillColor
        visible: meter.value > 0

        Behavior on width {
            NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
        }
    }
}
