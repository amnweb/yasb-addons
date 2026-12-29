import QtQuick

// The one look for "nothing here": an icon over a short message
Column {
    id: state

    property string glyph: "inbox"
    property string title: ""
    property color color: "#9aa3b2"
    property int iconSize: 24

    spacing: 8

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: state.glyph
        color: Qt.alpha(state.color, 0.75)
        font.family: "Material Symbols Rounded"
        font.pixelSize: state.iconSize
    }

    Text {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        text: state.title
        textFormat: Text.PlainText
        color: state.color
        font.family: ControlBus.prefs.fontFamily
        font.pixelSize: 12
    }
}
