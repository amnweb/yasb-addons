import QtQuick
import Yasb.Bar

// ─────────────────────────────────────────────────────────────
// Adapted from YASBElestia's frame layout by AshbornXS (MIT License,
// Copyright (c) 2026 AshbornXS). Modified for SimplyBar.
// See THIRD_PARTY_NOTICES.md.
//
// Premium IslandBar — floating flat-glass islands (v9 refresh)
//
// • Every slot's widgets sit together on one glass island that
//   extends 10px past its first and last widget.
// • railHeight 0 = no connecting rail: clean, floating pills.
// • edgeRadius makes the end islands curve into the screen sides.
// • Flat single-tone fill (no gradients, no tints), tuned for
//   zero-blur legibility; 700ms colour cross-fade keeps
//   recolouring buttery when the wallpaper or Windows accent
//   changes.
// • Radius family is intentionally consistent: islands 18 / drawers 22 /
//   cards 14 / compact controls 12.
// • The bar's one shared Popout panel (below) serves every
//   widget: Clock (calendar), Weather (forecast), Media (player),
//   Battery (charge card) and the control-center pill — all with
//   the same spring and a simple rounded card with fine border stems.
// ─────────────────────────────────────────────────────────────
IslandBar {
    id: bar

    // Flat translucent glass — tints smoothly with active music accent when playing,
    // falling back to the theme's neutral smoked glass.
    color: theme.popup.background
    border.width: 0.5
    border.color: theme.colors.border

    // Buttery recolour on wallpaper / accent / dark-mode changes
    Behavior on color { ColorAnimation { duration: 700; easing.type: Easing.InOutQuad } }
    Behavior on border.color { ColorAnimation { duration: 700; easing.type: Easing.InOutQuad } }

    // Connected top rail + floating-bottom islands
    railHeight: 5
    radius: 18
    edgeRadius: 0

    // Breathing room that matches the rest of the premium set
    padding: 12
    spacing: 6

    // ─────────────────────────────────────────────────────────────
    // YASBElestia's shared hover panel (Popout.qml, in this folder): a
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

    Component.onDestruction: popout.hide()

    HoverHandler {
        onHoveredChanged: {
            if (!hovered)
                bar.popout.hoveredWidget = null
        }
        onPointChanged: bar.popout.hoveredWidget = hovered ? bar.popoutWidgetAt(point.scenePosition) : null
    }
}
