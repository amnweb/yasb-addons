import QtQuick
import Yasb.Themes

// Text of a panel, in the theme's font
Text {
    required property Theme theme
    property int size: 13
    // 0 is read first, 2 last
    property int rank: 0
    color: rank === 0 ? theme.colors.text : rank === 1 ? theme.colors.textSecondary : theme.colors.textTertiary
    font.family: theme.popup.font.family
    font.pixelSize: size
    textFormat: Text.PlainText
    elide: Text.ElideRight
}
