pragma ComponentBehavior: Bound

import QtQuick
import Yasb.Bar
import "../widgets/BrutSkin"
import "../widgets/BrutMenu"

// Neo-brutalism: no bar strip. Each slot is a paper island with a thick outline and a hard shadow, and each
// widget in it sits on a raised chip.
Bar {
    id: bar

    readonly property color ink: theme.colors.border
    // Under the islands and popups: a colored slab with its own outline, which shows on a dark wallpaper
    // where a black shadow is lost. Chips cast a plain ink shadow onto the paper.
    property color shadowColor: Skin.current.slab
    property color chipColor: theme.colors.control
    property var chipColors: ({
        PowerMenu: Skin.current.yellow,
        BrutTheme: Skin.current.slab,
        Systray: Skin.current.tray,
        Media: Skin.current.pink,
        Cpu: Skin.current.green,
        Memory: Skin.current.purple,
        BrutClock: theme.colors.accent,
        Notifications: Skin.current.coral
    })
    // Neighbors from this list share one chip, with a dot between them
    property list<string> capsule: ["Volume", "Network"]

    property int islandOutline: 2
    property int islandShadow: 5
    property int islandRadius: 12
    property int islandPadding: 6
    property int chipOutline: 2
    property int chipShadow: 3
    property int chipRadius: 8
    // From a widget to the sides of its chip, and between two chips
    property int chipPadding: 9
    property int chipGap: 8

    contextMenu: Component {
        BrutBarMenu {}
    }
    color: "transparent"
    radius: 0
    backdropShapes: []
    padding: islandPadding + chipPadding
    spacing: 2 * chipPadding + chipShadow + chipGap
    // Room for the island's shadow, which also keeps the widgets centred on their chips
    bottomPadding: vertical ? padding + islandShadow : islandShadow
    rightPadding: vertical ? islandShadow : padding + islandShadow

    readonly property var shapes: measure()

    function measure(): var {
        const islands = []
        const chips = []
        const dots = []
        // The slots register in no set order
        const ordered = [...slots].sort((a, b) => vertical ? a.y - b.y : a.x - b.x)
        for (const slot of ordered) {
            const start = vertical ? topPadding + slot.y + slot.contentStart
                                   : leftPadding + slot.x + slot.contentStart
            const runs = []
            for (const widget of slot.content.children) {
                // The slot's Repeater is a child too, and has no modelData
                if (widget.modelData === undefined || !widget.visible)
                    continue
                const size = vertical ? widget.height : widget.width
                if (size <= 0)
                    continue
                const name = widget.modelData.name
                const from = start + (vertical ? widget.y : widget.x)
                const shared = capsule.includes(name)
                const last = runs[runs.length - 1]
                if (shared && last?.shared) {
                    dots.push((last.to + from) / 2)
                    last.to = from + size
                } else {
                    runs.push({ from: from, to: from + size, shared: shared, color: chipColors[name] ?? chipColor })
                }
            }
            if (runs.length === 0)
                continue
            islands.push({
                from: runs[0].from - chipPadding - islandPadding,
                to: runs[runs.length - 1].to + chipPadding + islandPadding
            })
            for (const run of runs)
                chips.push({ from: run.from - chipPadding, to: run.to + chipPadding, color: run.color })
        }
        return { islands: islands, chips: chips, dots: dots }
    }

    // An outlined shape over a solid copy of itself, moved down and right
    component Slab: Item {
        id: slab_

        property color fill
        property color ink
        property color slab: ink
        property real radius
        property int outline
        property int depth

        Rectangle {
            x: slab_.depth
            y: slab_.depth
            width: slab_.width
            height: slab_.height
            radius: slab_.radius
            color: slab_.slab
            border.width: slab_.outline
            border.color: slab_.ink
        }

        Rectangle {
            anchors.fill: parent
            radius: slab_.radius
            color: slab_.fill
            border.width: slab_.outline
            border.color: slab_.ink
        }
    }

    Item {
        parent: bar.background
        anchors.fill: parent

        Repeater {
            model: bar.shapes.islands

            delegate: Slab {
                required property var modelData
                readonly property real thickness: (bar.vertical ? bar.width : bar.height) - bar.islandShadow

                x: bar.vertical ? 0 : modelData.from
                y: bar.vertical ? modelData.from : 0
                width: bar.vertical ? thickness : modelData.to - modelData.from
                height: bar.vertical ? modelData.to - modelData.from : thickness
                fill: bar.theme.bar.background
                ink: bar.ink
                slab: bar.shadowColor
                radius: bar.islandRadius
                outline: bar.islandOutline
                depth: bar.islandShadow
            }
        }

        Repeater {
            model: bar.shapes.chips

            delegate: Slab {
                required property var modelData
                readonly property real thickness: (bar.vertical ? bar.width : bar.height) - bar.islandShadow
                    - 2 * bar.islandPadding

                x: bar.vertical ? bar.islandPadding : modelData.from
                y: bar.vertical ? modelData.from : bar.islandPadding
                width: bar.vertical ? thickness : modelData.to - modelData.from
                height: bar.vertical ? modelData.to - modelData.from : thickness
                fill: modelData.color
                ink: bar.ink
                radius: bar.chipRadius
                outline: bar.chipOutline
                depth: bar.chipShadow
            }
        }

        Repeater {
            model: bar.shapes.dots

            delegate: Rectangle {
                required property real modelData
                readonly property real middle: ((bar.vertical ? bar.width : bar.height) - bar.islandShadow) / 2

                x: Math.round((bar.vertical ? middle : modelData) - width / 2)
                y: Math.round((bar.vertical ? modelData : middle) - height / 2)
                width: 4
                height: 4
                radius: 2
                color: bar.theme.colors.textTertiary
            }
        }
    }
}
