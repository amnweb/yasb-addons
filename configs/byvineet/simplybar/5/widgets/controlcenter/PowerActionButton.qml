import QtQuick
import "../bus"

Rectangle {
    id: powerActionButton

    required property var settings

    property string text: ""
    property bool primary: false
    signal clicked()

    implicitWidth: Math.max(76, powerActionLabel.implicitWidth + 24)
    implicitHeight: 36
    radius: height / 2
    color: primary
        ? (powerActionMouse.pressed
            ? Qt.darker(settings.accentColor, 1.10)
            : powerActionMouse.containsMouse
                ? Qt.alpha(settings.accentColor, 0.92)
                : settings.accentColor)
        : (powerActionMouse.pressed
            ? settings.popupPressedColor
            : powerActionMouse.containsMouse
                ? settings.popupHoverColor
                : settings.mainRaisedColor)
    border.width: primary ? 0 : 1
    border.color: settings.mainBorderColor

    Accessible.role: Accessible.Button
    Accessible.name: powerActionButton.text
    Accessible.onPressAction: powerActionButton.clicked()

    Behavior on color { ColorAnimation { duration: ControlBus.ms(140) } }
    Behavior on scale { NumberAnimation { duration: ControlBus.ms(100); easing.type: Easing.OutCubic } }

    Text {
        id: powerActionLabel
        anchors.centerIn: parent
        text: powerActionButton.text
        textFormat: Text.PlainText
        color: powerActionButton.primary
            ? powerActionButton.settings.onAccentColor
            : powerActionButton.settings.popupTextColor
        font.family: powerActionButton.settings.popupFont.family
        font.pixelSize: ControlBus.fs(12)
        font.weight: Font.DemiBold
    }

    MouseArea {
        id: powerActionMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: powerActionButton.scale = 0.97
        onReleased: powerActionButton.scale = 1
        onCanceled: powerActionButton.scale = 1
        onClicked: powerActionButton.clicked()
    }
}
