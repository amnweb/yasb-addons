import QtQuick
import QtQuick.Layouts
import Yasb.Themes

// A name and its value on one line, for the details in a popup
RowLayout {
    id: info

    required property Theme theme
    property string label
    property string value
    property color labelColor: theme.colors.textSecondary
    property color valueColor: theme.colors.text
    property font font
    font.family: theme.popup.font.family
    font.pixelSize: 12

    Layout.fillWidth: true
    spacing: 12

    Text {
        text: info.label
        textFormat: Text.PlainText
        color: info.labelColor
        font: info.font
    }

    Text {
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignRight
        text: info.value
        textFormat: Text.PlainText
        elide: Text.ElideMiddle
        color: info.valueColor
        font: info.font
    }
}
