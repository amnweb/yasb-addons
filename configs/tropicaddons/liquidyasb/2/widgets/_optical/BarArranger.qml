pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Templates as T
import Yasb.Bar
import "LiquidStrings.js" as Strings

// The bar in small. Its widgets are dragged to where they should be, or under it, where those wait that it does not
// show. What can be dragged can also be done with the buttons of the chosen widget and with the keyboard.
Item {
    id: root

    required property BarBase bar
    // The spoken name of a widget
    required property var titleOf
    property string query
    readonly property var prefs: bar.prefs
    readonly property var places: bar.places
    readonly property var slots: ["left", "center", "right"]
    readonly property bool matches: query === "" || names.some(name => found(name))

    property string chosen
    property string dragged
    // Where the dragged one would go: { slot, index }, slot "off" for none
    property var drop: null
    // Kept as long as it holds the same widgets, so they are not made anew when they move
    property var names: []
    // The names that are seen in each slot, and under "off" the others; the dragged one where it would go
    readonly property var shown: {
        const result = sorted(dragged)
        if (dragged !== "" && drop) result[drop.slot].splice(drop.index, 0, dragged)
        return result
    }

    readonly property int side: 14
    readonly property real gap: 10
    readonly property real inset: 8
    readonly property int stripHeight: 44
    // One place more than there are widgets, so there is always some air between the slots
    readonly property real cell: Math.min(30, Math.floor((board.width - 2*inset - 2*gap)/(names.length + 1)))

    visible: matches
    Layout.fillWidth: true
    implicitHeight: board.y + board.height + 14

    function found(name) { return query === "" || titleOf(name).toLocaleLowerCase(Qt.locale()).includes(query) }
    function glyphOf(name) {
        switch (name) {
        case "Cpu": return "\ue322"
        case "Memory": return "\ue30d"
        case "ActiveWindow": return "\ue069"
        case "Clock": return "\ue8b5"
        case "Media": return "\ue405"
        case "Weather": return "\uf172"
        case "Focus": return "\ue425"
        case "Notes": return "\ue745"
        case "Systray": return "\ue5cf"
        case "Wallpapers": return "\ue3f4"
        case "Brightness": return "\ue518"
        case "Volume": return "\ue050"
        case "Notifications": return "\ue7f4"
        case "ControlCenter": return "\ue429"
        case "PowerMenu": return "\uf8c7"
        default: return "\ue87b"
        }
    }
    function slotTitle(slot) {
        return slot === "left" ? Strings.tr("Left") : slot === "center" ? Strings.tr("Center") : slot === "right" ? Strings.tr("Right") : Strings.tr("Not on the bar")
    }
    function sorted(without) {
        const result = { "left": [], "center": [], "right": [], "off": [] }
        for (const slot of slots)
            for (const name of places[slot])
                if (name !== without) result[prefs.hidden.includes(name) ? "off" : slot].push(name)
        result.off.sort((a, b) => prefs.hidden.indexOf(a) - prefs.hidden.indexOf(b))
        return result
    }
    function placeOf(name) {
        for (const slot of Object.keys(shown)) {
            const index = shown[slot].indexOf(name)
            if (index >= 0) return { slot: slot, index: index }
        }
        return null
    }

    function readNames() {
        const now = [].concat(places.left, places.center, places.right).sort()
        if (now.join("/") === names.join("/")) return
        names = now
        if (!now.includes(chosen)) chosen = ""
        Qt.callLater(arrange)
    }
    onPlacesChanged: readNames()
    onShownChanged: Qt.callLater(arrange)
    onCellChanged: Qt.callLater(arrange)
    Component.onCompleted: readNames()

    // Where each slot begins, for so many widgets in them. An empty one keeps the room of one.
    function begins(left, center, right) {
        const room = count => Math.max(1, count)*cell, end = board.width - inset
        const last = end - room(right)
        const first = inset + room(left) + gap
        return { left: inset, right: last, center: Math.max(first, Math.min(last - gap - room(center), (board.width - room(center))/2)) }
    }
    function arrange() {
        if (board.width <= 0) return
        const from = begins(shown.left.length, shown.center.length, shown.right.length), ghost = { on: false }
        for (const slot of slots) {
            const count = shown[slot].length
            // What stands right is read from the right end
            const start = slot === "right" ? board.width - inset - count*cell : from[slot]
            const ground = grounds.itemAt(slots.indexOf(slot))
            ground?.go(from[slot] - 3, Math.max(1, count)*cell + 6)
            shown[slot].forEach((name, index) => place(name, start + index*cell, (stripHeight - 30)/2, cell, false))
        }
        let x = 8, y = tray.y + 8
        for (const name of shown.off) {
            const width = chipOf(name)?.longWidth ?? 0
            if (x > 8 && x + width > board.width - 8) { x = 8; y += 36 }
            place(name, x, y, width, true)
            x += width + 6
        }
        tray.rows = (y - tray.y - 8)/36 + 1
    }
    function chipOf(name) {
        for (let i = 0; i < chips.count; ++i)
            if (chips.itemAt(i)?.modelData === name) return chips.itemAt(i)
        return null
    }
    function place(name, x, y, width, named) {
        if (name === dragged) { landing.x = x; landing.y = y; landing.width = width; return }
        chipOf(name)?.go(x, y, width, named)
    }

    // The place under the pointer, as the widgets stand without the dragged one
    function aim(x, y) {
        const rest = sorted(dragged), clamp = (value, top) => Math.max(0, Math.min(top, value))
        if (y > stripHeight + 12) return { slot: "off", index: rest.off.length }
        const count = { left: rest.left.length, center: rest.center.length, right: rest.right.length }
        const from = begins(count.left, count.center, count.right), width = slot => Math.max(1, count[slot])*cell
        if (x < (from.left + width("left") + from.center)/2)
            return { slot: "left", index: clamp(Math.floor((x - inset)/cell), count.left) }
        if (x > (from.center + width("center") + from.right)/2)
            return { slot: "right", index: count.right - clamp(Math.floor((board.width - inset - x)/cell), count.right) }
        return { slot: "center", index: clamp(Math.floor((x - begins(count.left, count.center + 1, count.right).center)/cell), count.center) }
    }

    // index counts the widgets that are seen; the hidden ones between them keep their places
    function put(name, slot, index) {
        const hidden = prefs.hidden
        if (slot === "off") {
            if (!hidden.includes(name)) bar.setPref("hidden", hidden.concat([name]))
            return
        }
        const seen = sorted(name)[slot], all = places[slot].filter(other => other !== name)
        const at = index < seen.length ? all.indexOf(seen[index]) : seen.length > 0 ? all.indexOf(seen[seen.length-1]) + 1 : all.length
        const before = placeOf(name)
        if (hidden.includes(name) || before?.slot !== slot || before.index !== index) bar.moveWidget(name, slot, at)
        if (hidden.includes(name)) bar.setPref("hidden", hidden.filter(other => other !== name))
    }
    // Back to where it was
    function restore(name) { bar.setPref("hidden", prefs.hidden.filter(other => other !== name)) }
    // One place on, from the end of a slot into the next
    function stepTo(name, by) {
        const now = placeOf(name)
        if (!now || now.slot === "off") return null
        const index = now.index + by
        if (index >= 0 && index < shown[now.slot].length) return { slot: now.slot, index: index }
        const next = slots[slots.indexOf(now.slot) + by]
        return next ? { slot: next, index: by > 0 ? 0 : shown[next].length } : null
    }
    function step(name, by) {
        const next = stepTo(name, by)
        if (next) put(name, next.slot, next.index)
    }
    function choose(name, reason) {
        chosen = name
        chipOf(name)?.forceActiveFocus(reason ?? Qt.OtherFocusReason)
    }
    function neighbour(name, by) {
        const all = [].concat(shown.left, shown.center, shown.right, shown.off)
        return all[all.indexOf(name) + by]
    }
    function cancel() { dragged = ""; drop = null }

    Item {
        id: board
        x: root.side; y: 14
        width: parent.width - 2*root.side
        height: tray.y + tray.height

        // The bar
        Rectangle {
            width: parent.width
            height: root.stripHeight
            radius: 13
            color: Qt.alpha("#000000", 0.22)
            border.width: 1
            border.color: Qt.alpha("#ffffff", 0.10)
        }
        Repeater {
            id: grounds
            model: root.slots
            Rectangle {
                id: ground
                required property string modelData
                property bool placed: false
                function go(toX, toWidth) {
                    if (!placed || root.bar.reducedMotion) { Motion.halt(ground); x = toX; width = toWidth; placed = true; return }
                    if (x !== toX) Motion.glide(ground, "x", x, toX, 190, Easing.OutCubic, 0, 1)
                    if (width !== toWidth) Motion.glide(ground, "width", width, toWidth, 190, Easing.OutCubic, 0, 1)
                }
                y: (root.stripHeight - height)/2
                height: 32
                radius: 16
                color: Qt.alpha("#ffffff", root.dragged !== "" && root.drop?.slot === modelData ? 0.14 : 0.07)
                Component.onDestruction: Motion.halt(ground)
            }
        }

        // What is chosen, and what can be done with it
        RowLayout {
            id: line
            readonly property string name: root.dragged || root.chosen
            readonly property var at: name === "" ? null : root.placeOf(name)
            y: root.stripHeight + 8
            width: parent.width
            height: 32
            spacing: 4
            PanelText {
                objectName: "arrangerLine"
                theme: root.bar.theme
                Layout.leftMargin: 4
                Layout.fillWidth: line.name === ""
                text: line.name === "" ? Strings.tr("Drag to arrange. Drop below to remove from the bar.") : root.titleOf(line.name)
                size: line.name === "" ? 12 : 13
                rank: line.name === "" ? 1 : 0
                font.weight: line.name === "" ? Font.Normal : Font.DemiBold
            }
            PanelText {
                theme: root.bar.theme
                visible: line.name !== ""
                Layout.fillWidth: true
                Layout.leftMargin: 4
                text: !line.at ? "" : root.dragged !== "" && line.at.slot === "off" ? Strings.tr("Remove from bar") : root.slotTitle(line.at.slot)
                size: 12
                rank: 1
            }
            SymbolButton {
                objectName: "earlier"
                visible: root.dragged === "" && !!line.at && line.at.slot !== "off"
                implicitWidth: 32; implicitHeight: 30
                systemReducedMotion: root.bar.reducedMotion
                textColor: root.bar.theme.colors.text
                focusPolicy: Qt.StrongFocus
                glyph: "\ue5cb"
                tip: Strings.tr("Earlier")
                enabled: !!line.at && !!root.stepTo(line.name, -1)
                ToolTip.visible: hovered; ToolTip.delay: 500; ToolTip.text: tip
                onClicked: root.step(line.name, -1)
            }
            SymbolButton {
                objectName: "later"
                visible: root.dragged === "" && !!line.at && line.at.slot !== "off"
                implicitWidth: 32; implicitHeight: 30
                systemReducedMotion: root.bar.reducedMotion
                textColor: root.bar.theme.colors.text
                focusPolicy: Qt.StrongFocus
                glyph: "\ue5cc"
                tip: Strings.tr("Later")
                enabled: !!line.at && !!root.stepTo(line.name, 1)
                ToolTip.visible: hovered; ToolTip.delay: 500; ToolTip.text: tip
                onClicked: root.step(line.name, 1)
            }
            GlassAction {
                objectName: "turn"
                readonly property bool off: line.at?.slot === "off"
                visible: root.dragged === "" && !!line.at
                implicitHeight: 30
                leftPadding: 13; rightPadding: 13
                systemReducedMotion: root.bar.reducedMotion
                focusPolicy: Qt.StrongFocus
                text: off ? Strings.tr("Add to bar") : Strings.tr("Remove from bar")
                onClicked: off ? root.restore(line.name) : root.put(line.name, "off", 0)
            }
        }

        // Those that the bar does not show
        Rectangle {
            id: tray
            property int rows: 1
            y: root.stripHeight + 48
            width: parent.width
            height: rows*36 + 10
            radius: 13
            color: Qt.alpha("#ffffff", root.dragged !== "" && root.drop?.slot === "off" ? 0.10 : 0.03)
            border.width: 1
            border.color: Qt.alpha("#ffffff", 0.07)
            PanelText {
                theme: root.bar.theme
                anchors.centerIn: parent
                visible: root.shown.off.length === 0
                text: Strings.tr("Widgets you remove wait here")
                size: 12
                rank: 2
            }
        }

        // Where the dragged one will land
        Rectangle {
            id: landing
            visible: root.dragged !== ""
            height: 30
            radius: 15
            color: Qt.alpha("#ffffff", 0.08)
            border.width: 1
            border.color: Qt.alpha("#ffffff", 0.38)
        }

        Repeater {
            id: chips
            model: root.names
            T.Control {
                id: chip
                required property string modelData
                required property int index
                objectName: "chip-" + modelData
                readonly property bool lifted: root.dragged === modelData
                readonly property bool chosen: root.chosen === modelData
                readonly property real longWidth: Math.ceil(label.implicitWidth) + 46
                property bool named: false
                property bool placed: false
                property bool opticalHover: true
                property string opticalKind: "arranger-chip"
                property real opticalCornerRadius: height/2
                height: 30
                z: lifted ? 2 : 1
                scale: lifted && !root.bar.reducedMotion ? 1.1 : 1
                opacity: root.found(modelData) ? 1 : 0.3
                // One stop for the Tab key, the arrows go on from there
                activeFocusOnTab: activeFocus || chosen || root.chosen === "" && root.neighbour(modelData, -1) === undefined
                Accessible.role: Accessible.Button
                Accessible.name: `${root.titleOf(modelData)}, ${root.slotTitle(root.placeOf(modelData)?.slot)}`
                Accessible.focusable: true
                Accessible.onPressAction: root.choose(modelData)

                function go(toX, toY, toWidth, long) {
                    named = long
                    if (!placed || root.bar.reducedMotion) {
                        Motion.halt(chip)
                        x = toX; y = toY; width = toWidth; placed = true
                        return
                    }
                    const to = { x: toX, y: toY, width: toWidth }
                    for (const key of Object.keys(to)) {
                        if (chip[key] !== to[key]) Motion.glide(chip, key, chip[key], to[key], 190, Easing.OutCubic, 0, 1)
                        else Motion.halt(chip, key)
                    }
                }
                Component.onCompleted: Qt.callLater(root.arrange)
                Component.onDestruction: Motion.halt(chip)
                onLongWidthChanged: if (named) Qt.callLater(root.arrange)
                onVisualFocusChanged: if (visualFocus) root.chosen = modelData
                // While it is dragged, Escape puts it back and does not close the window
                Keys.onShortcutOverride: event => event.accepted = event.key === Qt.Key_Escape && lifted
                Keys.onPressed: event => {
                    const by = event.key === Qt.Key_Left ? -1 : event.key === Qt.Key_Right ? 1 : 0
                    if (by !== 0 && event.modifiers & (Qt.ShiftModifier | Qt.ControlModifier)) root.step(modelData, by)
                    else if (by !== 0) {
                        const next = root.neighbour(modelData, by)
                        if (next !== undefined) root.choose(next, Qt.TabFocusReason)
                    }
                    else if (event.key === Qt.Key_Delete) root.put(modelData, "off", 0)
                    else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) && named) root.restore(modelData)
                    else if (event.key === Qt.Key_Escape && lifted) { touch.given = true; root.cancel() }
                    else return
                    event.accepted = true
                }

                Rectangle {
                    anchors.fill: parent
                    anchors.leftMargin: chip.named ? 0 : 1
                    anchors.rightMargin: anchors.leftMargin
                    radius: height/2
                    color: Qt.alpha("#ffffff", chip.lifted ? 0.34 : chip.chosen ? 0.20 : chip.named ? 0.07 : 0)
                    border.width: chip.visualFocus ? 2 : 0
                    border.color: Qt.alpha("#ffffff", 0.53)
                }
                Symbol {
                    id: mark
                    x: chip.named && !chip.lifted ? 11 : (chip.width - width)/2
                    width: 18
                    height: parent.height
                    size: 18
                    text: root.glyphOf(chip.modelData)
                    color: root.bar.theme.colors.text
                }
                PanelText {
                    id: label
                    theme: root.bar.theme
                    visible: chip.named && !chip.lifted
                    x: 35
                    width: chip.width - x - 6
                    height: parent.height
                    verticalAlignment: Text.AlignVCenter
                    text: root.titleOf(chip.modelData)
                    size: 12
                }

                ToolTip.visible: touch.containsMouse && !touch.pressed && !chip.named && root.dragged === "" && !chip.chosen
                ToolTip.delay: 350
                ToolTip.text: root.titleOf(modelData)

                MouseArea {
                    id: touch
                    property Item opticalOwner: chip
                    property point start
                    // The drag was given up with Escape, the button is still down
                    property bool given: false
                    anchors.fill: parent
                    hoverEnabled: true
                    preventStealing: true
                    cursorShape: chip.lifted ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    onPressed: mouse => {
                        given = false
                        start = mapToItem(board, mouse.x, mouse.y)
                        root.choose(chip.modelData, Qt.MouseFocusReason)
                    }
                    onPositionChanged: mouse => {
                        if (!pressed || given) return
                        const at = mapToItem(board, mouse.x, mouse.y)
                        if (!chip.lifted) {
                            if (Math.hypot(at.x - start.x, at.y - start.y) <= 4) return
                            Motion.halt(chip)
                            root.drop = root.aim(at.x, at.y)
                            root.dragged = chip.modelData
                            chip.width = root.cell
                        }
                        // Under the pointer, and never out of the board
                        chip.x = Math.max(0, Math.min(board.width - chip.width, at.x - chip.width/2))
                        chip.y = Math.max(-4, Math.min(board.height - chip.height + 4, at.y - chip.height/2))
                        const next = root.aim(at.x, at.y)
                        if (next.slot !== root.drop.slot || next.index !== root.drop.index) root.drop = next
                    }
                    onReleased: {
                        if (!chip.lifted) return
                        const to = root.drop
                        root.cancel()
                        root.put(chip.modelData, to.slot, to.index)
                    }
                    onCanceled: root.cancel()
                }
            }
        }
    }
}
