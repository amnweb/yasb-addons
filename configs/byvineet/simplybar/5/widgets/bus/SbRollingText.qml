pragma ComponentBehavior: Bound

import QtQuick

// A label whose digits roll to their new value. Other characters change at once.
Item {
    id: label

    property string text: ""
    property color color: "white"
    property font font
    property bool alignRight: false

    implicitWidth: row.implicitWidth
    implicitHeight: metrics.height
    baselineOffset: metrics.ascent

    Accessible.role: Accessible.StaticText
    Accessible.name: text

    FontMetrics {
        id: metrics
        font: label.font
    }

    // Right to left, so the units digit keeps its place when the number gains a digit
    Row {
        id: row
        x: label.alignRight ? label.width - width : 0
        layoutDirection: Qt.RightToLeft

        Repeater {
            model: label.text.length

            delegate: Item {
                id: slot
                required property int index
                readonly property string target: label.text.charAt(label.text.length - 1 - index)
                property string shown
                property string previous
                property real progress: 1
                // A smaller digit rolls down into place, a larger one rolls up
                property int direction: 1

                implicitWidth: current.implicitWidth
                implicitHeight: metrics.height
                clip: progress < 1

                onTargetChanged: {
                    const digits = /\d/.test(shown) && /\d/.test(target)
                    // 0 to 9 and back is a single step
                    const step = (Number(target) - Number(shown) + 10) % 10
                    direction = step < 5 ? 1 : -1
                    previous = shown
                    shown = target
                    if (digits && ControlBus.ms(220) > 0)
                        roll.restart()
                }
                Component.onCompleted: shown = target

                NumberAnimation {
                    id: roll
                    target: slot
                    property: "progress"
                    from: 0
                    to: 1
                    duration: ControlBus.ms(220)
                    easing.type: Easing.OutCubic
                }

                Text {
                    id: current
                    y: slot.direction * (1 - slot.progress) * height
                    text: slot.shown
                    textFormat: Text.PlainText
                    color: label.color
                    font: label.font
                }
                Text {
                    visible: slot.progress < 1
                    y: -slot.direction * slot.progress * height
                    text: slot.previous
                    textFormat: Text.PlainText
                    color: label.color
                    font: label.font
                }
            }
        }
    }
}
