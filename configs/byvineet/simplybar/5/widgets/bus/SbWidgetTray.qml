pragma ComponentBehavior: Bound
import QtQuick
import Yasb.Themes

// Bar widgets as chips in Left, Centre, Right and a tray for unused ones.
// Drop between chips to move; drop onto the middle of one to group them.
Item {
    id: tray

    required property Theme theme
    required property var widgets   // [{ id, label, icon }]
    required property var zones     // { left, center, right, off }
    required property var groups    // [[id, id]]
    signal edited(var zones, var groups)

    readonly property var names: ["left", "center", "right", "off"]
    readonly property var titles: [qsTr("Left"), qsTr("Centre"), qsTr("Right"), qsTr("Tray · not on the bar")]
    readonly property int chipW: 132
    readonly property int chipH: 34
    readonly property int gap: 6
    readonly property int perRow: Math.max(1, Math.floor((width - 12 + gap) / (chipW + gap)))

    function zoneHeight(i: int): real {
        return 26 + Math.max(1, Math.ceil(zones[names[i]].length / perRow)) * (chipH + gap)
    }
    function zoneTop(i: int): real {
        let y = 0
        for (let k = 0; k < i; k++)
            y += zoneHeight(k) + 8
        return y
    }
    implicitHeight: zoneTop(4)

    function groupOf(id: string): int { return groups.findIndex(g => g.includes(id)) }

    function drop(id: string, cx: real, cy: real): void {
        let z = names.findIndex((n, i) => cy < zoneTop(i) + zoneHeight(i) + 4)
        if (z < 0)
            z = 3
        const row = Math.max(0, Math.floor((cy - zoneTop(z) - 22) / (chipH + gap)))
        const column = (cx - 6) / (chipW + gap)
        const old = zones[names[z]]
        const under = column % 1 > 0.25 && column % 1 < 0.75 ? old[row * perRow + Math.floor(column)] : undefined

        const next = {}
        for (const n of names)
            next[n] = zones[n].filter(other => other !== id)
        let sets = groups.map(g => g.filter(other => other !== id))
        const list = next[names[z]]

        if (under !== undefined && under !== id && z < 3) {
            list.splice(list.indexOf(under) + 1, 0, id)
            const set = sets.find(g => g.includes(under))
            if (set)
                set.push(id)
            else
                sets.push([under, id])
        } else {
            const slot = Math.min(old.length, row * perRow + Math.max(0, Math.min(perRow, Math.round(column))))
            const at = old.slice(0, slot).filter(other => other !== id).length
            list.splice(at, 0, id)
            // Landing between two members of a group joins it
            const set = sets.find(g => g.includes(list[at - 1]) && g.includes(list[at + 1]))
            if (set && z < 3)
                set.push(id)
        }
        edited(next, sets.filter(g => g.length > 1))
    }

    Repeater {
        model: 4
        delegate: Rectangle {
            id: zone
            required property int index
            y: tray.zoneTop(index)
            width: tray.width
            height: tray.zoneHeight(index)
            radius: 12
            color: index < 3 ? tray.theme.colors.control : "transparent"
            border.width: 1
            border.color: tray.theme.colors.controlBorder
            Text {
                x: 10
                y: 6
                text: tray.titles[zone.index]
                color: tray.theme.colors.textSecondary
                font.family: tray.theme.popup.font.family
                font.pixelSize: 11
                font.weight: Font.DemiBold
            }
        }
    }

    Repeater {
        model: tray.widgets
        delegate: Rectangle {
            id: chip
            required property var modelData
            readonly property int zoneIndex: Math.max(0, tray.names.findIndex(n => tray.zones[n].includes(modelData.id)))
            readonly property var peers: tray.zones[tray.names[zoneIndex]]
            readonly property int at: peers.indexOf(modelData.id)
            readonly property int group: tray.groupOf(modelData.id)
            readonly property bool linked: group >= 0 && at > 0 && tray.groupOf(peers[at - 1]) === group
            property bool dragging: false
            property real dragX: 0
            property real dragY: 0

            x: dragging ? dragX : 6 + (at % tray.perRow) * (tray.chipW + tray.gap)
            y: dragging ? dragY : tray.zoneTop(zoneIndex) + 24 + Math.floor(at / tray.perRow) * (tray.chipH + tray.gap)
            z: dragging ? 2 : 1
            width: tray.chipW
            height: tray.chipH
            radius: 10
            color: area.containsMouse || dragging ? tray.theme.colors.controlHover : tray.theme.colors.background
            border.width: group >= 0 ? 2 : 1
            border.color: group >= 0 ? tray.theme.colors.accent : tray.theme.colors.controlBorder
            Accessible.role: Accessible.Button
            Accessible.name: modelData.label

            Behavior on x { enabled: !chip.dragging; NumberAnimation { duration: ControlBus.ms(200); easing.type: Easing.OutCubic } }
            Behavior on y { enabled: !chip.dragging; NumberAnimation { duration: ControlBus.ms(200); easing.type: Easing.OutCubic } }

            // Joins this chip to the one before it in the same group
            Rectangle {
                visible: chip.linked && !chip.dragging && chip.at % tray.perRow !== 0
                x: -tray.gap - 2
                anchors.verticalCenter: parent.verticalCenter
                width: tray.gap + 4
                height: 4
                color: tray.theme.colors.accent
            }
            SbGlyph { x: 9; anchors.verticalCenter: parent.verticalCenter; theme: tray.theme; text: chip.modelData.icon; font.pixelSize: 16 }
            Text {
                x: 32
                width: parent.width - 38
                anchors.verticalCenter: parent.verticalCenter
                text: chip.modelData.label
                elide: Text.ElideRight
                color: tray.theme.colors.text
                font.family: tray.theme.popup.font.family
                font.pixelSize: 11
            }
            MouseArea {
                id: area
                property point start
                anchors.fill: parent
                hoverEnabled: true
                preventStealing: true
                cursorShape: chip.dragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                onPressed: mouse => start = Qt.point(mouse.x, mouse.y)
                onPositionChanged: mouse => {
                    if (!pressed || (!chip.dragging && Math.abs(mouse.x - start.x) + Math.abs(mouse.y - start.y) < 8))
                        return
                    const p = mapToItem(tray, mouse.x, mouse.y)
                    chip.dragX = p.x - start.x
                    chip.dragY = p.y - start.y
                    chip.dragging = true
                }
                onReleased: {
                    if (!chip.dragging)
                        return
                    const cx = chip.dragX + chip.width / 2, cy = chip.dragY + chip.height / 2
                    chip.dragging = false
                    tray.drop(chip.modelData.id, cx, cy)
                }
                onCanceled: chip.dragging = false
            }
        }
    }
}
