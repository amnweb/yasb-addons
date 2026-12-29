pragma ComponentBehavior: Bound

import QtQuick
import "../bus"

// Hours, minutes and seconds in one line. When editable, each part can be typed into,
// scrolled with the mouse wheel, or stepped with the Up and Down keys.
Row {
    id: field

    // The Control Center's settings object
    required property var settings
    property int seconds: 0
    property bool editable: true
    property color textColor: settings.popupTextColor

    readonly property int maxSeconds: 99 * 3600 + 59 * 60 + 59
    readonly property bool editing: hoursPart.focused || minutesPart.focused || secondsPart.focused

    signal edited(int seconds)
    // A part was clicked: the panel has to take the keyboard before typing works
    signal keyboardNeeded(Item input)

    spacing: 6

    function sync() {
        hoursPart.show(Math.floor(seconds / 3600))
        minutesPart.show(Math.floor(seconds % 3600 / 60))
        secondsPart.show(seconds % 60)
    }

    function typedSeconds(): int {
        return Math.min(maxSeconds, hoursPart.read() * 3600 + minutesPart.read() * 60 + secondsPart.read())
    }

    function bump(step: int) {
        edited(Math.max(0, Math.min(maxSeconds, seconds + step)))
        Qt.callLater(field.sync)
    }

    // While typing, only a change from outside (Clear, Reset) rewrites the parts
    onSecondsChanged: if (!editing || seconds !== typedSeconds()) sync()
    // Also tidies "90 min" into "1 h 30 min" once typing is over
    onEditingChanged: if (!editing) sync()
    onEditableChanged: {
        if (!editable) {
            hoursPart.release()
            minutesPart.release()
            secondsPart.release()
        }
        sync()
    }
    Component.onCompleted: sync()

    component Part: Row {
        id: part

        property string unit
        property string name
        property int step: 1
        readonly property bool focused: input.activeFocus

        // Read straight from the input: a binding on its text lags behind textEdited
        function read(): int {
            return Number(input.text) || 0
        }

        function show(n: int) {
            input.text = String(n).padStart(2, "0")
        }

        function release() {
            input.focus = false
        }

        spacing: 1

        Rectangle {
            width: input.width + 4
            height: input.height
            radius: 14
            color: input.activeFocus || (field.editable && area.containsMouse)
                ? field.settings.mainRaisedColor : "transparent"

            TextInput {
                id: input
                anchors.centerIn: parent
                // While counting, the rolling digits stand in for the input
                opacity: field.editable ? 1 : 0
                width: Math.max(implicitWidth, digits.advanceWidth)
                horizontalAlignment: TextInput.AlignHCenter
                readOnly: !field.editable
                activeFocusOnTab: field.editable
                selectByMouse: false
                maximumLength: 2
                validator: IntValidator { bottom: 0; top: 99 }
                inputMethodHints: Qt.ImhDigitsOnly
                color: field.textColor
                selectionColor: Qt.alpha(field.settings.accentColor, 0.35)
                selectedTextColor: field.textColor
                font.family: field.settings.popupFont.family
                font.pixelSize: ControlBus.fs(32)
                font.weight: Font.Light
                font.features: ({ "tnum": 1 })
                Accessible.name: part.name

                onActiveFocusChanged: if (activeFocus) selectAll()
                onTextEdited: field.edited(field.typedSeconds())
                onAccepted: focus = false
                Keys.onUpPressed: field.bump(part.step)
                Keys.onDownPressed: field.bump(-part.step)

                TextMetrics {
                    id: digits
                    font: input.font
                    text: "00"
                }
            }

            SbRollingText {
                anchors.centerIn: parent
                visible: !field.editable
                text: input.text
                color: input.color
                font: input.font
            }

            MouseArea {
                id: area
                anchors.fill: parent
                enabled: field.editable
                hoverEnabled: true
                cursorShape: Qt.IBeamCursor
                onClicked: field.keyboardNeeded(input)
                onWheel: wheel => {
                    if (wheel.angleDelta.y !== 0)
                        field.bump(wheel.angleDelta.y > 0 ? part.step : -part.step)
                }
            }
        }

        Text {
            y: input.y + input.baselineOffset - baselineOffset
            text: part.unit
            color: field.settings.popupTertiaryTextColor
            font.family: field.settings.popupFont.family
            font.pixelSize: ControlBus.fs(12)
        }
    }

    Part { id: hoursPart; unit: qsTr("h"); name: qsTr("Hours"); step: 3600 }
    Part { id: minutesPart; unit: qsTr("m"); name: qsTr("Minutes"); step: 60 }
    Part { id: secondsPart; unit: qsTr("s"); name: qsTr("Seconds") }
}
