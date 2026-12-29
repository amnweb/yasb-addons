pragma ComponentBehavior: Bound
import QtQuick

// Draws one pill behind neighbouring widgets that belong to the same group
Item {
    id: layer

    required property var bar
    property int revision: 0
    anchors.fill: parent

    readonly property var pills: {
        revision
        const found = []
        for (const slot of (bar.slots ?? [])) {
            const unused = [slot.x, slot.y, slot.width, slot.height]
            let run = null
            for (const child of slot.content.children) {
                if (child.modelData === undefined || !child.visible || child.width <= 0 || child.height <= 0)
                    continue
                const group = ControlBus.barWidgetGroups.findIndex(g => g.includes(child.modelData.name))
                const moved = [child.x, child.y]
                const r = layer.mapFromItem(child, 0, 0, child.width, child.height)
                if (run && group >= 0 && run.group === group) {
                    run.right = Math.max(run.right, r.x + r.width)
                    run.bottom = Math.max(run.bottom, r.y + r.height)
                    run.count++
                } else {
                    run = { group: group, left: r.x, top: r.y, right: r.x + r.width, bottom: r.y + r.height, count: 1 }
                    if (group >= 0)
                        found.push(run)
                }
            }
        }
        return found.filter(run => run.count > 1)
    }

    Repeater {
        model: layer.pills
        delegate: Rectangle {
            required property var modelData
            x: modelData.left - 4
            y: modelData.top - 1
            width: modelData.right - modelData.left + 8
            height: modelData.bottom - modelData.top + 2
            radius: Math.min(width, height) / 2
            color: Qt.alpha(layer.bar.theme.colors.text, 0.06)
            border.width: 1
            border.color: Qt.alpha(layer.bar.theme.colors.text, 0.14)
        }
    }

    // Positions settle a frame or two after widgets load or resize
    Timer { interval: 500; repeat: true; running: ControlBus.barWidgetGroups.length > 0; onTriggered: layer.revision++ }
}
