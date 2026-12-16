import QtQuick
import Yasb.Themes

// A round glyph button for popups
Item {
    id: button

    required property Theme theme
    property string glyph
    property string label
    property real size: 32
    property int iconSize: 15
    // Filled with the accent, such as for play
    property bool highlighted: false
    property color color: highlighted ? theme.colors.textOnAccent : theme.colors.text
    property font iconFont
    iconFont.family: theme.popup.iconFont.family
    iconFont.weight: theme.popup.iconFont.weight
    iconFont.variableAxes: theme.popup.iconFont.variableAxes

    signal clicked()

    implicitWidth: size
    implicitHeight: size
    opacity: enabled ? 1 : 0.4
    activeFocusOnTab: enabled
    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.onPressAction: clicked()
    Keys.onReturnPressed: clicked()
    Keys.onSpacePressed: clicked()

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: button.highlighted
            ? (area.pressed ? Qt.darker(button.theme.colors.accent, 1.15)
                : area.containsMouse ? Qt.lighter(button.theme.colors.accent, 1.1) : button.theme.colors.accent)
            : area.pressed ? button.theme.colors.pressed : area.containsMouse ? button.theme.colors.hover : "transparent"

        Behavior on color {
            ColorAnimation { duration: 120 }
        }
    }

    Text {
        anchors.centerIn: parent
        text: button.glyph
        textFormat: Text.PlainText
        color: button.color
        font.family: button.iconFont.family
        font.weight: button.iconFont.weight
        font.variableAxes: button.iconFont.variableAxes
        font.pixelSize: button.iconSize
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }
}
