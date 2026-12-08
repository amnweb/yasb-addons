import QtQuick
import QtQuick.Shapes
import Yasb.Bar

// Adapted from the Popout panel of YASBElestia by AshbornXS (MIT License,
// Copyright (c) 2026 AshbornXS). Modified for SimplyBar: rounded card with
// border stems, per-widget padding/backdrop hooks and focus handling.
// See THIRD_PARTY_NOTICES.md.
//
// One panel for a whole bar, shared by every widget that declares `property Component popout`. Hovering such a
// widget grows the panel out of the bar beside it with the contents sliding out from behind the bar; moving to
// another widget slides and resizes the panel to it while the old contents fade out and the new ones fade in, and a
// spring squashes and stretches it along its motion. The panel is a rounded translucent card with two
// fine border stems aligning it to the hovered widget.
Window {
    id: popout

    property real acrossScale: 1
    property real acrossVelocity: 0

    // The spring: scale along and across the bar, their velocities, and where the panel's center was last frame
    property real alongScale: 1
    property real alongVelocity: 0
    readonly property Loader back: frontIsA ? loaderB : loaderA
    required property BarBase bar
    readonly property real barLength: vertical ? bar.height : bar.width
    // How long the panel stays after the pointer leaves the widget and the panel
    property int closeDelay: 250
    property real contentsShown: 0
    property real cornerRadius: bar.theme.popup.radius
    // Popouts are individual rounded cards. Two fine border stems align the
    // card with the hovered widget; there is no large curved cut-in shape.
    property real connectorGap: 10
    readonly property real activeConnectorGap: widget && widget["popoutConnectorGap"] !== undefined
        ? Math.max(0, widget["popoutConnectorGap"]) : connectorGap
    readonly property real activeCornerRadius: widget && widget["popoutCornerRadius"] !== undefined
        ? Math.max(0, widget["popoutCornerRadius"]) : cornerRadius
    readonly property real topConnectorGap: edge === "top"
        ? Math.min(activeConnectorGap, Math.max(0, shownDepth * 0.5)) : 0
    property real damping: 16

    // Scales across the bar from the bar's edge, so the panel stays on it, and along the bar from the panel's center
    readonly property matrix4x4 deform: {
        const middle = start + length / 2;
        const sx = vertical ? acrossScale : alongScale;
        const sy = vertical ? alongScale : acrossScale;
        const x0 = vertical ? (edge === "left" ? 0 : width) : middle;
        const y0 = vertical ? middle : (edge === "top" ? 0 : height);
        return Qt.matrix4x4(sx, 0, 0, x0 * (1 - sx), 0, sy, 0, y0 * (1 - sy), 0, 0, 1, 0, 0, 0, 0, 1);
    }
    property real depth: targetDepth
    readonly property string edge: bar.edge
    property list<real> fadeInCurve: [0.22, 1.0, 0.36, 1.0, 1, 1]
    property int fadeInDuration: 200
    property list<real> fadeOutCurve: [0.3, 0, 0.8, 0.15, 1, 1]
    property int fadeOutDuration: 150
    // Retained as a compatibility setting for existing layouts; the top
    // popup shape is now a rounded rectangle with a small border connector.
    property real fillet: 24
    // Windows shows a window's last frame again when it reopens, so the empty frame is drawn before hiding
    property int framesUntilHidden: 0
    readonly property Loader front: frontIsA ? loaderA : loaderB
    property bool frontIsA: true
    readonly property Item frontItem: front.item as Item
    property bool hasLastCenter: false

    // True while the widget shown asks to stay open, with `readonly property bool keepOpen` (the tray, while an
    // app's menu is showing)
    readonly property bool held: pinnedWidget !== null || widget?.keepOpen === true

    // The widget under the pointer that has a popout, set by the bar
    property Item hoveredWidget: null
    // The new contents fading in, the previous ones fading out, and all of them while opening or closing
    property real incoming: 1
    property point lastCenter
    property real length: targetLength
    property real maxStretch: 0.35
    readonly property bool mirrored: edge === "right" || edge === "top"
    property real outgoing: 0
    property real padding: 16
    readonly property real activePadding: widget && widget["popoutPadding"] !== undefined
        ? Math.max(0, widget["popoutPadding"]) : padding
    readonly property url activeBackdropSource: widget && widget["popoutBackdropSource"] !== undefined
        ? widget["popoutBackdropSource"] : ""
    // One shared material for every widget. Media may supply blurred artwork behind
    // a light scrim; all other widgets use the same bar-matched glass fill.
    property color panelColor: activeBackdropSource.toString().length > 0
        ? Qt.alpha(bar.theme.colors.background, 0.70)
        : bar.color
    property color panelBorderColor: bar.theme.colors.border
    Behavior on panelColor { ColorAnimation { duration: 220; easing.type: Easing.InOutQuad } }
    Behavior on panelBorderColor { ColorAnimation { duration: 220; easing.type: Easing.InOutQuad } }
    // The widget whose full contents the panel shows and holds open, set by a click on it. A widget with a
    // `fullPopout` Component grows into it while pinned; another click on the widget unpins and closes it
    property Item pinnedWidget: null
    // Space kept across the bar while the panel shows, so a deeper panel grows inside the same native window
    property real reserved: 0
    property real reveal: 0
    // The overshooting curve takes the reveal past 1 while opening and below 0 while closing
    readonly property real shownDepth: Math.max(0, depth * reveal)
    property list<real> spatialCurve: [0.22, 1.0, 0.36, 1.0, 1, 1]
    // Growing, shrinking and moving smoothly; contents fade in and out
    property int spatialDuration: 300
    property bool springActive: false
    property real start: targetStart
    // The squash and stretch while moving: a spring pulls the panel toward a stretch of 1 + speed * stretchScale
    // along its motion (at most 1 + maxStretch), squashed as much across it
    property real stiffness: 200
    property real stretchScale: 0.000015

    // The panel's size across and along the bar, and where it starts along the bar, for the front contents
    readonly property real targetDepth: frontItem
        ? (vertical ? frontItem.implicitWidth : frontItem.implicitHeight) + 2 * activePadding
            + (edge === "top" ? activeConnectorGap : 0)
        : 0
    readonly property real targetLength: frontItem ? (vertical ? frontItem.implicitHeight : frontItem.implicitWidth) + 2 * activePadding : 0
    readonly property real targetStart: {
        if (!widget)
            return 0;
        const origin = widget.mapToItem(bar, 0, 0);
        const center = vertical ? origin.y + widget.height / 2 : origin.x + widget.width / 2;
        return Math.max(activeCornerRadius, Math.min(center - targetLength / 2,
            barLength - targetLength - activeCornerRadius));
    }
    readonly property bool vertical: bar.vertical
    // The widget whose contents the panel shows
    property Item widget: null

    function arc(radius: real, sweep: int, along: real, across: real): string {
        return `A ${radius} ${radius} 0 0 ${mirrored ? 1 - sweep : sweep} ${point(along, across)}`;
    }
    function close() {
        if (!visible || exit.running)
            return;
        closeTimer.stop();
        enter.stop();
        showContents.stop();
        exit.restart();
        hideContents.restart();
    }
    function finishHiding() {
        hide();
        fadeIn.stop();
        fadeOut.stop();
        reveal = 0;
        contentsShown = 0;
        loaderA.sourceComponent = null;
        loaderB.sourceComponent = null;
        widget = null;
        pinnedWidget = null;
        reserved = 0;
    }
    // Which of a widget's contents the panel shows: its full one while it's pinned, its popout otherwise
    function componentFor(target: Item): Component {
        return target === pinnedWidget && target.fullPopout ? target.fullPopout : target.popout
    }
    // A click on a widget with a full popout pins that panel on it; another click unpins and closes it
    function togglePin(target: Item) {
        if (pinnedWidget === target) {
            pinnedWidget = null
            close()
        } else if (target !== null) {
            pinnedWidget = target
            open(target)
        }
    }
    function open(target: Item) {
        // A widget can hold the hover panel back while it shows a panel of its own elsewhere, such as the weather's
        // forecast drawer grown out of the screen's left edge
        if (target.suppressPopout === true)
            return;
        closeTimer.stop();
        exit.stop();
        hideContents.stop();
        framesUntilHidden = 0;
        const component = componentFor(target);
        if (!visible) {
            frontIsA = true;
            loaderB.sourceComponent = null;
            loaderA.sourceComponent = component;
            widget = target;
            incoming = 1;
            outgoing = 0;
            reserved = reserveFor(targetDepth);
            place();
            show();
        } else if (target !== widget || front.sourceComponent !== component) {
            back.sourceComponent = component;
            frontIsA = !frontIsA;
            widget = target;
            reserved = Math.max(reserved, reserveFor(targetDepth));
            outgoing = incoming;
            incoming = 0;
            fadeIn.restart();
            fadeOut.restart();
        }
        if (reveal < 1 && !enter.running)
            enter.restart();
        if (contentsShown < 1 && !showContents.running)
            showContents.restart();
        Qt.callLater(() => {
            if (visible)
                raise()
        })

        // Keep ordinary hover popouts non-focusable. Widgets that expose
        // `takesFocus: true` can activate this shared window for text input.
        Qt.callLater(popout.syncInputFocus);
    }

    // The card is a conventional rounded rectangle. On a top bar, two
    // hairline stems run from the widget's left/right bounds to the card's
    // top border, visually tying the two borders together without merging
    // their silhouettes.
    function outline(): string {
        const d = shownDepth, s = start, l = length;
        const top = topConnectorGap;
        if (d <= 0 || l <= 0 || d - top <= 0)
            return "";

        const c = Math.min(activeCornerRadius, l / 2, (d - top) / 2);
        const path = [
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
        ];
        return path.join(" ");
    }

    function connectorOutline(): string {
        if (edge !== "top" || !widget || topConnectorGap < 1 || length <= 0)
            return "";
        const origin = widget.mapToItem(bar, 0, 0);
        const c = Math.min(activeCornerRadius, length / 2);
        const minX = start + c;
        const maxX = start + length - c;
        const left = Math.max(minX, Math.min(origin.x, maxX));
        const right = Math.max(minX, Math.min(origin.x + widget.width, maxX));
        if (right - left < 3)
            return "";
        return `M ${point(left, 0)} L ${point(left, topConnectorGap)} M ${point(right, 0)} L ${point(right, topConnectorGap)}`;
    }
    // Across the bar the window keeps `reserved`, along it the bar's whole length, so the panel never moves or
    // resizes the native window while it animates
    function place() {
        const origin = bar.mapToGlobal(0, 0);
        const across = Math.ceil(reserved);
        if (vertical) {
            width = across;
            height = Math.ceil(bar.height);
            x = edge === "left" ? Math.round(origin.x + bar.width) : Math.round(origin.x) - across;
            y = Math.round(origin.y);
        } else {
            width = Math.ceil(bar.width);
            height = across;
            x = Math.round(origin.x);
            y = edge === "top" ? Math.round(origin.y + bar.height) : Math.round(origin.y) - across;
        }
    }

    // Window coordinates of a point `along` the bar and `across` it, away from the bar
    function point(along: real, across: real): string {
        switch (edge) {
        case "right":
            return `${width - across} ${along}`;
        case "top":
            return `${along} ${across}`;
        case "bottom":
            return `${along} ${height - across}`;
        default:
            return `${across} ${along}`;
        }
    }
    function refresh() {
        if (pinnedWidget)
            return
        // A held widget (the expanded media lyrics pane) owns this shared
        // surface until it releases it. Do not retarget or close it just
        // because the pointer crosses another bar widget during playback.
        if (held) {
            closeTimer.stop()
            if (visible)
                raise()
            return
        }
        if (hoveredWidget)
            open(hoveredWidget);
        else if (panelHover.hovered)
            closeTimer.stop();
        else if (visible)
            closeTimer.restart();
    }

    // Room for the overshoot of the spatial curve and for the spring's stretch
    function reserveFor(target: real): real {
        return Math.ceil(target * 1.15);
    }
    function resetSpring() {
        alongScale = 1;
        acrossScale = 1;
        alongVelocity = 0;
        acrossVelocity = 0;
        hasLastCenter = false;
        springActive = false;
    }

    // The panel's velocity sets a target stretch along its motion and a squash across it, and an underdamped spring,
    // its damping integrated implicitly, follows that target
    function stepSpring(dt: real) {
        const center = Qt.point(start + length / 2, shownDepth / 2);
        if (!hasLastCenter) {
            lastCenter = center;
            hasLastCenter = true;
            return;
        }
        const moved = Qt.point(center.x - lastCenter.x, center.y - lastCenter.y);
        lastCenter = center;
        if (dt > 0.1 || dt < 0.001)
            return;
        const vAlong = moved.x / dt;
        const vAcross = moved.y / dt;
        const speed = Math.hypot(vAlong, vAcross);
        if (!springActive) {
            if (speed < 5)
                return;
            springActive = true;
        }

        let alongTarget = 1;
        let acrossTarget = 1;
        if (speed > 5) {
            const stretch = 1 + Math.min(speed * stretchScale, maxStretch);
            const squash = 1 / stretch;
            const cos2 = (vAlong / speed) ** 2;
            const sin2 = (vAcross / speed) ** 2;
            alongTarget = stretch * cos2 + squash * sin2;
            acrossTarget = stretch * sin2 + squash * cos2;
        }

        const invDamp = 1 / (1 + damping * dt);
        alongVelocity = (alongVelocity - stiffness * (alongScale - alongTarget) * dt) * invDamp;
        acrossVelocity = (acrossVelocity - stiffness * (acrossScale - acrossTarget) * dt) * invDamp;
        alongScale += alongVelocity * dt;
        acrossScale += acrossVelocity * dt;

        const epsilon = 0.002;
        if (Math.abs(alongScale - 1) < epsilon && Math.abs(acrossScale - 1) < epsilon && Math.abs(alongVelocity) < epsilon && Math.abs(acrossVelocity) < epsilon && speed < 5) {
            alongScale = 1;
            acrossScale = 1;
            alongVelocity = 0;
            acrossVelocity = 0;
            springActive = false;
        }
    }
    function syncInputFocus() {
        if (widget?.takesFocus && visible)
            requestActivate();
    }

    color: "transparent"
    flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.NoDropShadowWindowHint | (widget?.takesFocus ? 0 : Qt.WindowDoesNotAcceptFocus)

    // A window owned by the bar would be destroyed by Windows together with it, before QML cleans up
    transientParent: null

    Behavior on depth {
        enabled: popout.visible

        NumberAnimation {
            duration: popout.spatialDuration
            easing.bezierCurve: popout.spatialCurve
            easing.type: Easing.BezierSpline
        }
    }
    Behavior on length {
        enabled: popout.visible

        NumberAnimation {
            duration: popout.spatialDuration
            easing.bezierCurve: popout.spatialCurve
            easing.type: Easing.BezierSpline
        }
    }
    Behavior on start {
        enabled: popout.visible

        NumberAnimation {
            duration: popout.spatialDuration
            easing.bezierCurve: popout.spatialCurve
            easing.type: Easing.BezierSpline
        }
    }

    onAfterAnimating: {
        if (framesUntilHidden === 0)
            return;
        if (--framesUntilHidden === 0)
            finishHiding();
        else
            update();
    }
    onHoveredWidgetChanged: refresh()
    // Widgets such as the media player can hold the shared popout open while
    // an expanded lyrics/controls view is in use. React immediately, so a
    // resize that briefly moves the pointer outside the panel cannot close it.
    onHeldChanged: {
        refresh()
        if (held && visible)
            raise()
    }
    onVisibleChanged: {
        if (visible)
            Qt.callLater(() => popout.raise())
    }
    onReservedChanged: {
        if (visible)
            place();
    }

    // Contents that grow while the panel shows — a network list filling in after the panel opened — grow the
    // window with them, so their last rows are never cut off by the window's edge
    onTargetDepthChanged: {
        if (visible && !exit.running && targetDepth > 0) {
            reserved = Math.max(reserved, reserveFor(targetDepth));
            place();
            // Lyrics expansion changes the native window width. Re-raise after
            // the resize so the expanded player cannot slip behind another app.
            if (held)
                Qt.callLater(() => { if (visible && held) raise() })
        }
    }

    Timer {
        id: closeTimer

        interval: popout.closeDelay

        onTriggered: {
            if (!popout.hoveredWidget && !panelHover.hovered && !popout.held)
                popout.close();
        }
    }
    NumberAnimation {
        id: enter

        duration: popout.spatialDuration
        easing.bezierCurve: popout.spatialCurve
        easing.type: Easing.BezierSpline
        property: "reveal"
        target: popout
        to: 1
    }
    NumberAnimation {
        id: exit

        duration: popout.spatialDuration
        easing.bezierCurve: popout.spatialCurve
        easing.type: Easing.BezierSpline
        property: "reveal"
        target: popout
        to: 0

        onFinished: {
            popout.framesUntilHidden = 2;
            popout.update();
        }
    }
    NumberAnimation {
        id: showContents

        duration: popout.fadeInDuration
        easing.bezierCurve: popout.fadeInCurve
        easing.type: Easing.BezierSpline
        property: "contentsShown"
        target: popout
        to: 1
    }
    NumberAnimation {
        id: hideContents

        duration: popout.fadeOutDuration
        easing.bezierCurve: popout.fadeOutCurve
        easing.type: Easing.BezierSpline
        property: "contentsShown"
        target: popout
        to: 0
    }
    NumberAnimation {
        id: fadeIn

        duration: popout.fadeInDuration
        easing.bezierCurve: popout.fadeInCurve
        easing.type: Easing.BezierSpline
        property: "incoming"
        target: popout
        to: 1
    }
    NumberAnimation {
        id: fadeOut

        duration: popout.fadeOutDuration
        easing.bezierCurve: popout.fadeOutCurve
        easing.type: Easing.BezierSpline
        property: "outgoing"
        target: popout
        to: 0

        onFinished: popout.back.sourceComponent = null
    }

    // A widget whose popout grows a text field, such as a network's password, sets `takesFocus: true` while
    // it shows, so the shared window takes the keyboard then. Activate it whenever that changes, not only
    // when the panel first opens
    Connections {
        ignoreUnknownSignals: true
        function onTakesFocusChanged() {
            Qt.callLater(popout.syncInputFocus);
        }

        target: popout.widget
    }
    Connections {
        function onVisibleChanged() {
            if (!popout.bar.Window.window?.visible)
                popout.finishHiding();
        }

        target: popout.bar.Window.window
    }

    // The window's space beside the panel takes clicks too, so a press there closes the panel
    MouseArea {
        anchors.fill: parent

        onPressed: mouse => {
            if (!body.contains(mapToItem(body, mouse.x, mouse.y)))
                popout.close();
        }
    }
    Item {
        anchors.fill: parent

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: popout.panelColor
                strokeColor: popout.panelBorderColor
                strokeWidth: 1

                PathSvg { path: popout.outline() }
            }
            ShapePath {
                fillColor: "transparent"
                strokeColor: popout.panelBorderColor
                strokeWidth: 1
                capStyle: ShapePath.RoundCap
                PathSvg { path: popout.connectorOutline() }
            }
        }

        // The panel's body; the contents sit at its outer edge, so they slide out from behind the bar with it
        Item {
            id: body

            clip: true
            height: popout.vertical ? popout.length : Math.max(0, popout.shownDepth - popout.topConnectorGap)
            width: popout.vertical ? popout.shownDepth : popout.length
            x: popout.vertical ? (popout.edge === "left" ? 0 : popout.width - width) : popout.start
            y: popout.vertical ? popout.start : (popout.edge === "top" ? popout.topConnectorGap : popout.height - height)

            HoverHandler {
                id: panelHover

                onHoveredChanged: popout.refresh()
            }
            Loader {
                id: loaderA

                anchors.bottom: popout.edge === "top" ? body.bottom : undefined
                anchors.horizontalCenter: popout.vertical ? undefined : body.horizontalCenter
                anchors.left: popout.edge === "right" ? body.left : undefined
                anchors.margins: popout.activePadding
                anchors.right: popout.edge === "left" ? body.right : undefined
                anchors.top: popout.edge === "bottom" ? body.top : undefined
                anchors.verticalCenter: popout.vertical ? body.verticalCenter : undefined
                opacity: (popout.frontIsA ? popout.incoming : popout.outgoing) * popout.contentsShown
                visible: opacity > 0
            }
            Loader {
                id: loaderB

                anchors.bottom: popout.edge === "top" ? body.bottom : undefined
                anchors.horizontalCenter: popout.vertical ? undefined : body.horizontalCenter
                anchors.left: popout.edge === "right" ? body.left : undefined
                anchors.margins: popout.activePadding
                anchors.right: popout.edge === "left" ? body.right : undefined
                anchors.top: popout.edge === "bottom" ? body.top : undefined
                anchors.verticalCenter: popout.vertical ? body.verticalCenter : undefined
                opacity: (popout.frontIsA ? popout.outgoing : popout.incoming) * popout.contentsShown
                visible: opacity > 0
            }
        }
    }
}
