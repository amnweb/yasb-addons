pragma ComponentBehavior: Bound
import QtQuick
import Yasb.Themes

// Panel sections as rows: drag one to reorder it, use its switch to show or hide it
Item {
    id: list

    required property Theme theme
    required property var items    // [{ id, label, glyph }]
    required property var order    // every section id, in panel order
    required property var hidden   // ids switched off
    signal edited(var order, var hidden)

    readonly property int rowHeight: 44
    readonly property int step: rowHeight + 4
    // The order while a row is being dragged, so nothing is saved until release
    property var draft: null
    readonly property var shown: draft ?? Array.from(order).filter(id => items.some(i => i.id === id))
    implicitHeight: shown.length * step - 4

    function move(id: string, to: int): void {
        const next = shown.filter(other => other !== id)
        next.splice(Math.max(0, Math.min(next.length, to)), 0, id)
        if (next.join() !== shown.join())
            draft = next
    }
    function commit(): void {
        if (draft === null)
            return
        edited(draft, Array.from(hidden))
        draft = null
    }
    function setOn(id: string, on: bool): void {
        const next = Array.from(hidden).filter(other => other !== id)
        if (!on)
            next.push(id)
        edited(Array.from(shown), next)
    }

    Repeater {
        model: list.items

        delegate: Rectangle {
            id: row
            required property var modelData
            readonly property int at: list.shown.indexOf(modelData.id)
            readonly property bool on: list.hidden.indexOf(modelData.id) === -1
            property bool dragging: false
            property real dragY: 0

            y: dragging ? dragY : at * list.step
            z: dragging ? 2 : 0
            width: list.width
            height: list.rowHeight
            radius: 10
            color: area.containsMouse || dragging ? list.theme.colors.controlHover : list.theme.colors.control
            border.width: 1
            border.color: dragging || activeFocus ? list.theme.colors.accent : list.theme.colors.controlBorder

            activeFocusOnTab: true
            Accessible.role: Accessible.ListItem
            Accessible.name: modelData.label
            Keys.onUpPressed: { list.move(modelData.id, at - 1); list.commit() }
            Keys.onDownPressed: { list.move(modelData.id, at + 1); list.commit() }
            Keys.onSpacePressed: list.setOn(modelData.id, !on)

            Behavior on y { enabled: !row.dragging; NumberAnimation { duration: ControlBus.ms(180); easing.type: Easing.OutCubic } }

            MouseArea {
                id: area
                property real start
                anchors.fill: parent
                hoverEnabled: true
                preventStealing: true
                cursorShape: row.dragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                onPressed: mouse => start = mouse.y
                onPositionChanged: mouse => {
                    if (!pressed || (!row.dragging && Math.abs(mouse.y - start) < 6))
                        return
                    const y = mapToItem(list, 0, mouse.y).y - start
                    row.dragY = Math.max(0, Math.min(list.height - row.height, y))
                    row.dragging = true
                    list.move(row.modelData.id, Math.round(row.dragY / list.step))
                }
                onReleased: {
                    row.dragging = false
                    list.commit()
                }
                onCanceled: {
                    row.dragging = false
                    list.draft = null
                }
            }

            SbGlyph { x: 10; anchors.verticalCenter: parent.verticalCenter; theme: list.theme; text: "drag_indicator"; font.pixelSize: 16; color: list.theme.colors.textSecondary }
            SbGlyph { x: 36; anchors.verticalCenter: parent.verticalCenter; theme: list.theme; text: row.modelData.glyph; font.pixelSize: 18; color: row.on ? list.theme.colors.accent : list.theme.colors.textSecondary }
            Text {
                x: 66
                width: parent.width - 130
                anchors.verticalCenter: parent.verticalCenter
                text: row.modelData.label
                elide: Text.ElideRight
                color: row.on ? list.theme.colors.text : list.theme.colors.textSecondary
                font.family: list.theme.popup.font.family
                font.pixelSize: 13
            }
            SbPillSwitch {
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                theme: list.theme
                checked: row.on
                onToggled: {
                    list.setOn(row.modelData.id, checked)
                    checked = Qt.binding(() => row.on)
                }
            }
        }
    }
}
