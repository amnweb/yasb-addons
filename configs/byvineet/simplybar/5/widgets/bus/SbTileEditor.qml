pragma ComponentBehavior: Bound
import QtQuick
import Yasb.Themes

// Quick tile picker: the tiles in the panel on top, in panel order, and the
// rest below. Drag to reorder, or drag across to add and remove.
Item {
    id: editor

    required property Theme theme
    required property var tiles    // [{ id, label, glyph }], every tile there is
    required property var active   // ids shown in the panel, in order
    signal edited(var next)

    property int fixedColumns: 0
    property int cellHeight: 78
    property var locked: []        // ids that cannot be removed
    property int limit: 0          // most that can be in use, 0 for any
    property string activeTitle: qsTr("In Control Center · drag to reorder")
    property string hiddenTitle: qsTr("More · click to add")
    readonly property bool list: fixedColumns === 1
    readonly property bool full: limit > 0 && shown.length >= limit

    // Where each tile sits, row by row
    function pack(ids: var): var {
        const spots = {}
        ids.forEach((id, i) => spots[id] = { column: i % columns, row: Math.floor(i / columns) })
        return { spots: spots, rows: rows(ids.length) }
    }
    readonly property var shownPack: pack(shown)

    readonly property int gap: 8
    readonly property int columns: fixedColumns || Math.max(3, Math.floor((width + gap) / 108))
    readonly property real cellWidth: (width - gap * (columns - 1)) / columns

    // The order while a tile is being dragged, so nothing is saved until release
    property var draft: null
    readonly property var shown: draft ?? Array.from(active ?? []).filter(id => tiles.some(t => t.id === id))
    readonly property var hidden: tiles.map(t => t.id).filter(id => !shown.includes(id))

    function rows(count: int): int { return Math.max(1, Math.ceil(count / columns)) }
    readonly property real shownTop: 24
    readonly property real splitAt: shownTop + shownPack.rows * (cellHeight + gap)
    readonly property real hiddenTop: splitAt + 28
    // No unused tiles means no empty area; it opens again while one is dragged out
    implicitHeight: hidden.length ? hiddenTop + rows(hidden.length) * (cellHeight + gap) - gap : splitAt - gap

    function add(id: string): void {
        if (!shown.includes(id) && !full)
            edited(shown.concat([id]))
    }
    function remove(id: string): void {
        if (locked.includes(id))
            return
        edited(shown.filter(other => other !== id))
    }
    function move(id: string, by: int): void {
        const list = shown.slice()
        const from = list.indexOf(id)
        const to = from + by
        if (from < 0 || to < 0 || to >= list.length)
            return
        list.splice(from, 1)
        list.splice(to, 0, id)
        edited(list)
    }
    // Where the tile under the pointer would land
    function preview(id: string, centerX: real, centerY: real): void {
        const list = shown.filter(other => other !== id)
        const inside = centerY < splitAt + 14
        if (inside ? (shown.includes(id) || !full) : locked.includes(id)) {
            if (inside) {
                const spots = pack(list).spots
                const row = Math.max(0, Math.floor((centerY - shownTop) / (cellHeight + gap)))
                const at = list.findIndex(other => {
                    const p = spots[other]
                    const middle = p.column * (cellWidth + gap) + cellWidth / 2
                    return p.row > row || (p.row === row && (columns === 1 ? centerY < shownTop + row * (cellHeight + gap) + cellHeight / 2 + 1 : middle > centerX))
                })
                list.splice(at < 0 ? list.length : at, 0, id)
            }
        } else {
            return
        }
        if (list.join() !== shown.join())
            draft = list
    }
    function drop(): void {
        if (draft === null)
            return
        const next = draft
        edited(next)
        draft = null
    }

    component Caption: Text {
        color: editor.theme.colors.textSecondary
        font.family: editor.theme.popup.font.family
        font.pixelSize: 12
        font.weight: Font.DemiBold
    }

    Caption { text: editor.activeTitle }
    Caption { y: editor.splitAt + 4; visible: editor.hidden.length > 0; text: editor.hiddenTitle }

    Repeater {
        model: editor.tiles

        delegate: Rectangle {
            id: tile
            required property var modelData
            readonly property int at: editor.shown.indexOf(modelData.id)
            readonly property bool on: at >= 0
            readonly property int slot: on ? at : editor.hidden.indexOf(modelData.id)
            readonly property var spot: on ? editor.shownPack.spots[modelData.id] : null
            readonly property int column: spot ? spot.column : slot % editor.columns
            readonly property int row: spot ? spot.row : Math.floor(slot / editor.columns)
            readonly property real homeX: column * (editor.cellWidth + editor.gap)
            readonly property real homeY: (on ? editor.shownTop : editor.hiddenTop) + row * (editor.cellHeight + editor.gap)
            property bool dragging: false
            property real dragX: 0
            property real dragY: 0

            x: dragging ? dragX : homeX
            y: dragging ? dragY : homeY
            z: dragging ? 2 : 0
            width: editor.cellWidth
            height: editor.cellHeight
            radius: 14
            scale: dragging ? 1.05 : 1
            color: area.containsMouse || dragging ? editor.theme.colors.controlHover : on ? editor.theme.colors.control : "transparent"
            border.width: 1
            border.color: activeFocus || dragging ? editor.theme.colors.accent : editor.theme.colors.controlBorder

            activeFocusOnTab: true
            Accessible.role: Accessible.CheckBox
            Accessible.name: modelData.label
            Accessible.checked: on
            Accessible.onPressAction: on ? editor.remove(modelData.id) : editor.add(modelData.id)
            Keys.onSpacePressed: on ? editor.remove(modelData.id) : editor.add(modelData.id)
            Keys.onLeftPressed: editor.move(modelData.id, -1)
            Keys.onRightPressed: editor.move(modelData.id, 1)

            Behavior on x { enabled: !tile.dragging; NumberAnimation { duration: ControlBus.ms(200); easing.type: Easing.OutCubic } }
            Behavior on y { enabled: !tile.dragging; NumberAnimation { duration: ControlBus.ms(200); easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: ControlBus.ms(120) } }

            SbGlyph {
                x: editor.list ? 14 : (parent.width - width) / 2
                y: editor.list ? (parent.height - height) / 2 : 12
                theme: editor.theme
                text: tile.modelData.glyph
                font.pixelSize: 22
                color: tile.on ? editor.theme.colors.accent : editor.theme.colors.textSecondary
            }
            Text {
                x: editor.list ? 48 : 6
                y: editor.list ? 0 : 40
                width: parent.width - (editor.list ? 84 : 12)
                height: editor.list ? parent.height : 32
                verticalAlignment: editor.list ? Text.AlignVCenter : Text.AlignTop
                text: tile.modelData.label
                textFormat: Text.PlainText
                horizontalAlignment: editor.list ? Text.AlignLeft : Text.AlignHCenter
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
                color: tile.on ? editor.theme.colors.text : editor.theme.colors.textSecondary
                font.family: editor.theme.popup.font.family
                font.pixelSize: 11
            }

            MouseArea {
                id: area
                property point start
                anchors.fill: parent
                hoverEnabled: true
                preventStealing: true
                cursorShape: tile.dragging ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                onPressed: mouse => start = Qt.point(mouse.x, mouse.y)
                onPositionChanged: mouse => {
                    if (!pressed)
                        return
                    if (!tile.dragging && Math.abs(mouse.x - start.x) + Math.abs(mouse.y - start.y) < 8)
                        return
                    const at = mapToItem(editor, mouse.x, mouse.y)
                    tile.dragX = at.x - start.x
                    tile.dragY = at.y - start.y
                    tile.dragging = true
                    editor.preview(tile.modelData.id, tile.dragX + tile.width / 2, tile.dragY + tile.height / 2)
                }
                onReleased: {
                    if (tile.dragging) {
                        tile.dragging = false
                        editor.drop()
                    } else if (!tile.on) {
                        editor.add(tile.modelData.id)
                    }
                }
                onCanceled: {
                    tile.dragging = false
                    editor.draft = null
                }
            }

            // Remove badge
            Rectangle {
                visible: tile.on && !tile.dragging && !editor.locked.includes(tile.modelData.id)
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 4
                width: 20
                height: 20
                radius: 10
                color: removeArea.containsMouse ? editor.theme.colors.critical : editor.theme.colors.controlHover
                SbGlyph { anchors.centerIn: parent; theme: editor.theme; text: "remove"; font.pixelSize: 14; color: editor.theme.colors.text }
                MouseArea {
                    id: removeArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: editor.remove(tile.modelData.id)
                }
            }
        }
    }
}
