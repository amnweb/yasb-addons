pragma ComponentBehavior: Bound

import QtQuick
import Yasb.Themes
import "../bus"

// The three round buttons shared by Pomodoro, Timer and Stopwatch
Row {
    id: controls

    required property Theme theme
    required property var settings

    property bool running: false
    property bool canStart: true
    property string playTip: ""
    property color playColor: settings.accentColor
    property color playGlyphColor: settings.onAccentColor
    property string firstGlyph
    property string firstTip
    property bool firstEnabled: true
    property string lastGlyph
    property string lastTip
    property bool lastEnabled: true

    signal first
    signal toggle
    signal last

    spacing: 4

    SbIconButton {
        anchors.verticalCenter: parent.verticalCenter
        theme: controls.theme
        glyph: controls.firstGlyph
        tip: controls.firstTip
        enabled: controls.firstEnabled
        iconSize: 17
        onClicked: controls.first()
    }

    Rectangle {
        width: 38
        height: 38
        radius: 19
        color: controls.playColor
        opacity: controls.canStart ? 1 : 0.4
        scale: playArea.pressed ? 0.93 : 1
        Behavior on scale { NumberAnimation { duration: ControlBus.ms(110); easing.type: Easing.OutCubic } }
        activeFocusOnTab: true
        border.width: activeFocus ? 2 : 0
        border.color: controls.settings.popupTextColor
        Keys.onSpacePressed: if (controls.canStart) controls.toggle()
        Keys.onReturnPressed: if (controls.canStart) controls.toggle()
        Accessible.role: Accessible.Button
        Accessible.name: controls.playTip
        Accessible.onPressAction: if (controls.canStart) controls.toggle()

        SbGlyph {
            theme: controls.theme
            anchors.centerIn: parent
            text: controls.running ? controls.settings.icons.pause : controls.settings.icons.play
            color: controls.playGlyphColor
            font.pixelSize: 21
        }

        MouseArea {
            id: playArea
            anchors.fill: parent
            enabled: controls.canStart
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: controls.toggle()
        }

        SbToolTip {
            theme: controls.theme
            title: controls.playTip
            visible: playArea.containsMouse && !playArea.pressed
        }
    }

    SbIconButton {
        anchors.verticalCenter: parent.verticalCenter
        theme: controls.theme
        glyph: controls.lastGlyph
        tip: controls.lastTip
        enabled: controls.lastEnabled
        iconSize: 17
        onClicked: controls.last()
    }
}
