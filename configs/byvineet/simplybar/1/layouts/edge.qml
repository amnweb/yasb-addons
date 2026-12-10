import QtQuick
import Yasb.Bar

// ─────────────────────────────────────────────────────────────
// EdgeBar — the thin, fully transparent strip a bar draws along
// a side edge of the screen. Nothing is painted here; its only
// job is to host the widgets that own the edge. The right-edge
// strip carries the control center (widgets/controlcenter):
// resting the pointer anywhere on the strip grows the panel out
// of the screen's edge, with the curves and the spring that the
// rest of the bar family uses (layouts/YasbIslandDrawer.qml).
// ─────────────────────────────────────────────────────────────
Bar {
    id: edge

    // Invisible by design: the edge is a hover zone, not a surface
    color: "transparent"
    radius: 0
    padding: 0
    spacing: 0
}
