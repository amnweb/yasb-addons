import QtQuick

Item {
    id: logo

    property string source
    property string letter
    property int size: 24
    property color fallbackColor
    property color letterColor
    property string fontFamily

    implicitWidth: size
    implicitHeight: size

    Rectangle {
        anchors.fill: parent
        visible: image.status !== Image.Ready
        radius: width / 2
        color: logo.fallbackColor

        Text {
            anchors.centerIn: parent
            text: logo.letter.charAt(0)
            textFormat: Text.PlainText
            color: logo.letterColor
            font.family: logo.fontFamily
            font.pixelSize: Math.round(logo.size * 0.5)
            font.weight: 600
        }
    }

    Image {
        id: image

        anchors.fill: parent
        source: logo.source
        sourceSize: Qt.size(logo.size * 2, logo.size * 2)
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        mipmap: true
    }
}
