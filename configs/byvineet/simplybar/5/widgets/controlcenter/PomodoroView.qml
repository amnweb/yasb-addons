pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Yasb.Themes
import "../bus"

// Compact Pomodoro panel: the time and its controls, then a hairline of the whole
// cycle with one segment per part, as long as the part lasts.
ColumnLayout {
    id: view

    required property Theme theme
    // The Control Center's settings object
    required property var settings

    readonly property bool focusing: PomodoroTimer.phase === "focus"
    readonly property color phaseColor: focusing ? settings.accentColor : theme.colors.success
    readonly property int rounds: Math.max(1, settings.sessionsBeforeLongBreak)
    // focus, short, focus, short, ... focus, long
    readonly property var parts: Array.from({ length: rounds * 2 }, (_, i) =>
        i % 2 === 0 ? settings.focusMinutes
            : i === rounds * 2 - 1 ? settings.longBreakMinutes : settings.shortBreakMinutes)
    readonly property int partIndex: {
        const cycle = PomodoroTimer.cycle
        const at = focusing ? cycle * 2
            : PomodoroTimer.phase === "long" ? rounds * 2 - 1 : Math.max(1, cycle * 2 - 1)
        return Math.min(at, rounds * 2 - 1)
    }
    readonly property string phaseName: focusing ? qsTr("Focus")
        : PomodoroTimer.phase === "short" ? qsTr("Short break") : qsTr("Long break")

    function clock(seconds: int): string {
        return String(Math.floor(seconds / 60)).padStart(2, "0") + ":" + String(seconds % 60).padStart(2, "0")
    }

    spacing: 8

    RowLayout {
        Layout.fillWidth: true

        SbRollingText {
            Layout.fillWidth: true
            text: view.clock(PomodoroTimer.secondsLeft)
            color: view.settings.popupTextColor
            font.family: view.settings.popupFont.family
            font.pixelSize: ControlBus.fs(34)
            font.weight: Font.Light
            font.features: ({ "tnum": 1 })
        }

        TimerControls {
            theme: view.theme
            settings: view.settings
            running: PomodoroTimer.running
            playColor: view.phaseColor
            playGlyphColor: view.focusing ? view.settings.onAccentColor : view.theme.colors.textOnAccent
            playTip: PomodoroTimer.running ? qsTr("Pause")
                : PomodoroTimer.started ? qsTr("Resume")
                : view.focusing ? qsTr("Start focus") : qsTr("Start break")
            firstGlyph: view.settings.icons.restart
            firstTip: qsTr("Restart this part")
            firstEnabled: PomodoroTimer.started
            lastGlyph: view.settings.icons.skipNext
            lastTip: view.focusing ? qsTr("Skip to break") : qsTr("Skip to focus")
            onFirst: PomodoroTimer.reset()
            onToggle: PomodoroTimer.toggle()
            onLast: PomodoroTimer.skip()
        }
    }

    // The cycle
    Row {
        id: track
        Layout.fillWidth: true
        Layout.preferredHeight: 6
        spacing: 3

        readonly property real total: view.parts.reduce((sum, m) => sum + m, 0)
        readonly property real unit: Math.max(0, width - spacing * (view.parts.length - 1)) / Math.max(1, total)

        Repeater {
            model: view.parts.length

            delegate: Rectangle {
                id: part

                required property int index
                readonly property bool isBreak: index % 2 === 1
                readonly property real filled: index < view.partIndex ? 1
                    : index > view.partIndex ? 0 : Math.max(0, Math.min(1, PomodoroTimer.progress))

                width: (view.parts[index] ?? 0) * track.unit
                height: 6
                radius: 3
                color: index === view.partIndex ? Qt.alpha(view.phaseColor, 0.35) : view.settings.mainTrackColor

                Rectangle {
                    width: parent.width * part.filled
                    height: parent.height
                    radius: parent.radius
                    color: part.isBreak ? view.theme.colors.success : view.settings.accentColor
                    opacity: part.index === view.partIndex ? 1 : 0.6
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true

        Text {
            Layout.fillWidth: true
            text: view.focusing
                ? qsTr("Focus %1 of %2").arg(Math.min(PomodoroTimer.cycle + 1, view.rounds)).arg(view.rounds)
                : view.phaseName
            color: view.settings.popupSecondaryTextColor
            font.family: view.settings.popupFont.family
            font.pixelSize: ControlBus.fs(11)
            elide: Text.ElideRight
        }
        Text {
            text: PomodoroTimer.running
                ? qsTr("Ends at %1").arg(Qt.formatTime(new Date(PomodoroTimer.now + PomodoroTimer.secondsLeft * 1000), Qt.locale().timeFormat(Locale.ShortFormat)))
                : PomodoroTimer.started ? qsTr("Paused")
                : PomodoroTimer.sessionsToday > 0
                    ? qsTr("%1 done today, %2 min").arg(PomodoroTimer.sessionsToday).arg(Math.round(PomodoroTimer.focusSecondsToday / 60))
                    : ""
            color: view.settings.popupTertiaryTextColor
            font.family: view.settings.popupFont.family
            font.pixelSize: ControlBus.fs(11)
        }
    }
}
