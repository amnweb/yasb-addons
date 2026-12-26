import QtQuick

// A Material Symbols icon in the guide
Text {
    required property var guide

    color: guide.secondaryColor
    font.family: guide.iconFamily
    font.pixelSize: 20
}
