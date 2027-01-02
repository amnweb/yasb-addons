import QtQuick

// In place of a Behavior with a SpringAnimation: value swings to goal, stepped by the clock of Motion. Qt moves its
// springs in steps of 16 ms as well, so the way is the same.
QtObject {
    id: coil
    property real goal: 0
    property real value: goal
    property bool on: true
    property real spring: 5
    property real damping: 0.3
    property real epsilon: 0.004
    property real speed: 0
    property bool moving: false
    property bool ready: false
    onGoalChanged: {
        if (!ready) return
        if (!on) { rest(); return }
        // One that still swings is only turned round
        if (moving) return
        moving = true
        Motion.add(coil, "value", 1, () => {
            speed += spring*(goal-value) - damping*speed
            value += speed*0.016
            if (Math.abs(speed) >= epsilon || Math.abs(goal-value) >= epsilon) return true
            rest()
            return false
        })
    }
    function rest() {
        Motion.halt(coil, "value")
        moving = false
        speed = 0
        value = goal
    }
    Component.onCompleted: { value = goal; ready = true }
    Component.onDestruction: Motion.halt(coil)
}
