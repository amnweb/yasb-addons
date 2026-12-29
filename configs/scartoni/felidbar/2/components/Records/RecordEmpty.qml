import QtQuick

Text {
    required property QtObject paletteSource
    horizontalAlignment: Text.AlignHCenter
    textFormat: Text.PlainText
    wrapMode: Text.Wrap
    color: paletteSource.popupSecondaryTextColor
    font: paletteSource.popupFont
}
