import QtQuick
import QtQuick.Controls

ScrollBar {
    id: scroll

    required property color ink

    policy: ScrollBar.AlwaysOff
    padding: 2
    implicitWidth: 10
    minimumSize: 0.08
    background: Item {}
    contentItem: Rectangle {
        radius: width / 2
        color: Qt.alpha(scroll.ink, scroll.pressed ? 0.78 : scroll.hovered ? 0.58 : 0.36)
        visible: scroll.size < 1
    }
}
