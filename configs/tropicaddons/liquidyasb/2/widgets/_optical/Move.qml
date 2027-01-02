import QtQuick

// In place of a NumberAnimation that names its target: the same movement, stepped by the clock of Motion
SequentialAnimation {
    id: move
    property var target: null
    property string name
    // Undefined: from where it is
    property var from
    property real to: 0
    property int duration: 250
    property int curve: Easing.Linear
    property real overshoot: 1.70158
    // 1: at every beat of the clock, 2: at every second one
    property int every: 1
    // For a wide way: 100 steps a second
    property bool fast: false
    // Part of a sequence or of several beside each other, which cannot be told that this one is done and waits
    // out the time instead. The outer animation calls Motion.halt(target) when it is stopped.
    property bool inner: false
    ScriptAction {
        script: {
            if (move.from !== undefined) move.target[move.name] = move.from
            if (move.duration > 0) Motion.glide(move.target, move.name, move.target[move.name], move.to, move.duration, move.curve, move.overshoot, move.every, () => { if (!move.inner) move.complete() }, move.fast)
        }
    }
    // The movement ends it, this is only the longest it may take
    PauseAnimation { duration: move.duration > 0 && !move.inner ? move.duration + 500 : move.duration }
    ScriptAction { script: { Motion.halt(move.target, move.name); move.target[move.name] = move.to } }
    onStopped: Motion.halt(target, name)
}
