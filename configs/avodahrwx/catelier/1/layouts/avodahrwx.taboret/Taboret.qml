pragma ComponentBehavior: Bound

import QtQuick
import Yasb.Bar

// Taboret: a floating bar of pills for a bar at the top or bottom of the screen. Launcher, window manager and window
// on the left, the time in the middle, and media, metrics, controls, status and power on the right, with an end pill
// after power for one last icon, such as the Prefs button. config.yaml lists each pill's widgets under its name.
// Corners and spacing follow the Purrlescence theme's radius and density.
BarBase {
    id: taboret

    readonly property var purr: theme["purrlescence"] ?? null // qmllint disable missing-property
    readonly property int gap: purr?.pillGap ?? 8

    // Where a pill starts when it follows `pill`, or ends when it comes before it: one gap away, or none when that
    // pill is empty
    function after(pill: Item): real {
        return pill.width > 0 ? pill.x + pill.width + gap : pill.x
    }

    function before(pill: Item, width: real): real {
        return (pill.width > 0 ? pill.x - gap : pill.x) - width
    }

    color: theme.bar.background
    radius: purr?.radius ?? 8
    // Purrlescence's barBorder setting; with another theme, no outline
    border.width: purr?.barBorderWidth ?? 0
    padding: 4

    PillSlot {
        id: launcherPill

        name: "launcher"
        bar: taboret
        iconOnly: true
    }

    PillSlot {
        id: wmPill

        name: "wm"
        bar: taboret
        x: taboret.after(launcherPill)
    }

    PillSlot {
        id: windowPill

        name: "window"
        bar: taboret
        x: taboret.after(wmPill)
        // Up to the time, so a long title never runs under it
        maxWidth: Math.max(0, timePill.x - taboret.gap - x)
    }

    PillSlot {
        id: timePill

        name: "time"
        bar: taboret
        x: Math.round((parent.width - width) / 2)
    }

    // The last pill on the right; with nothing in it, it takes no room and power sits at the end. It has the narrow ends
    // of the other pills, so a thin button such as the Prefs dots keeps it small
    PillSlot {
        id: endPill

        name: "end"
        bar: taboret
        x: parent.width - width
    }

    PillSlot {
        id: powerPill

        name: "power"
        bar: taboret
        iconOnly: true
        x: taboret.before(endPill, width)
    }

    PillSlot {
        id: statusPill

        name: "status"
        bar: taboret
        x: taboret.before(powerPill, width)
    }

    PillSlot {
        id: controlsPill

        name: "controls"
        bar: taboret
        x: taboret.before(statusPill, width)
    }

    PillSlot {
        id: metricsPill

        name: "metrics"
        bar: taboret
        x: taboret.before(controlsPill, width)
    }

    PillSlot {
        id: mediaPill

        name: "media"
        bar: taboret
        x: taboret.before(metricsPill, width)
        // On a narrow bar the pills to its right can't move, so this one gives way: it stops one gap short of the time
        maxWidth: Math.max(0, (metricsPill.width > 0 ? metricsPill.x - taboret.gap : metricsPill.x)
            - taboret.after(timePill))
    }
}
