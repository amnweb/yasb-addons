import QtQuick
import Yasb.Themes

Text {
    required property Theme theme

    textFormat: Text.PlainText
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    color: theme.colors.text
    font.family: theme.popup.iconFont.family
    font.weight: theme.popup.iconFont.weight
    font.variableAxes: theme.popup.iconFont.variableAxes
}
