import QtQuick

// In place of a repeating 16 ms Timer: beats with the clock of Motion, so what it moves shares a picture with the rest
QtObject {
    id: pacer
    property int every: 1
    property bool running: false
    signal beat()
    function start() { if (running) return; running = true; Motion.add(pacer, "beat", every, () => { beat(); return running }) }
    function stop() { running = false }
    Component.onDestruction: Motion.halt(pacer)
}
