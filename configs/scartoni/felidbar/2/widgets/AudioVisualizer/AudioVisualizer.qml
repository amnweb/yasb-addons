import QtQuick
import Yasb.Widgets

AudioVisualizer {
    // A hidden window can still have visible child items. Suspend spectrum updates until it returns.
    visible: shown && Window.visibility !== Window.Hidden && Window.visibility !== Window.Minimized
    settings {
        style: "bars"
        graphHeight: 14
        smoothness: 80
        sensitivity: 50
        autoGain: true
        framerate: 30
        freqMin: 500
        freqMax: 12000
        hideIdle: true
        hideIdleAfter: 2000
        channels: "mono"
        monoChannel: "average"
        reverse: false
        mirror: true
        barCount: 5
        barWidth: 2
        barGap: 2
        waveWidth: 80
        dotCount: 30
        dotSize: 1
        dotGap: 2
        color: theme.colors.accent
    }
}
