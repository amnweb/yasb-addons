import QtQuick

// A favourite's star and a saved Wallhaven picture's mark
Rectangle {
    id: badges

    // The picker, for its sizes, colours and functions
    required property var picker
    property bool favorite
    property bool keptLocally

    visible: favorite || keptLocally
    width: badgeRow.implicitWidth + 10
    height: 22
    radius: 11
    color: Qt.alpha("#000000", 0.45)

    Row {
        id: badgeRow

        anchors.centerIn: parent
        spacing: 4

        Text {
            visible: badges.favorite
            text: "star"
            color: "#ffffff"
            font.family: picker.iconFont.family
            font.pixelSize: 14
            font.variableAxes: { "FILL": 1 }
        }
        Text {
            visible: badges.keptLocally
            text: "download_done"
            color: "#ffffff"
            font.family: picker.iconFont.family
            font.pixelSize: 14
        }
    }
}
