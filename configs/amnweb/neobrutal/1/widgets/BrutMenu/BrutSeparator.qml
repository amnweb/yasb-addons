import QtQuick
import QtQuick.Templates as T
import "../BrutKit"

T.MenuSeparator {
    id: separator

    required property Look look

    implicitWidth: 100
    implicitHeight: 10
    topPadding: 4
    bottomPadding: 4
    leftPadding: 4
    rightPadding: 6

    contentItem: Rectangle {
        implicitHeight: 2
        color: separator.look.ink
    }
}
