pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects

Item {
    id: picture

    property alias source: image.source
    property alias status: image.status
    property real radius: 14

    layer.enabled: visible && status === Image.Ready
    layer.effect: MultiEffect {
        maskEnabled: true
        maskSource: pictureMask
    }

    Image {
        id: image
        anchors.fill: parent
        sourceSize: Qt.size(100, 100)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
    Rectangle {
        id: pictureMask
        anchors.fill: parent
        radius: picture.radius
        layer.enabled: true
        visible: false
    }
}
