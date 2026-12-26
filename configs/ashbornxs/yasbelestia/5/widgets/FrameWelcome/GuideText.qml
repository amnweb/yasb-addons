import QtQuick

// The guide's text, in its font and colour
Text {
    required property var guide

    color: guide.textColor
    font.family: guide.fontFamily
    font.pixelSize: 13
    textFormat: Text.PlainText
    wrapMode: Text.WordWrap
}
