pragma Singleton
// The countdown timer and stopwatch every panel shows. Like PomodoroTimer,
// the state is kept in %LOCALAPPDATA%\YASB, so it carries on through bar
// reloads, restarts and updates. Times are stored as clock timestamps, so
// nothing needs writing while a timer runs.

import QtCore as Core
import QtQuick
import Yasb

QtObject {
    id: timers

    // The panels attached; the first one announces a finished countdown
    property list<QtObject> widgets

    // Not emitted for a countdown that ran out long ago, while YASB was closed
    signal countdownFinished(int minutes)

    component State: Core.Settings {
        property int minutes: 5
        property bool running: false
        property bool paused: false
        property bool done: false
        // Milliseconds since 1970
        property real endsAt: 0
        // Seconds left of a paused countdown
        property int remaining: 0

        property bool stopwatchRunning: false
        property real stopwatchElapsed: 0
        property real stopwatchStartedAt: 0
        property string stopwatchLaps: "[]"

        location: {
            try {
                return "file:///" + FileStore.resolve("%LOCALAPPDATA%/YASB/focus-timers.ini").replace(/\\/g, "/")
            } catch (e) {
                return Qt.resolvedUrl("focus-timers.ini")
            }
        }
    }

    property State saved: State {}

    property QtObject countdown: QtObject {
        id: countdownState

        property real now: Date.now()
        readonly property int minutes: timers.saved.minutes
        readonly property int totalSeconds: minutes * 60
        readonly property bool running: timers.saved.running
        readonly property bool paused: timers.saved.paused
        readonly property bool done: timers.saved.done
        readonly property int secondsLeft: running ? Math.max(0, Math.ceil((timers.saved.endsAt - now) / 1000))
            : done ? 0 : paused ? timers.saved.remaining : totalSeconds
        readonly property real progress: totalSeconds > 0
            ? Math.max(0, Math.min(1, 1 - secondsLeft / totalSeconds)) : 0

        function reset() {
            timers.saved.running = false
            timers.saved.paused = false
            timers.saved.done = false
        }

        function setMinutes(m: int) {
            reset()
            timers.saved.minutes = Math.max(1, Math.min(180, m))
        }

        function adjustMinutes(delta: int) {
            setMinutes(Math.round(secondsLeft / 60) + delta)
        }

        function start() {
            const seconds = paused && timers.saved.remaining > 0 ? timers.saved.remaining : totalSeconds
            now = Date.now()
            timers.saved.endsAt = now + seconds * 1000
            timers.saved.done = false
            timers.saved.paused = false
            timers.saved.running = true
        }

        function pause() {
            timers.saved.remaining = Math.max(0, Math.ceil((timers.saved.endsAt - Date.now()) / 1000))
            timers.saved.paused = true
            timers.saved.running = false
        }

        function toggle() {
            if (running) pause()
            else start()
        }

        function tick() {
            now = Date.now()
            const late = now - timers.saved.endsAt
            if (late < 0)
                return
            timers.saved.done = true
            timers.saved.running = false
            if (late < 60000)
                timers.countdownFinished(minutes)
        }
    }

    property QtObject stopwatch: QtObject {
        id: stopwatchState

        property real now: Date.now()
        readonly property bool running: timers.saved.stopwatchRunning
        // Milliseconds counted so far
        readonly property real shown: timers.saved.stopwatchElapsed
            + (running ? Math.max(0, now - timers.saved.stopwatchStartedAt) : 0)
        // Newest first
        readonly property var laps: {
            try {
                return JSON.parse(timers.saved.stopwatchLaps)
            } catch (e) {
                return []
            }
        }

        function toggle() {
            const time = Date.now()
            now = time
            if (running) {
                timers.saved.stopwatchElapsed += time - timers.saved.stopwatchStartedAt
                timers.saved.stopwatchRunning = false
            } else {
                timers.saved.stopwatchStartedAt = time
                timers.saved.stopwatchRunning = true
            }
        }

        function lap() {
            if (!running)
                return
            const total = timers.saved.stopwatchElapsed + (Date.now() - timers.saved.stopwatchStartedAt)
            const next = laps.slice()
            next.unshift({ num: next.length + 1, split: total - (next.length > 0 ? next[0].total : 0), total: total })
            timers.saved.stopwatchLaps = JSON.stringify(next)
        }

        function reset() {
            timers.saved.stopwatchRunning = false
            timers.saved.stopwatchElapsed = 0
            timers.saved.stopwatchLaps = "[]"
        }
    }

    property Timer countdownTicker: Timer {
        interval: 250
        repeat: true
        running: timers.countdown.running
        triggeredOnStart: true
        onTriggered: timers.countdown.tick()
    }

    property Timer stopwatchTicker: Timer {
        interval: 100
        repeat: true
        running: timers.stopwatch.running
        triggeredOnStart: true
        onTriggered: timers.stopwatch.now = Date.now()
    }

    function attach(widget: QtObject) {
        widgets.push(widget)
    }

    function detach(widget: QtObject) {
        widgets = Array.from(widgets).filter(item => item !== widget)
    }
}
