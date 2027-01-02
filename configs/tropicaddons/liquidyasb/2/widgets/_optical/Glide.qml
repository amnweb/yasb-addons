import QtQuick

// In place of a Behavior with a NumberAnimation: value follows goal, stepped by the clock of Motion
QtObject {
    id: glide
    property real goal: 0
    property real value: goal
    property bool on: true
    property int duration: 250
    property int curve: Easing.Linear
    property real overshoot: 1.70158
    property int every: 1
    property bool ready: false
    onGoalChanged: {
        if (!ready) return
        if (on && duration > 0) Motion.glide(glide, "value", value, goal, duration, curve, overshoot, every)
        else { Motion.halt(glide, "value"); value = goal }
    }
    // Until here value was bound to goal
    Component.onCompleted: { value = goal; ready = true }
    Component.onDestruction: Motion.halt(glide)
}
