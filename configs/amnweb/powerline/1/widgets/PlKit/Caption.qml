import QtQuick
import QtQuick.Layouts
import Yasb.Themes

// A small heading over a group in a popup, with a line to the popup's edge
RowLayout {
    id: caption

    required property Theme theme
    property string text

    Layout.fillWidth: true
    Layout.topMargin: 2
    spacing: 8

    Text {
        text: caption.text.toUpperCase()
        textFormat: Text.PlainText
        color: caption.theme.colors.textTertiary
        font.family: caption.theme.popup.font.family
        font.pixelSize: 11
        font.weight: Font.Bold
        font.letterSpacing: 1
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignVCenter
        implicitHeight: 1
        color: caption.theme.colors.divider
    }
}
