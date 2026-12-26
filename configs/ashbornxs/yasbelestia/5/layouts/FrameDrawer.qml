import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Yasb
import Yasb.Common
import Yasb.Bar
import "../widgets/FrameWelcome"

// A panel that grows out of a bar's inner edge, on any edge, with a curve into the bar at each end; its contents slide
// out with it. Used by widgets as `FrameDrawer { bar: ...; SomeItem {} }` after importing this folder.
// Hover-opened drawers (open(false)) leave the focus with the app in front and close once neither the panel nor
// `keepOpen` holds them; pinned ones (open(true)) take the focus and close on Escape or a click elsewhere.
PopupWindow {
    id: drawer

    required property BarBase bar
    // Where the panel sits along the bar: center, start (top or left) or end (bottom or right)
    property string align: "center"
    // Space between the panel and the bar's end when aligned to start or end, in pixels
    property real endMargin: 40
    // With align start: the thickness of the bar across that end (such as the top bar for a right bar's drawer). The
    // panel then runs into that bar instead of curving back into its own, so it grows out of the corner; 0 for none
    property real flushStart: 0
    // The same at the other end, with align end (such as the bottom bar for a right bar's drawer at its lower end)
    property real flushEnd: 0
    // The curves where the panel meets the bar, its far corners and the space around its contents
    property real fillet: 18
    property real cornerRadius: 24
    property real padding: 16
    property int spatialDuration: 450
    property list<real> spatialCurve: [0.38, 1.21, 0.22, 1, 1, 1]
    property int fadeDuration: 220
    property color panelColor: bar.color
    // Set by the widget while something outside the panel, such as its stretch of the bar, should keep it open
    property bool keepOpen: false
    property int closeDelay: 300

    default property alias contents: holder.data
    property bool pinned: false
    readonly property bool shown: visible && !exit.running
    readonly property bool hovered: panelHover.hovered

    property real reveal: 0
    property real contentsShown: 0
    property int framesUntilHidden: 0

    readonly property string edge: bar.edge
    readonly property bool vertical: edge === "left" || edge === "right"
    readonly property Item item: holder.children.length > 0 ? holder.children[0] : null
    readonly property real contentAlong: item ? (vertical ? item.implicitHeight : item.implicitWidth) : 0
    readonly property real contentAcross: item ? (vertical ? item.implicitWidth : item.implicitHeight) : 0
    readonly property real targetDepth: contentAcross + 2 * padding
    readonly property real shownDepth: Math.max(0, targetDepth * reveal)
    readonly property real length: contentAlong + 2 * padding
    // Where the panel starts along the window: after the curve into the bar, or after the bar it is flush with
    readonly property bool flush: flushStart > 0 && align === "start"
    readonly property real lead: flush ? flushStart : fillet
    // And where it ends: before the curve into the bar, or before the bar it is flush with
    readonly property bool flushAtEnd: flushEnd > 0 && align === "end"
    readonly property real tail: flushAtEnd ? flushEnd : fillet

    function toggle() {
        if (shown)
            close()
        else
            open(true)
    }

    function open(pin: bool) {
        closeTimer.stop()
        if (shown) {
            // A hover doesn't undo a pin, a pin keeps a hovered drawer open
            if (pin && !pinned) {
                drawer.pinned = true
                requestActivate()
                drawer.takeFocus()
            }
            return
        }
        // What opens by itself (notifications, the volume, a hover) stays off a game or video filling the screen
        if (!pin && FileStore.read(ThemeSettings.dataFolder.file("fullscreen.txt")).trim() === "1")
            return
        drawer.pinned = pin
        exit.stop()
        drawer.framesUntilHidden = 0
        place()
        show()
        raise()
        if (pin) {
            requestActivate()
            takeFocus()
        }
        enter.restart()
    }

    function close() {
        if (!visible || exit.running)
            return
        enter.stop()
        exit.restart()
    }

    // The contents take the keys; Escape reaches the holder when they don't use it
    function takeFocus() {
        (item ?? holder).forceActiveFocus()
    }

    // Closes a hover-opened drawer once nothing holds it, after closeDelay
    function release() {
        if (!pinned)
            closeTimer.restart()
    }

    function place() {
        const origin = bar.mapToGlobal(0, 0)
        const barLength = vertical ? bar.height : bar.width
        const along = Math.ceil(lead + length + tail)
        // Room for the overshoot, and for the curve into the flush bar beside the panel
        const across = Math.ceil(Math.max(targetDepth * 1.15, targetDepth + fillet + 2))
        const start = flush ? 0 : flushAtEnd ? barLength - along : align === "start" ? endMargin - fillet
            : align === "end" ? barLength - endMargin + fillet - along : (barLength - along) / 2
        if (vertical) {
            drawer.width = across
            drawer.height = along
            drawer.x = edge === "left" ? Math.round(origin.x + bar.width) : Math.round(origin.x) - across
            drawer.y = Math.round(origin.y + start)
        } else {
            drawer.width = along
            drawer.height = across
            drawer.x = Math.round(origin.x + start)
            drawer.y = edge === "top" ? Math.round(origin.y + bar.height) : Math.round(origin.y) - across
        }
    }

    // The outline is drawn as if hanging from a top bar, then turned onto the real edge. Turning it onto the left or
    // bottom edge mirrors it, which reverses the direction of every arc
    function point(along: real, across: real): string {
        switch (edge) {
        case "bottom":
            return `${along} ${height - across}`
        case "left":
            return `${across} ${along}`
        case "right":
            return `${width - across} ${along}`
        default:
            return `${along} ${across}`
        }
    }

    function arc(radius: real, sweep: int, along: real, across: real): string {
        const mirrored = edge === "left" || edge === "bottom"
        return `A ${radius} ${radius} 0 0 ${mirrored ? sweep : 1 - sweep} ${point(along, across)}`
    }

    function outline(): string {
        const d = shownDepth, s = lead, l = length
        if (d <= 0 || l <= 0)
            return ""
        const f = fillet
        const c = Math.min(cornerRadius, l / 2)
        const reach = f + c
        const run = d >= reach ? reach : Math.sqrt(reach * reach - (reach - d) * (reach - d))
        const meetAlong = run * f / reach
        const meetAcross = f + (d - c - f) * f / reach
        const first = s + c, last = s + l - c
        // Flush: along the other bar from the corner, then a curve from it onto the panel's far side
        const path = flush ? [`M ${point(0, 0)}`, `L ${point(0, d + f)}`, `L ${point(s, d + f)}`, arc(f, 0, s + f, d)]
            : [`M ${point(first - run, 0)}`]
        if (!flush) {
            if (d >= reach)
                path.push(arc(f, 0, s, f), `L ${point(s, d - c)}`)
            else
                path.push(arc(f, 0, first - run + meetAlong, meetAcross))
            path.push(arc(c, 1, first, d))
        }
        // Flush at the end: the mirror of the start, a curve from the panel's far side onto the other bar, then along it
        if (flushAtEnd) {
            const end = s + l + tail
            path.push(`L ${point(s + l - f, d)}`, arc(f, 0, s + l, d + f), `L ${point(end, d + f)}`, `L ${point(end, 0)}`, "Z")
            return path.join(" ")
        }
        path.push(`L ${point(last, d)}`)
        if (d >= reach)
            path.push(arc(c, 1, s + l, d - c), `L ${point(s + l, f)}`)
        else
            path.push(arc(c, 1, last + run - meetAlong, meetAcross))
        path.push(arc(f, 0, last + run, 0), "Z")
        return path.join(" ")
    }

    // Contents that grow or shrink while shown, such as a list of toasts, take the window with them
    onLengthChanged: {
        if (visible)
            place()
    }
    onTargetDepthChanged: {
        if (visible)
            place()
    }
    onKeepOpenChanged: {
        if (!keepOpen)
            release()
    }
    onActiveChanged: {
        if (!active && visible && pinned)
            close()
    }
    onAfterAnimating: {
        if (framesUntilHidden === 0)
            return
        if (--framesUntilHidden === 0) {
            hide()
            drawer.reveal = 0
            drawer.contentsShown = 0
        } else {
            update()
        }
    }

    transientParent: null
    flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.NoDropShadowWindowHint
        | (pinned ? 0 : Qt.WindowDoesNotAcceptFocus)
    color: "transparent"

    Timer {
        id: closeTimer

        interval: drawer.closeDelay
        onTriggered: {
            if (!drawer.pinned && !drawer.keepOpen && !panelHover.hovered)
                drawer.close()
        }
    }

    ParallelAnimation {
        id: enter

        NumberAnimation {
            target: drawer
            property: "reveal"
            to: 1
            duration: drawer.spatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: drawer.spatialCurve
        }
        NumberAnimation {
            target: drawer
            property: "contentsShown"
            to: 1
            duration: drawer.fadeDuration
            easing.type: Easing.BezierSpline; easing.bezierCurve: [0.2, 0, 0, 1, 1, 1]
        }
    }

    ParallelAnimation {
        id: exit

        NumberAnimation {
            target: drawer
            property: "reveal"
            to: 0
            duration: drawer.spatialDuration * 0.7
            easing.type: Easing.BezierSpline; easing.bezierCurve: [0.3, 0, 0.8, 0.15, 1, 1]
        }
        NumberAnimation {
            target: drawer
            property: "contentsShown"
            to: 0
            duration: drawer.fadeDuration * 0.7
            easing.type: Easing.BezierSpline; easing.bezierCurve: [0.3, 0, 0.8, 0.15, 1, 1]
        }
        onFinished: {
            drawer.framesUntilHidden = 2
            drawer.update()
        }
    }

    // A press beside the panel closes it
    MouseArea {
        anchors.fill: parent
        onPressed: mouse => {
            if (!body.contains(mapToItem(body, mouse.x, mouse.y)))
                drawer.close()
        }
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        // A soft shadow under the panel, like Caelestia's elevation
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "#000000"
            shadowOpacity: 0.5
            shadowBlur: 0.8
            blurMax: 24
        }

        ShapePath {
            fillColor: drawer.panelColor
            strokeWidth: -1

            PathSvg {
                path: drawer.outline()
            }
        }
    }

    // The panel's body, growing from the bar; the contents sit at its far side so they come out of the bar with it
    Item {
        id: body

        x: drawer.edge === "right" ? drawer.width - drawer.shownDepth : drawer.vertical ? 0 : drawer.lead
        y: drawer.edge === "bottom" ? drawer.height - drawer.shownDepth : drawer.vertical ? drawer.lead : 0
        width: drawer.vertical ? drawer.shownDepth : drawer.length
        height: drawer.vertical ? drawer.length : drawer.shownDepth
        clip: true

        HoverHandler {
            id: panelHover

            onHoveredChanged: {
                if (!hovered)
                    drawer.release()
            }
        }

        Item {
            id: holder

            x: drawer.edge === "left" ? parent.width - drawer.padding - width : drawer.padding
            y: drawer.edge === "top" ? parent.height - drawer.padding - height : drawer.padding
            width: drawer.vertical ? drawer.contentAcross : drawer.contentAlong
            height: drawer.vertical ? drawer.contentAlong : drawer.contentAcross
            opacity: drawer.contentsShown

            Keys.onEscapePressed: drawer.close()
        }
    }
}
