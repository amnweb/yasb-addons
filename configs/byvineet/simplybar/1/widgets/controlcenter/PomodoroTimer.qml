pragma Singleton
// The one Pomodoro timer every panel shows. Adapted from YASBElestia's
// FrameUtilities (MIT License, Copyright (c) 2026 AshbornXS), itself adapted
// from the amnweb.pomodoro widget addon published in amnweb/yasb-addons
// (MIT License, Copyright (c) 2026 amnweb). YASB keeps singletons until
// it restarts, so the timer survives the bar reloading.
// See THIRD_PARTY_NOTICES.md.

import QtCore as Core
import QtQuick
import Yasb
import "../bus"

QtObject {
    id: timer

    // The panels attached to the timer; the first one's settings drive it
    property list<QtObject> widgets
    readonly property var settings: widgets.length > 0 ? widgets[0].settings : null

    readonly property string phase: saved.phase
    readonly property bool running: saved.running
    // Focus sessions since the last long break
    readonly property int cycle: saved.cycle
    // Milliseconds since 1970, moved on each second while the timer runs
    property real now: Date.now()
    readonly property int duration: 60 * (phase === "focus" ? settings?.focusMinutes ?? 25
        : phase === "short" ? settings?.shortBreakMinutes ?? 5 : settings?.longBreakMinutes ?? 15)
    readonly property int secondsLeft: running ? Math.max(0, Math.ceil((saved.endsAt - now) / 1000))
        : saved.remaining < 0 ? duration : Math.min(saved.remaining, duration)
    readonly property real progress: duration > 0 ? 1 - secondsLeft / duration : 0
    readonly property bool started: running || saved.remaining >= 0
    readonly property bool countsToday: saved.day === Qt.formatDate(new Date(now), "yyyy-MM-dd")
    readonly property int sessionsToday: countsToday ? saved.sessions : 0
    readonly property int focusSecondsToday: countsToday ? saved.focusSeconds : 0

    // A part ended; each attached panel shows it its own way
    signal ended(string phase, string next)

    // The state, kept in this addon's data folder so it carries on through
    // restarts and updates. Pre-1.1 state in the shared %LOCALAPPDATA%\YASB
    // folder is carried over once, on first load in the data folder.
    component State: Core.Settings {
        property string phase: "focus"
        property bool running: false
        property real endsAt: 0
        // Seconds left of a paused part; -1 for a part not started
        property int remaining: -1
        property int cycle: 0
        property string day: ""
        property int sessions: 0
        property int focusSeconds: 0

        location: {
            try {
                const target = ControlBus.dataFile("pomodoro.ini")
                if (target === "")
                    throw new Error("no data folder")
                // Carry pre-1.1 state over before the file is first read
                try {
                    const current = String(FileStore.read(target) || "")
                    if (current.trim().length === 0) {
                        const legacyPath = ControlBus.legacyFile("pomodoro.ini")
                        if (legacyPath !== "") {
                            const legacy = String(FileStore.read(legacyPath) || "")
                            if (legacy.trim().length > 0)
                                FileStore.write(target, legacy)
                        }
                    }
                } catch (e) { }
                return "file:///" + target.replace(/\\/g, "/")
            } catch (e) {
                return Qt.resolvedUrl("pomodoro.ini")
            }
        }
    }

    property State saved: State {}

    property Timer ticker: Timer {
        interval: 1000
        repeat: true
        running: timer.running
        triggeredOnStart: true
        onTriggered: {
            timer.now = Date.now()
            if (timer.now >= timer.saved.endsAt)
                timer.finish(timer.now - timer.saved.endsAt < 60000)
        }
    }

    function attach(widget: QtObject) {
        widgets.push(widget)
    }

    function detach(widget: QtObject) {
        widgets = Array.from(widgets).filter(item => item !== widget)
    }

    function refresh() {
        now = Date.now()
    }

    function start() {
        now = Date.now()
        saved.endsAt = now + secondsLeft * 1000
        saved.running = true
    }

    function pause() {
        saved.remaining = secondsLeft
        saved.running = false
    }

    function toggle() {
        if (running)
            pause()
        else
            start()
    }

    function reset() {
        saved.running = false
        saved.remaining = -1
    }

    function moveTo(next: string, run: bool) {
        saved.running = false
        saved.phase = next
        saved.remaining = -1
        if (run)
            start()
    }

    function skip() {
        const run = running
        if (phase === "long")
            saved.cycle = 0
        moveTo(phase === "focus" ? "short" : "focus", run)
    }

    // onTime is false for a part that ended long ago, while YASB was closed, and then nothing is announced
    function finish(onTime: bool) {
        const done = phase
        let next = "focus"
        if (done === "focus") {
            saved.cycle += 1
            countFocus(duration)
            next = saved.cycle >= (settings?.sessionsBeforeLongBreak ?? 4) ? "long" : "short"
        } else if (done === "long") {
            saved.cycle = 0
        }
        moveTo(next, onTime)
        if (onTime)
            ended(done, next)
    }

    function countFocus(seconds: int) {
        const day = Qt.formatDate(new Date(), "yyyy-MM-dd")
        if (saved.day !== day) {
            saved.day = day
            saved.sessions = 0
            saved.focusSeconds = 0
        }
        saved.sessions += 1
        saved.focusSeconds += seconds
    }
}
