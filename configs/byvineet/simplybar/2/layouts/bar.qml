import QtQuick
import Yasb.Bar
import "../widgets/bus"

// ─────────────────────────────────────────────────────────────
// Premium IslandBar — floating flat-glass islands (v9 refresh)
//
// • Every slot's widgets sit together on one glass island that
//   extends 10px past its first and last widget.
// • railHeight 0 = no connecting rail: clean, floating pills.
// • edgeRadius makes the end islands curve into the screen sides.
// • Flat single-tone fill (no gradients, no tints), tuned for
//   zero-blur legibility; a 320ms colour cross-fade keeps
//   recolouring buttery when the wallpaper or Windows accent
//   changes.
// • Radius family is intentionally consistent: islands 18 / drawers 22 /
//   cards 14 / compact controls 12.
// • The bar's one shared Popout panel (below) serves every
//   widget: Clock (calendar), Weather (forecast), Media (player),
//   Battery (charge card) and the control-center pill — all with
//   the same spring and a simple rounded card with fine border stems.
// • Widgets can be moved between slots and switched off at runtime
//   from Settings → Widgets → Bar Layout. The bar keeps each
//   widget's live instance (and its state) and simply re-parents
//   it into its slot, in the order config.yaml declares.
// ─────────────────────────────────────────────────────────────
IslandBar {
    id: bar

    // Flat translucent glass — tints smoothly with active music accent when playing,
    // falling back to the theme's neutral smoked glass.
    color: theme.popup.background
    border.width: 0.5
    border.color: theme.colors.border

    // Buttery recolour on wallpaper / accent / dark-mode changes
    Behavior on color { ColorAnimation { duration: 320; easing.type: Easing.InOutQuad } }
    Behavior on border.color { ColorAnimation { duration: 320; easing.type: Easing.InOutQuad } }

    // Connected top rail + floating-bottom islands
    railHeight: 5
    radius: 18
    edgeRadius: 0

    // Breathing room that matches the rest of the premium set
    padding: 12
    spacing: 6

    // ─────────────────────────────────────────────────────────────
    // widget that declares `property Component popout` grows the panel
    // out of the bar beside it while the pointer rests on the widget —
    // contents sliding out from behind the bar, a spring squashing and
    // stretching it along its motion, while border stems align the
    // rounded card to its source widget. A
    // widget with a `fullPopout` grows into it while a click pins it.
    // ─────────────────────────────────────────────────────────────
    property Popout popout: Popout { bar: bar }

    // The widget with a popout at a point in the window, or null. A widget
    // can list `popoutParts`, items with a popout of their own, such as
    // each icon of a group; the panel then shows the part under the pointer
    function popoutWidgetAt(position: point): Item {
        for (const slot of (bar.slots ?? [])) {
            // A slot can lose its contents while the bar reloads
            for (const loader of slot?.content?.children ?? []) {
                const item = (loader as Loader)?.item as Item
                if (!item || !loader.visible || !loader.contains(loader.mapFromItem(null, position)))
                    continue
                const parts = item.popoutParts ?? []
                for (let i = 0; i < parts.length; i++) {
                    const part = parts[i]
                    if (part && part.visible && part.popout && part.contains(part.mapFromItem(null, position)))
                        return part
                }
                if (item.popout)
                    return item
            }
        }
        return null
    }

    // ─────────────────────────────────────────────────────────────
    // Runtime widget placement. The host builds each slot's widgets
    // once from config.yaml; Settings can move each live instance between
    // Left, Center and Right while config.yaml order stays unchanged.
    // ─────────────────────────────────────────────────────────────

    // Every widget on this bar, in config.yaml order grouped by slot,
    // with the slot the config placed it in. Slots are walked in the
    // bar's natural left-center-right order, not the order they happened
    // to finish building in.
    function configWidgets(): var {
        const rows = []
        const bySlot = context.widgets ?? ({})
        const startName = vertical ? "top" : "left"
        const endName = vertical ? "bottom" : "right"
        const names = [startName, "center", endName]
        for (const slot of slots) {
            if (names.indexOf(slot.name) === -1)
                names.push(slot.name)
        }
        for (const slotName of names) {
            const list = bySlot[slotName] ?? []
            for (let i = 0; i < list.length; i++) {
                if (list[i])
                    rows.push({ name: list[i].name, slot: slotName })
            }
        }
        return rows
    }

    // The live Loader of a widget, or null
    function loaderFor(widgetName: string): Loader {
        for (const slot of (slots ?? [])) {
            for (const child of (slot?.content?.children ?? [])) {
                const loader = child as Loader
                if (loader && loader.modelData && loader.modelData.name === widgetName)
                    return loader
            }
        }
        return null
    }

    // Horizontal bars use left/center/right; vertical bars top/center/bottom
    function targetSlotName(requested: string): string {
        if (!vertical)
            return requested
        if (requested === "left")
            return "top"
        if (requested === "right")
            return "bottom"
        return "center"
    }

    function applyWidgetPositions(): void {
        const positions = ControlBus.barWidgetPositions ?? ({})
        const available = []

        // Collect the live instances before detaching — once a loader has
        // no slot, it is no longer listed in any slot's children
        for (const row of configWidgets()) {
            const loader = loaderFor(row.name)
            if (loader)
                available.push({ name: row.name, slot: row.slot, loader: loader })
        }
        if (available.length === 0)
            return

        // Detach every widget first; each panel is then rebuilt in its
        // original config.yaml order.
        for (let i = 0; i < available.length; i++)
            available[i].loader.parent = null

        // Re-attach each slot in its original config.yaml order.
        for (const slot of slots) {
            const rows = available.filter(row => {
                const wanted = positions[row.name] !== undefined
                    ? targetSlotName(positions[row.name])
                    : row.slot
                return wanted === slot.name
            })
            for (let i = 0; i < rows.length; i++) {
                if (rows[i].loader.parent === null)
                    rows[i].loader.parent = slot.content
            }
        }
    }

    // Coalesce successive placement changes so live widgets are only
    // reparented once after the last setting update.
    Timer {
        id: widgetLayoutApplyTimer
        interval: 1
        repeat: false
        onTriggered: bar.applyWidgetPositions()
    }

    function scheduleWidgetPositionApply(): void {
        widgetLayoutApplyTimer.restart()
    }

    Component.onCompleted: {
        // The host has finished building every slot's widgets; place them
        // wherever Settings says before the first frame shows.
        applyWidgetPositions()
    }
    Component.onDestruction: popout.hide()

    Connections {
        target: ControlBus
        function onBarWidgetPositionsChanged(): void { bar.scheduleWidgetPositionApply() }
    }

    HoverHandler {
        onHoveredChanged: {
            if (!hovered)
                bar.popout.hoveredWidget = null
        }
        onPointChanged: bar.popout.hoveredWidget = hovered ? bar.popoutWidgetAt(point.scenePosition) : null
    }
}
