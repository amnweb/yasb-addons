import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Yasb.Bar
import "../widgets/bus"

// The project-local rounded glass drawer that grows from a bar/screen edge. Anchored top-bar drawers
// can draw two fine border stems to align the card with their source widget. Contents slide
// out with the existing spring animation. Used by bundled widgets as `YasbIslandDrawer { bar: ...; SomeItem {} }`.
// Hover-opened drawers (open(false)) leave the focus with the app in front and close once neither the panel nor
// `keepOpen` holds them; pinned ones (open(true)) take the focus and close on Escape or a click elsewhere.
// `edge` follows the bar's edge unless set to another one, which hangs the panel off that edge of the bar's screen
// instead — the weather grows out of the screen's left edge while its island sits in the top bar.
Window {
    id: drawer

    required property BarBase bar
    // The screen edge the panel grows out of: the bar's own edge, or "left"/"right" for a panel that grows out of
    // a side of the screen the bar doesn't sit on
    property string edge: bar.edge
    // Where the panel sits along the bar: center, start (top or left) or end (bottom or right)
    property string align: "center"
    // A widget the panel centers under along the bar instead of the align
    // property — the calendar straight under the clock's island, the player
    // under the media island — so the panel grows down out of its own widget
    property Item anchorItem: null
    // Space between the panel and the bar's end when aligned to start or end, in pixels
    property real endMargin: 40
    // `fillet` is kept as the along-edge inset for compatibility. The panel
    // itself is a rounded rectangle; anchored top-edge drawers get two thin
    // border stems instead of the old large curved cut-in silhouette.
    property real fillet: 14
    property real cornerRadius: bar.theme.popup.radius
    property real connectorGap: 10
    readonly property real topConnectorGap: edge === "top" && anchorItem
        ? Math.min(connectorGap, Math.max(0, shownDepth * 0.5)) : 0
    property real padding: 16
    // The one motion language every panel shares — tokens in ControlBus
    property int spatialDuration: ControlBus.motionSpatialDuration
    property list<real> spatialCurve: ControlBus.motionSpatialCurve
    property int fadeDuration: ControlBus.motionFadeDuration
    // Match the bar's translucent material instead of using a separate solid panel.
    // Match the real rendered bar fill exactly, including its alpha and theme transitions.
    property color panelColor: bar.color
    property color panelBorderColor: bar.theme.colors.border
    Behavior on panelColor { ColorAnimation { duration: 220; easing.type: Easing.InOutQuad } }
    Behavior on panelBorderColor { ColorAnimation { duration: 220; easing.type: Easing.InOutQuad } }
    // Set by the widget while something outside the panel, such as its stretch of the bar, should keep it open
    property bool keepOpen: false
    property int closeDelay: 300

    default property alias contents: holder.data
    property bool pinned: false
    // Some surfaces (the Control Center) intentionally remain visible above
    // other apps after focus moves elsewhere. Other drawers keep the old behavior.
    property bool stayVisibleOnFocusLoss: false
    readonly property bool shown: visible && !exit.running
    readonly property bool hovered: panelHover.hovered

    property real reveal: 0
    property real contentsShown: 0
    property int framesUntilHidden: 0
    readonly property bool vertical: edge === "left" || edge === "right"
    readonly property Item item: holder.children.length > 0 ? holder.children[0] : null
    readonly property real contentAlong: item ? (vertical ? item.implicitHeight : item.implicitWidth) : 0
    readonly property real contentAcross: item ? (vertical ? item.implicitWidth : item.implicitHeight) : 0
    readonly property real targetDepth: contentAcross + 2 * padding + (edge === "top" && anchorItem ? connectorGap : 0)
    readonly property real shownDepth: Math.max(0, targetDepth * reveal)
    readonly property real length: contentAlong + 2 * padding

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
        const along = Math.ceil(length + 2 * fillet)
        const across = Math.ceil(targetDepth * 1.15)
        let start = align === "start" ? endMargin - fillet
            : align === "end" ? barLength - endMargin + fillet - along : (barLength - along) / 2
        if (anchorItem) {
            // Centered under the widget it belongs to, kept on the bar's edge
            const near = anchorItem.mapToItem(bar, 0, 0)
            const center = vertical ? near.y + anchorItem.height / 2 : near.x + anchorItem.width / 2
            start = Math.max(fillet, Math.min(center - along / 2, barLength - along - fillet))
        }
        if (vertical) {
            drawer.width = across
            drawer.height = along
            drawer.x = edge === "left" ? Math.round(origin.x + (bar.vertical ? bar.width : 0))
                : Math.round(origin.x + (bar.vertical ? -across : bar.width - across))
            drawer.y = Math.round(origin.y + start)
        } else {
            drawer.width = along
            drawer.height = across
            drawer.x = Math.round(origin.x + start)
            drawer.y = edge === "top" ? Math.round(origin.y + bar.height) : Math.round(origin.y) - across
        }
    }

    // Convert an along/across coordinate into this edge-drawer window's
    // coordinate system. outline() and connectorOutline() both depend on it.
    function point(along: real, across: real): string {
        switch (edge) {
        case "right":
            return `${width - across} ${along}`
        case "top":
            return `${along} ${across}`
        case "bottom":
            return `${along} ${height - across}`
        default:
            return `${across} ${along}`
        }
    }

    // Rounded rectangle outline. When anchored to a top-bar widget, draw
    // two short border stems to connect the drawer's top border to the widget.
    function outline(): string {
        const d = shownDepth, s = fillet, l = length, top = topConnectorGap
        if (d <= top || l <= 0)
            return ""
        const c = Math.min(cornerRadius, l / 2, (d - top) / 2)
        return [
            `M ${point(s + c, top)}`,
            `L ${point(s + l - c, top)}`,
            `C ${point(s + l - c * 0.45, top)} ${point(s + l, top + c * 0.45)} ${point(s + l, top + c)}`,
            `L ${point(s + l, d - c)}`,
            `C ${point(s + l, d - c * 0.45)} ${point(s + l - c * 0.45, d)} ${point(s + l - c, d)}`,
            `L ${point(s + c, d)}`,
            `C ${point(s + c * 0.45, d)} ${point(s, d - c * 0.45)} ${point(s, d - c)}`,
            `L ${point(s, top + c)}`,
            `C ${point(s, top + c * 0.45)} ${point(s + c * 0.45, top)} ${point(s + c, top)}`,
            "Z"
        ].join(" ")
    }

    function connectorOutline(): string {
        if (edge !== "top" || !anchorItem || topConnectorGap < 1)
            return ""
        const near = anchorItem.mapToItem(bar, 0, 0)
        const globalOrigin = bar.mapToGlobal(0, 0)
        const windowStart = vertical ? drawer.y - globalOrigin.y : drawer.x - globalOrigin.x
        const localLeft = near.x - windowStart
        const c = Math.min(cornerRadius, length / 2)
        const minX = fillet + c
        const maxX = fillet + length - c
        const left = Math.max(minX, Math.min(localLeft, maxX))
        const right = Math.max(minX, Math.min(localLeft + anchorItem.width, maxX))
        if (right - left < 3)
            return ""
        return `M ${point(left, 0)} L ${point(left, topConnectorGap)} M ${point(right, 0)} L ${point(right, topConnectorGap)}`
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
        if (!active && visible && pinned && !stayVisibleOnFocusLoss)
            close()
        else if (active && visible)
            raise()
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
            easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionFadeInCurve
        }
    }

    ParallelAnimation {
        id: exit

        NumberAnimation {
            target: drawer
            property: "reveal"
            to: 0
            duration: Math.round(drawer.spatialDuration * ControlBus.motionExitScale)
            easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionFadeOutCurve
        }
        NumberAnimation {
            target: drawer
            property: "contentsShown"
            to: 0
            duration: Math.round(drawer.fadeDuration * ControlBus.motionExitScale)
            easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionFadeOutCurve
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

    // Fast GPU-rendered glass panel — avoids per-frame Shape tessellation and MultiEffect blur during animation
    Rectangle {
        id: panelBg
        x: body.x
        y: body.y
        width: body.width
        height: body.height
        visible: drawer.shownDepth > 0 && drawer.length > 0
        radius: Math.min(drawer.cornerRadius, width / 2, height / 2)
        color: drawer.panelColor
        border.width: 1
        border.color: drawer.panelBorderColor

        // Subtle crisp outer rim for elevation without per-frame Gaussian blur overhead
        Rectangle {
            anchors.fill: parent
            anchors.margins: -1
            z: -1
            radius: parent.radius + 1
            color: "transparent"
            border.width: 1
            border.color: Qt.alpha("#000000", 0.14)
        }
    }

    Shape {
        anchors.fill: parent
        visible: drawer.edge === "top" && drawer.anchorItem !== null && drawer.topConnectorGap >= 1
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: "transparent"
            strokeColor: drawer.panelBorderColor
            strokeWidth: 1
            capStyle: ShapePath.RoundCap
            PathSvg { path: drawer.connectorOutline() }
        }
    }

    // The panel's body, growing from the bar; the contents sit at its far side so they come out of the bar with it
    Item {
        id: body

        x: drawer.edge === "right" ? drawer.width - drawer.shownDepth : drawer.vertical ? 0 : drawer.fillet
        y: drawer.edge === "bottom" ? drawer.height - drawer.shownDepth : drawer.vertical ? drawer.fillet : drawer.topConnectorGap
        width: drawer.vertical ? drawer.shownDepth : drawer.length
        height: drawer.vertical ? drawer.length : Math.max(0, drawer.shownDepth - drawer.topConnectorGap)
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
