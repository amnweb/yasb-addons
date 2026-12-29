import QtQuick
import QtQuick.Controls
import Yasb.Themes
import "."

// Themed hover tooltip: a title and an optional state line.
ToolTip {
    id: tip

    required property Theme theme
    property string title: ""
    property string detail: ""

    popupType: Popup.Window
    delay: 350
    padding: 7
    leftPadding: 11
    rightPadding: 11
    x: parent ? Math.round((parent.width - width) / 2) : 0
    y: parent ? parent.height + 7 : 0

    contentItem: Column {
        spacing: 1
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: tip.title
            textFormat: Text.PlainText
            color: tip.theme.colors.text
            font.family: tip.theme.popup.font.family
            font.pixelSize: ControlBus.fs(11)
            font.weight: Font.DemiBold
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: tip.detail !== ""
            text: tip.detail
            textFormat: Text.PlainText
            color: tip.theme.colors.textSecondary
            font.family: tip.theme.popup.font.family
            font.pixelSize: ControlBus.fs(10)
        }
    }

    background: Rectangle {
        color: tip.theme.popup.background
        radius: 9
        border.width: 1
        border.color: tip.theme.colors.border
    }

    enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: ControlBus.ms(120) } }
    exit: Transition { NumberAnimation { property: "opacity"; from: 1; to: 0; duration: ControlBus.ms(80) } }
}
