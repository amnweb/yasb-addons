pragma Singleton

import QtCore as Core
import QtQuick
import Yasb.Common

QtObject {
    id: timers

    readonly property DataFolder dataFolder: DataFolder {}

    // The panels attached; the first one announces a finished countdown
    property list<QtObject> widgets

    // Not emitted for a countdown that ran out long ago, while YASB was closed
    signal countdownFinished(int seconds)

    component State: Core.Settings {
        // Only read to carry over a length saved by an earlier version
        property int minutes: 5
        // The chosen length in seconds; -1 until one is chosen
        property int duration: -1
        // Seconds added to the countdown under way
        property int extra: 0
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
        // The chosen starting time, which is no part of the first lap
        property real stopwatchOffset: 0
        property string stopwatchLaps: "[]"

        location: {
            try {
                const path = timers.dataFolder.file("focus-timers.ini")
                return path ? ("file:///" + path.replace(/\\/g, "/")) : ""
            } catch (e) {
                return ""
            }
        }
    }

    property State saved: State {}

    property QtObject countdown: QtObject {

        property real now: Date.now()
        readonly property int chosenSeconds: timers.saved.duration >= 0 ? timers.saved.duration : timers.saved.minutes * 60
        readonly property int totalSeconds: chosenSeconds + timers.saved.extra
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
            timers.saved.extra = 0
        }

        function setSeconds(seconds: int) {
            reset()
            timers.saved.duration = Math.max(0, Math.min(359999, seconds))
        }

        // Lengthens a countdown that is running or paused
        function addSeconds(seconds: int) {
            if (running)
                timers.saved.endsAt += seconds * 1000
            else if (paused)
                timers.saved.remaining += seconds
            else
                return
            timers.saved.extra += seconds
            now = Date.now()
        }

        function start() {
            const resuming = paused && timers.saved.remaining > 0
            if (!resuming)
                timers.saved.extra = 0
            const seconds = resuming ? timers.saved.remaining : totalSeconds
            if (seconds <= 0)
                return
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
                timers.countdownFinished(totalSeconds)
        }
    }

    property QtObject stopwatch: QtObject {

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

        // Where a stopped stopwatch counts on from
        function setSeconds(seconds: int) {
            if (running || laps.length > 0)
                return
            timers.saved.stopwatchElapsed = Math.max(0, seconds) * 1000
            timers.saved.stopwatchOffset = timers.saved.stopwatchElapsed
        }

        function lap() {
            if (!running)
                return
            const total = timers.saved.stopwatchElapsed + (Date.now() - timers.saved.stopwatchStartedAt)
            const next = laps.slice()
            next.unshift({ num: next.length + 1, split: total - (next.length > 0 ? next[0].total : timers.saved.stopwatchOffset), total: total })
            timers.saved.stopwatchLaps = JSON.stringify(next)
        }

        function reset() {
            timers.saved.stopwatchRunning = false
            timers.saved.stopwatchElapsed = 0
            timers.saved.stopwatchOffset = 0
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
