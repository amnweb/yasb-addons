import QtQuick
import Yasb

// Bends the window under the bar at the glass's edge, live. Windows' compositor draws that window's picture straight
// from the graphics card, one screen row at a time, so no pixel of it is captured or read here.
// It lies under the bar's blur, which is then only behind the capsules the text sits on.
Window {
    id: lens

    required property Item glass
    // The window in front under the bar and its place on the screen, or null: { hwnd, x, y, w, h, pictureX, pictureY }
    // in the screen's pixels
    property var under: null
    // Under the bar with nothing in it, only to make Windows draw the blur above it anew
    property bool waking: false
    readonly property int hwnd: under?.hwnd ?? 0
    readonly property var barWindow: glass.Window.window
    readonly property real ratio: Screen.devicePixelRatio
    // The window itself can be larger than asked for, so the glass has its own size
    readonly property real lensW: Math.max(1, glass.width - 16)
    readonly property real lensH: Math.max(1, glass.height - 4)
    readonly property int rows: Math.max(1, Math.round(lensH * ratio))
    // Right after a resize the picture still has the old size
    readonly property bool covers: under !== null && Math.abs(probe.sourceWidth - under.w) <= 8 * ratio
        && Math.abs(probe.sourceHeight - under.h) <= 8 * ratio
    // Where the glass rests, and the picture's corner seen from there, in the screen's pixels
    property int restY: 0
    readonly property int restX: Math.round((glass.barOriginX + 8) * ratio)
    readonly property int pictureX: under ? under.pictureX - restX : 0
    readonly property int pictureY: under ? under.pictureY - restY : 0
    readonly property real reachLeft: under ? (under.x - restX) / ratio : 0
    readonly property real reachRight: under ? (Math.min(under.x + under.w, under.pictureX + probe.sourceWidth) - restX) / ratio : 0
    // The same edge as the wallpaper glass in refresh-glass.ps1
    readonly property real corner: lensH / 2
    readonly property real bevel: 13
    readonly property real strength: 22

    flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.WindowTransparentForInput
        | Qt.WindowDoesNotAcceptFocus | Qt.NoDropShadowWindowHint
    color: "transparent"
    transientParent: null
    width: lensW
    height: lensH
    x: Screen.virtualX + glass.barOriginX + 8
    // It stays shown, out of sight, so it keeps its place in the order under the bar
    y: barWindow && barWindow.visible && (covers || waking) ? barWindow.y + 2 : Screen.virtualY - 4000

    // How far what lies behind is moved in the rounded edge of glass, for a row this deep in it
    function shift(depth) {
        const slope = Math.max(0, Math.min(1, 1 - depth / bevel))
        return slope*slope * strength
    }
    function inset(depth) {
        return depth >= corner ? 0 : corner - Math.sqrt(corner*corner - Math.pow(corner - depth, 2))
    }

    // The pictures are put in place when this window draws, and with nothing of its own to draw it has to be told
    onYChanged: settle.restart()
    onHwndChanged: settle.restart()
    onCoversChanged: settle.restart()
    onUnderChanged: settle.restart()
    Timer { id: settle; interval: 1; onTriggered: nudge.visible = !nudge.visible }
    Rectangle { id: nudge; width: 1; height: 1; color: "#01000000" }

    WindowThumbnail {
        id: probe
        hwnd: lens.hwnd
        width: 1; height: 1
        opacity: 0
    }
    // Rows that are not bent, in the middle of the glass, go into one strip
    readonly property var strips: {
        const list = []
        for (let i = 0; covers && i < rows; ++i) {
            const middle = (i + 0.5) / ratio, upper = middle < lensH / 2, depth = upper ? middle : lensH - middle
            const bend = Math.round(shift(depth) * ratio) * (upper ? 1 : -1), side = inset(depth), last = list[list.length-1]
            if (last && last.bend === bend && Math.abs(last.side - side) < 0.5 / ratio) ++last.count
            else list.push({ first: i, count: 1, bend: bend, side: side })
        }
        return list
    }
    Repeater {
        model: lens.strips
        Item {
            id: strip
            required property var modelData
            x: Math.max(modelData.side, lens.reachLeft)
            y: modelData.first / lens.ratio
            width: Math.max(0, Math.min(lens.lensW - modelData.side, lens.reachRight) - x)
            height: modelData.count / lens.ratio
            clip: true
            // One picture for each strip. Three a pixel apart, for a light blur in the middle, cost two fifths more
            // and came no closer to the wallpaper glass
            WindowThumbnail {
                hwnd: lens.hwnd
                x: -strip.x + lens.pictureX / lens.ratio
                y: (lens.pictureY - strip.modelData.first - strip.modelData.bend) / lens.ratio
                width: probe.sourceWidth / lens.ratio
                height: probe.sourceHeight / lens.ratio
            }
        }
    }
}
