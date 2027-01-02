import QtQuick

// A glyph of Material Symbols
Text {
    property int size: 17
    FontLoader { id: rounded; source: Qt.resolvedUrl("../../assets/MaterialSymbolsRounded.ttf") }
    font.family: rounded.name
    font.pixelSize: size
    textFormat: Text.PlainText
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    Accessible.ignored: true
}
