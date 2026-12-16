pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Shapes
import Yasb.Bar

// One powerline segment: a coloured block cut at its ends as Powerline's separator says, holding a widget's content in
// a row. On the bar it finds its place by itself: in the left slot it points right, in the right slot it points left,
// and the segment at the bar's outer end gets a rounded cap. A point reaches past the segment's own box into the notch
// of the next segment, so segments only need the bar's spacing between them, and each keeps its own colour.
Item {
    id: seg

    // The widget's folder, Qt.resolvedUrl("."), so the segment finds which of its slot's widgets it is
    property url home
    // The scheme's colour for this place in the bar; fill and ink replace it
    property int tone: 0
    property color fill: Powerline.fill(tone)
    property color ink: Powerline.ink(tone)
    // Turns the segment to alertFill, pulsing, such as for a CPU past its warning level
    property bool alert: false
    property color alertFill: Powerline.scheme.critical
    property color alertInk: Powerline.scheme.base
    // Fades the segment towards the bar, such as for a muted speaker
    property bool dimmed: false
    // How each end is cut: "auto" follows the segment's place in its slot, flat at a full-width bar's ends; or "in",
    // "out", "cap" or "flat"
    property string leftEdge: "auto"
    property string rightEdge: "auto"
    // "arrow", "round", "slant" or "block"; the separator picked in the session popup unless set
    property string style: Powerline.separator
    // Pixels between the segment and the top and bottom of its item; none on a full-width bar
    property real inset: slot && Powerline.fullWidth ? 0 : Powerline.inset
    property real padding: 10
    property real spacing: 6
    // Lighter under the pointer and darker while pressed
    property bool interactive: true
    property int acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    // Grows and shrinks smoothly when its content changes width
    property bool animateWidth: true
    // Text shown while the pointer rests on the segment; "" for none
    property string toolTip: ""
    property bool showToolTip: true
    property font toolTipFont
    // Off after a click until the pointer leaves, so the tooltip doesn't come back over the popup the click opened
    property bool toolTipArmed: true
    toolTipFont.family: Powerline.fontFamily
    toolTipFont.pixelSize: 12
    default property alias content: row.data

    readonly property bool hovered: interactive && (area.containsMouse || contentHover.hovered)
    readonly property bool pressed: area.pressed
    // The colour for text and glyphs on the segment
    readonly property color shownInk: alert ? alertInk : dimmed ? Qt.alpha(ink, 0.6) : ink

    // The WidgetSlot the segment is in, and its place there; none in a popup
    readonly property WidgetSlot slot: {
        for (let item = seg.parent; item; item = item.parent) {
            const found = item as WidgetSlot
            if (found)
                return found
        }
        return null
    }
    readonly property int place: {
        if (!slot)
            return -1
        const own = String(home).toLowerCase()
        const folder = own.replace(/\/$/, "").split("/").pop()
        const list = slot.widgets
        for (let index = 0; index < list.length; ++index) {
            const url = String(list[index].url).toLowerCase().split("?")[0]
            if ((own !== "" && url.startsWith(own)) || String(list[index].name).toLowerCase() === folder)
                return index
        }
        return -1
    }
    readonly property bool first: place === 0
    readonly property bool last: slot !== null && place === slot.widgets.length - 1
    // "start" points towards the bar's end, "end" towards its start, "center" both ways
    readonly property string side: {
        const name = slot ? slot.name : ""
        if (name === "right" || name === "bottom" || name === "end")
            return "end"
        if (name === "center" || name === "middle")
            return "center"
        return "start"
    }
    readonly property string edge: slot && slot.bar ? slot.bar.edge : "top"
    readonly property string leftKind: cut(leftEdge !== "auto" ? leftEdge
        : side === "end" ? "out" : side === "center" ? (first ? "out" : "in") : first ? endCap : "in")
    readonly property string rightKind: cut(rightEdge !== "auto" ? rightEdge
        : side === "end" ? (last ? endCap : "in") : "out")
    // The cut of a chain's outer end: rounded, or flat against the screen's sides on a full-width bar
    readonly property string endCap: Powerline.fullWidth ? "flat" : "cap"

    readonly property real bodyTop: inset
    readonly property real span: Math.max(0, height - 2 * inset)
    readonly property real depth: Powerline.depth(span, style)
    readonly property real capRadius: Math.min(Powerline.capRadius, span / 2)
    readonly property real blockRadius: Math.min(Powerline.blockRadius, span / 2)
    // Without a gap, the segment under the next one reaches a pixel into it, so no seam shows between them
    readonly property real bleed: Powerline.gapFor(style) === 0 ? 1 : 0
    readonly property real reachLeft: leftKind === "out" ? depth : 0
    readonly property real reachRight: rightKind === "out" ? depth + bleed : rightKind === "in" ? bleed : 0

    // The cut in block style, where segments are rounded blocks
    function cut(kind: string): string {
        return style === "block" && (kind === "in" || kind === "out") ? "corner" : kind
    }

    // Room an end takes from the content
    function room(kind: string): real {
        if (kind === "in")
            return style === "slant" ? depth * 0.6 : depth
        if (kind === "cap")
            return capRadius * 0.4
        return 0
    }

    function outline(width: real): string {
        if (width <= 0 || span <= 0)
            return ""
        const left = reachLeft
        const right = reachLeft + width
        const y0 = bodyTop
        const y1 = bodyTop + span
        const middle = (y0 + y1) / 2
        const d = depth
        const arc = `A ${d} ${span / 2} 0 0`

        // The right end, from its top corner down to its bottom corner
        let rightTop
        let rightEnd
        const r = right + (rightKind === "in" || rightKind === "out" ? bleed : 0)
        if (rightKind === "out" || rightKind === "in") {
            const out = rightKind === "out" ? 1 : -1
            if (style === "round") {
                rightTop = [r, y0]
                rightEnd = `${arc} ${out > 0 ? 1 : 0} ${r} ${y1}`
            } else if (style === "slant") {
                rightTop = [r + out * d, y0]
                rightEnd = `L ${r} ${y1}`
            } else {
                rightTop = [r, y0]
                rightEnd = `L ${r + out * d} ${middle} L ${r} ${y1}`
            }
        } else if (rightKind === "cap" || rightKind === "corner") {
            const c = rightKind === "cap" ? capRadius : blockRadius
            rightTop = [right - c, y0]
            rightEnd = `A ${c} ${c} 0 0 1 ${right} ${y0 + c} L ${right} ${y1 - c} A ${c} ${c} 0 0 1 ${right - c} ${y1}`
        } else {
            rightTop = [right, y0]
            rightEnd = `L ${right} ${y1}`
        }

        // The left end, from its bottom corner up to its top corner
        let leftBottom = [left, y1]
        let leftTop = [left, y0]
        let leftEnd
        if (leftKind === "out" || leftKind === "in") {
            const out = leftKind === "out" ? 1 : -1
            if (style === "round") {
                leftEnd = `${arc} ${out > 0 ? 1 : 0} ${left} ${y0}`
            } else if (style === "slant") {
                leftTop = [left - out * d, y0]
                leftEnd = `L ${leftTop[0]} ${y0}`
            } else {
                leftEnd = `L ${left - out * d} ${middle} L ${left} ${y0}`
            }
        } else if (leftKind === "cap" || leftKind === "corner") {
            const c = leftKind === "cap" ? capRadius : blockRadius
            leftBottom = [left + c, y1]
            leftTop = [left + c, y0]
            leftEnd = `A ${c} ${c} 0 0 1 ${left} ${y1 - c} L ${left} ${y0 + c} A ${c} ${c} 0 0 1 ${left + c} ${y0}`
        } else {
            leftEnd = `L ${left} ${y0}`
        }

        return `M ${leftTop[0]} ${leftTop[1]} L ${rightTop[0]} ${rightTop[1]} ${rightEnd} `
            + `L ${leftBottom[0]} ${leftBottom[1]} ${leftEnd} Z`
    }

    implicitWidth: Math.ceil(room(leftKind) + padding + row.implicitWidth + padding + room(rightKind))
    implicitHeight: 32
    activeFocusOnTab: interactive && acceptedButtons !== Qt.NoButton
    Accessible.role: interactive ? Accessible.Button : Accessible.StaticText
    Accessible.name: toolTip

    Behavior on implicitWidth {
        enabled: seg.animateWidth && seg.visible
        NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
    }

    signal clicked(var mouse)
    signal wheel(var wheel)

    // The fill, with the pointer's tint, animated between colours
    property color paint: {
        let base = alert ? alertFill : dimmed ? Qt.tint(fill, Qt.alpha(Powerline.scheme.base, 0.45)) : fill
        if (pressed)
            return Qt.tint(base, Qt.rgba(0, 0, 0, 0.14))
        if (hovered)
            return Qt.tint(base, Qt.rgba(1, 1, 1, 0.13))
        return base
    }
    property real pulse: 0
    readonly property color shown: Qt.tint(paint, Qt.rgba(1, 1, 1, 0.24 * pulse))

    Behavior on paint {
        ColorAnimation { duration: 160; easing.type: Easing.OutCubic }
    }

    SequentialAnimation on pulse {
        running: seg.alert && seg.visible
        loops: Animation.Infinite
        onStopped: seg.pulse = 0

        NumberAnimation { to: 1; duration: 650; easing.type: Easing.InOutSine }
        NumberAnimation { to: 0; duration: 650; easing.type: Easing.InOutSine }
    }

    // The shape and the pointer share this item, which reaches past the segment's box by its points
    Item {
        id: canvas

        x: -seg.reachLeft
        width: seg.reachLeft + seg.width + seg.reachRight
        height: seg.height

        Shape {
            id: shape

            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            containsMode: Shape.FillContains

            ShapePath {
                strokeWidth: -1
                strokeColor: "transparent"
                fillGradient: LinearGradient {
                    x1: 0
                    y1: seg.bodyTop
                    x2: 0
                    y2: seg.bodyTop + seg.span

                    GradientStop { position: 0; color: Qt.tint(seg.shown, Qt.rgba(1, 1, 1, Powerline.gloss)) }
                    GradientStop { position: 1; color: seg.shown }
                }

                PathSvg { path: seg.outline(seg.width) }
            }
        }

        MouseArea {
            id: area

            anchors.fill: parent
            containmentMask: shape
            enabled: seg.interactive
            hoverEnabled: seg.interactive
            acceptedButtons: seg.acceptedButtons
            cursorShape: seg.acceptedButtons !== Qt.NoButton ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: mouse => {
                seg.toolTipArmed = false
                seg.clicked(mouse)
            }
            onWheel: wheel => seg.wheel(wheel)
            onContainsMouseChanged: {
                if (!containsMouse)
                    seg.toolTipArmed = true
            }
        }
    }

    Row {
        id: row

        x: seg.room(seg.leftKind) + seg.padding
        anchors.verticalCenter: parent.verticalCenter
        spacing: seg.spacing

        HoverHandler {
            id: contentHover

            enabled: seg.interactive
        }
    }

    ToolTip {
        popupType: Popup.Window
        visible: seg.toolTip !== "" && seg.showToolTip && seg.toolTipArmed && area.containsMouse
        delay: 600
        text: seg.toolTip
        font: seg.toolTipFont
        // Away from the bar's edge
        y: seg.edge === "bottom" ? -implicitHeight - 6 : seg.height + 6
    }
}
