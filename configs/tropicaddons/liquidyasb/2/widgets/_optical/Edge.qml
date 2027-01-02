pragma Singleton
import QtQuick

// What the bar tells every panel about its edge. The bar fills it in, nothing here runs on its own.
QtObject {
    property bool light: false
    property bool strip: false
    // For each screen, by where it is, as two of the same model can have one name:
    // { picture: the wallpaper as Windows lays it, windows: [[left, top, right, bottom]] in the screen's pixels, or null
    // while they are not known, and then there is no strip }
    property var screens: ({})
    function tell(x, y, values) {
        const name = `${x},${y}`, next = Object.assign({}, screens)
        next[name] = Object.assign({}, next[name], values)
        screens = next
    }
}
