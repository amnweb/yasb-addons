pragma ComponentBehavior: Bound

import QtQuick
import Yasb.Themes
import "../_optical" as Glass
import "../_optical/LiquidStrings.js" as Strings
import "Controls.js" as Controls

// The controls on a grid of small cells. While `editing` one can be dragged to any place and stays there, the others make
// room. What is under the pointer shows the result at once, and nothing is saved before it is let go.
Item {
    id: grid
    required property Theme theme
    required property bool reducedMotion
    // Every control by its name
    required property var sources
    // The saved list
    required property var saved
    property var player: null
    // The record of the bar, whose turning and light the media control shares
    property var record: null
    property bool showing: true
    property bool editing: false
    // What the grid scrolls in when it is taller than the screen
    property Flickable viewport: null
    signal changed(var list)
    signal editRequested
    // A free place was chosen, to put something there
    signal gapChosen(var gap)
    // The control whose sizes are shown
    property string picked

    // While a control is held its new place shows at once, and is saved when it is let go
    property var held: null
    readonly property var items: held ?? Controls.read(saved)
    readonly property int rows: Controls.rowsOf(items)
    readonly property var gaps: editing && !dragging ? Controls.gaps(items) : []
    property string dragging
    // Every arrangement since the editing began, to go back to
    property var past: []
    readonly property real gap: 8
    readonly property real cellWidth: (width - (Controls.columns-1)*gap)/Controls.columns
    readonly property real cellHeight: 44
    implicitHeight: Math.max(0, rows*(cellHeight+gap) - gap)

    function keep(next) {
        const now = Controls.write(next), was = Controls.write(Controls.read(saved))
        held = null
        if (JSON.stringify(now) === JSON.stringify(was)) return
        past = past.concat([was]).slice(-30)
        changed(now)
    }
    function undo() {
        if (past.length === 0) return
        const back = past[past.length-1]
        past = past.slice(0, -1)
        held = null
        changed(back)
    }
    function remove(name) { if (picked === name) picked = ""; keep(Controls.without(items, name)) }
    function step(name, x, y) { const item = items.find(item => item.name === name); keep(Controls.dropped(items, name, item.x+x, item.y+y)) }
    function resize(name, size) { keep(Controls.resized(items, name, size)) }
    function tidy() { keep(Controls.tidied(items)) }
    function slotOf(name) { return slots.itemAt(Controls.names.indexOf(name)) }
    function size(name) { return items.find(item => item.name === name)?.size ?? Controls.catalog[name][0] }
    onEditingChanged: { held = null; past = []; picked = ""; dragging = "" }

    // A free place, which takes a new control
    Repeater {
        model: grid.gaps
        MouseArea {
            id: gapArea
            required property var modelData
            x: modelData.x*(grid.cellWidth+grid.gap)
            y: modelData.y*(grid.cellHeight+grid.gap)
            width: modelData.w*(grid.cellWidth+grid.gap) - grid.gap
            height: modelData.h*(grid.cellHeight+grid.gap) - grid.gap
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            Accessible.role: Accessible.Button
            Accessible.name: Strings.tr("Add a control here")
            Accessible.onPressAction: grid.gapChosen(modelData)
            onClicked: grid.gapChosen(modelData)
            Rectangle {
                anchors.fill: parent
                radius: Math.min(22, width/2, height/2)
                color: Qt.alpha("#ffffff", gapArea.pressed ? 0.09 : gapArea.containsMouse ? 0.05 : 0)
                border.width: 1
                border.color: Qt.alpha("#ffffff", gapArea.containsMouse ? 0.3 : 0.12)
                Behavior on color { ColorAnimation { duration: grid.reducedMotion ? 0 : 120 } }
                Glass.Symbol { anchors.centerIn: parent; text: "\ue145"; size: 16; color: Qt.alpha(grid.theme.colors.text, gapArea.containsMouse ? 0.9 : 0.4) }
            }
        }
    }
    // Where the dragged control will be when it is let go
    Rectangle {
        id: landing
        readonly property var item: grid.dragging ? grid.items.find(item => item.name === grid.dragging) ?? null : null
        readonly property var size: item ? Controls.cells(item.size) : null
        visible: item !== null
        x: item ? item.x*(grid.cellWidth+grid.gap) : 0
        y: item ? item.y*(grid.cellHeight+grid.gap) : 0
        width: size ? size.w*(grid.cellWidth+grid.gap) - grid.gap : 0
        height: size ? size.h*(grid.cellHeight+grid.gap) - grid.gap : 0
        radius: Math.min(22, width/2, height/2)
        color: Qt.alpha("#ffffff", 0.10)
        border.width: 2
        border.color: Qt.alpha("#ffffff", 0.45)
    }

    Repeater {
        id: slots
        // The same items for as long as the panel lives, so a control keeps its state while it is dragged
        model: Controls.names
        Item {
            id: slot
            required property string modelData
            readonly property string name: modelData
            readonly property var item: grid.items.find(item => item.name === name) ?? null
            readonly property var spot: item ? Controls.box(item) : null
            // A control that is gone shrinks where it was
            property var last: ({ x: 0, y: 0, w: 1, h: 1 })
            onSpotChanged: if (spot) last = spot
            readonly property bool dragged: mover.dragging
            readonly property bool pulled: puller.pressed
            property point grabbed
            property point pointer
            readonly property real homeX: last.x*(grid.cellWidth+grid.gap)
            readonly property real homeY: last.y*(grid.cellHeight+grid.gap)
            x: dragged ? pointer.x-grabbed.x : homeX
            y: dragged ? pointer.y-grabbed.y : homeY
            width: last.w*(grid.cellWidth+grid.gap) - grid.gap
            height: last.h*(grid.cellHeight+grid.gap) - grid.gap
            z: dragged ? 2 : pulled ? 1 : 0
            // Places are taken at once while the panel opens, only editing moves them
            readonly property bool gliding: grid.editing && !grid.reducedMotion && !dragged
            Behavior on x { enabled: slot.gliding; NumberAnimation { duration: 210; easing.type: Easing.OutCubic } }
            Behavior on y { enabled: slot.gliding; NumberAnimation { duration: 210; easing.type: Easing.OutCubic } }
            Behavior on width { enabled: slot.gliding; NumberAnimation { duration: 210; easing.type: Easing.OutCubic } }
            Behavior on height { enabled: slot.gliding; NumberAnimation { duration: 210; easing.type: Easing.OutCubic } }
            property real presence: spot ? 1 : 0
            Behavior on presence { enabled: grid.editing && !grid.reducedMotion; NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
            visible: presence > 0.01
            opacity: presence*(dragged ? 0.88 : 1)
            scale: (0.6 + 0.4*presence)*(dragged ? 1.05 : 1)
            Behavior on scale { enabled: slot.gliding || slot.dragged; NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }

            Loader {
                anchors.fill: parent
                active: slot.spot !== null || slot.presence > 0.01
                sourceComponent: ControlView {
                    source: grid.sources[slot.name]
                    size: slot.last.w + "x" + slot.last.h
                    theme: grid.theme
                    reducedMotion: grid.reducedMotion
                    player: grid.player
                    record: grid.record
                    showing: grid.showing
                    locked: grid.editing
                    onHeldDown: if (!grid.editing) grid.editRequested()
                }
            }
            // A control is also held to start editing, as on a phone. A level is moved instead,
            // and a button says so itself.
            TapHandler {
                enabled: !grid.editing && grid.sources[slot.name].kind === "media"
                gesturePolicy: TapHandler.DragThreshold
                onLongPressed: grid.editRequested()
            }

            Item {
                id: editor
                readonly property bool chosen: grid.picked === slot.name
                anchors.fill: parent
                visible: grid.editing && slot.spot !== null
                activeFocusOnTab: visible
                Accessible.role: Accessible.ListItem
                Accessible.name: grid.sources[slot.name].title
                Accessible.description: Strings.tr("Arrow keys move it, Space changes its size, Delete removes it")
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Left || event.key === Qt.Key_Up) grid.step(slot.name, event.key === Qt.Key_Left ? -1 : 0, event.key === Qt.Key_Up ? -1 : 0)
                    else if (event.key === Qt.Key_Right || event.key === Qt.Key_Down) grid.step(slot.name, event.key === Qt.Key_Right ? 1 : 0, event.key === Qt.Key_Down ? 1 : 0)
                    else if (event.key === Qt.Key_Space || event.key === Qt.Key_Return) grid.resize(slot.name, Controls.nextSize(slot.name, grid.size(slot.name)))
                    else if (event.key === Qt.Key_Delete || event.key === Qt.Key_Backspace) grid.remove(slot.name)
                    else return
                    event.accepted = true
                }
                Rectangle {
                    anchors.fill: parent
                    radius: Math.min(22, width/2, height/2)
                    color: "transparent"
                    border.width: editor.activeFocus || editor.chosen ? 2 : 1
                    border.color: Qt.alpha("#ffffff", editor.activeFocus || editor.chosen ? 0.75 : slot.dragged || slot.pulled ? 0.45 : 0.2)
                }
                MouseArea {
                    id: mover
                    property bool dragging: false
                    property point start
                    anchors.fill: parent
                    preventStealing: true
                    hoverEnabled: true
                    cursorShape: dragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    // The cells it is held over. The others make room once it rests there for a moment, so they do not
                    // jump about under a control that only passes by.
                    property var over: null
                    property var began: null
                    onPressed: mouse => {
                        start = mapToItem(grid, mouse.x, mouse.y)
                        slot.grabbed = Qt.point(mouse.x, mouse.y)
                        began = grid.items
                        const item = began.find(item => item.name === slot.name)
                        over = { x: item.x, y: item.y }
                    }
                    onPositionChanged: mouse => {
                        if (pressed) follow(mapToItem(grid, mouse.x, mouse.y))
                    }
                    function follow(at) {
                        if (!dragging && Math.hypot(at.x-start.x, at.y-start.y) < 6) return
                        slot.pointer = at
                        dragging = true
                        grid.dragging = slot.name
                        const x = (at.x-slot.grabbed.x)/(grid.cellWidth+grid.gap), y = (at.y-slot.grabbed.y)/(grid.cellHeight+grid.gap)
                        // A little past the middle of the next cell, so the edge between two does not flicker
                        if (Math.abs(x-over.x) < 0.6 && Math.abs(y-over.y) < 0.6) return
                        over = { x: Math.round(x), y: Math.round(y) }
                        rest.restart()
                    }
                    Timer { id: rest; interval: 90; onTriggered: mover.show() }
                    // Held near the upper or lower edge, a panel that does not fit on the screen scrolls on
                    Timer {
                        interval: 16
                        repeat: true
                        running: mover.dragging && grid.viewport !== null && grid.viewport.contentHeight > grid.viewport.height
                        onTriggered: {
                            const view = grid.viewport, zone = 40, y = grid.mapToItem(view, slot.pointer.x, slot.pointer.y).y
                            const deep = y < zone ? y-zone : y > view.height-zone ? y-view.height+zone : 0
                            const next = Math.max(0, Math.min(view.contentHeight-view.height, view.contentY + Math.max(-1, Math.min(1, deep/zone))*9))
                            const by = next-view.contentY
                            if (Math.abs(by) < 0.1) return
                            view.contentY = next
                            mover.follow(Qt.point(slot.pointer.x, slot.pointer.y+by))
                        }
                    }
                    // Always from the arrangement the drag began with, so passing over a control leaves no trace
                    function show() {
                        const next = Controls.dropped(began, slot.name, over.x, over.y)
                        grid.held = next
                    }
                    onReleased: {
                        rest.stop()
                        if (dragging) { show(); grid.keep(grid.held) }
                        else grid.picked = grid.picked === slot.name ? "" : slot.name
                        dragging = false
                        grid.dragging = ""
                    }
                    onCanceled: { rest.stop(); dragging = false; grid.dragging = ""; grid.held = null }
                }
                EditBadge {
                    x: -7; y: -7
                    glyph: "\ue15b"
                    tip: Strings.tr("Remove")
                    onTapped: grid.remove(slot.name)
                }
                // Pulled, the control takes the size closest to the pointer; clicked, its sizes are shown
                MouseArea {
                    id: puller
                    readonly property var sizes: Controls.catalog[slot.name]
                    property bool pulling: false
                    property point start
                    property var began: null
                    visible: sizes.length > 1
                    // On a small control it keeps to the corner: the middle is there to move it
                    readonly property real side: Math.min(slot.last.w, slot.last.h) > 1 ? 27 : 18
                    x: parent.width - width + 5; y: parent.height - height + 5
                    width: side; height: side
                    preventStealing: true
                    hoverEnabled: true
                    cursorShape: Qt.SizeFDiagCursor
                    Accessible.role: Accessible.Button
                    Accessible.name: Strings.tr("Size")
                    // The cells it had when it was taken: it may move to the left while it grows, which must not count as pulling
                    property var from: null
                    onPressed: mouse => { pulling = false; began = grid.items; from = slot.spot; start = mapToItem(grid, mouse.x, mouse.y) }
                    onPositionChanged: mouse => {
                        if (!pressed) return
                        const at = mapToItem(grid, mouse.x, mouse.y)
                        if (!pulling && Math.hypot(at.x-start.x, at.y-start.y) < 6) return
                        pulling = true
                        // At the right edge there is little room to pull into, so there it takes half the way
                        const wide = (at.x-start.x)/(grid.cellWidth+grid.gap)*(at.x > start.x && from.x+from.w === Controls.columns ? 2 : 1)
                        const size = Controls.nearestSize(slot.name, from.w+wide, from.h+(at.y-start.y)/(grid.cellHeight+grid.gap), grid.size(slot.name))
                        if (size !== grid.size(slot.name)) grid.held = Controls.resized(began, slot.name, size)
                    }
                    onReleased: { if (grid.held) grid.keep(grid.held); grid.picked = slot.name }
                    onCanceled: grid.held = null
                    Canvas {
                        anchors { right: parent.right; bottom: parent.bottom }
                        width: 27; height: 27
                        opacity: puller.containsMouse || puller.pressed ? 1 : 0.7
                        onAvailableChanged: requestPaint()
                        // An arc that follows the control's round corner
                        onPaint: {
                            const c = getContext("2d")
                            c.reset(); c.lineCap = "round"
                            for (const [ink, width] of [[Qt.rgba(0,0,0,0.35), 5.5], ["#ffffff", 3.2]]) {
                                c.strokeStyle = ink; c.lineWidth = width
                                c.beginPath(); c.arc(0, 0, 20.5, 0.14*Math.PI, 0.36*Math.PI); c.stroke()
                            }
                        }
                    }
                }
            }
        }
    }

    component EditBadge: MouseArea {
        id: badge
        property string glyph
        property string tip
        signal tapped
        width: 24; height: 24
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        Accessible.role: Accessible.Button
        Accessible.name: tip
        Accessible.onPressAction: tapped()
        onClicked: tapped()
        Rectangle {
            anchors.centerIn: parent
            width: 18; height: 18; radius: 9
            color: badge.pressed ? "#c9c9c9" : badge.containsMouse ? "#ffffff" : "#e4e4e4"
            border.width: 1; border.color: Qt.rgba(0,0,0,0.25)
            Glass.Symbol { anchors.centerIn: parent; text: badge.glyph; size: 13; color: "#1c1c1c"; font.weight: Font.Bold }
        }
    }
}
