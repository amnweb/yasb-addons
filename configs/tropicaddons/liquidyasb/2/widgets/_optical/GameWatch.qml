import QtQuick
import Yasb

// Waits for a game to give the screen back, while the bar sleeps and nothing else of it runs. The window in front tells
// when it changes. When the same window only becomes smaller nobody does, so its size is asked for once a second, of
// Windows' compositor and only for that moment: nothing of the game itself is opened or read.
Item {
    id: watch

    property alias screenName: front.screenName
    property int filler: 0
    // A size this window had while the watcher still called the screen full
    property string cleared: ""
    readonly property alias tracker: front

    // Another window is in front
    signal gone()
    // The window filled the screen and does not any more
    signal shrunk()
    // The window never looked as large as the screen from here
    signal unsure(size: string)

    // The screen it was seen to fill
    property string filled: ""

    visible: false

    ActiveWindowTracker {
        id: front
        monitorExclusive: true
        onWindowChanged: leaving.restart()
    }
    Timer {
        id: leaving
        interval: 350
        onTriggered: if (!front.hasWindow || front.window?.hwnd !== watch.filler) watch.gone()
    }
    WindowThumbnail { id: size }
    Timer { interval: 1000; repeat: true; running: watch.filler !== 0; onTriggered: if (!again.running && watch.small()) again.start() }
    // A change of the display's resolution moves window and screen one after the other
    Timer { id: again; interval: 250; onTriggered: if (watch.small()) watch.tell() }

    property int w: 0
    property int h: 0
    function small() {
        size.hwnd = filler
        w = size.sourceWidth; h = size.sourceHeight
        size.hwnd = 0
        const sw = Math.round(Screen.width*Screen.devicePixelRatio), sh = Math.round(Screen.height*Screen.devicePixelRatio)
        // Gone or minimized, which the window in front tells
        if (w < 1 || h < 1) return false
        if (w < sw - 1 || h < sh - 1) return true
        filled = sw + "x" + sh
        return false
    }
    function tell() {
        const screen = Math.round(Screen.width*Screen.devicePixelRatio) + "x" + Math.round(Screen.height*Screen.devicePixelRatio)
        if (filled === screen) { shrunk(); return }
        const now = filler + " " + w + "x" + h + " " + screen
        if (now !== cleared) unsure(now)
    }
}
