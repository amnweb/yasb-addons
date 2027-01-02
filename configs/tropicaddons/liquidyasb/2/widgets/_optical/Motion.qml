pragma Singleton
import QtQuick

// One clock for everything that moves. Qt steps an animation at the display's rate, so on a 200 Hz display every
// NumberAnimation made the bar and Windows draw 200 pictures a second, and two that overlapped drew at their own
// moments. Here all of them step together, about 60 times a second, and the clock stands still when nothing moves.
QtObject {
    id: clock
    // Something that crosses a lot of the screen at once shows its steps, so while such a thing moves, for a third
    // of a second or so, the clock goes faster for all. Set and not bound: what moves can end another movement while
    // the pace changes, which as a binding would turn on itself.
    property int beat: 16
    function setPace() {
        beat = going.some(one => one.fast) ? 10 : 16
        if (pace.interval !== beat) pace.interval = beat
    }
    property int count: 0
    // { owner, name, every, fast, spent, last, step }
    property var going: []
    readonly property Timer pace: Timer { interval: 16; repeat: true; onTriggered: clock.tick() }

    function tick() {
        ++count
        const now = Date.now()
        for (const one of going.slice()) {
            if (one.gone || count % one.every) continue
            // After a hitch, as when a panel is made at its first opening, it goes on from where it was seen last
            // instead of jumping ahead
            one.spent += Math.min(now-one.last, (one.spent > 0 ? 1.5 : 1)*beat*one.every)
            one.last = now
            try { if (one.step(one.spent) === false) drop(one) } catch (gone) { drop(one) }
        }
        if (going.length === 0) pace.stop()
    }
    function drop(one) {
        one.gone = true
        going = going.filter(other => other !== one)
        setPace()
    }
    // Ends what moves this property of the owner, or all that moves on it
    function halt(owner, name) {
        for (const one of going.slice()) if (one.owner === owner && (name === undefined || one.name === name)) drop(one)
    }
    function add(owner, name, every, step, fast) {
        halt(owner, name)
        const one = { owner: owner, name: name, every: Math.max(1, every ?? 1), fast: fast === true, spent: 0, last: Date.now(), step: step, gone: false }
        going = going.concat([one])
        setPace()
        if (!pace.running) pace.start()
        return one
    }
    function glide(owner, name, from, to, duration, curve, overshoot, every, done, fast) {
        const one = add(owner, name, every, spent => {
            const t = Math.min(1, spent/duration)
            owner[name] = t < 1 ? from + (to-from)*eased(t, curve, overshoot) : to
            if (t < 1) return true
            drop(one)
            done?.()
            return false
        }, fast)
    }
    function eased(t, curve, overshoot) {
        const u = 1-t
        switch (curve) {
        case Easing.InQuad: return t*t
        case Easing.OutQuad: return 1-u*u
        case Easing.InOutQuad: return t < 0.5 ? 2*t*t : 1-2*u*u
        case Easing.InCubic: return t*t*t
        case Easing.OutCubic: return 1-u*u*u
        case Easing.InOutCubic: return t < 0.5 ? 4*t*t*t : 1-4*u*u*u
        case Easing.OutBack: return 1 - u*u*((overshoot+1)*u - overshoot)
        default: return t
        }
    }
}
