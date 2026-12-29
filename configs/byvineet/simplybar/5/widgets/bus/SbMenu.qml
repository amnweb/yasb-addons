pragma ComponentBehavior: Bound
import QtQuick
import Yasb.Themes

// A menu of [{ value, label, icon, danger, checked }] that unfolds from a button.
// Deliberately not a Popup: this item covers the window, and the surface is
// placed once before it is drawn, so nothing moves it afterwards.
Item {
    id: menu

    required property Theme theme
    property var actions: []
    property Item opener: null
    property bool alignLeft: false
    property int menuWidth: 196
    property int maxHeight: 300
    signal picked(string value)

    property bool shown: false
    property bool upward: false
    property real reveal: 0
    property int current: -1
    property real menuX: 0
    property real anchorTop: 0
    property real anchorBottom: 0

    readonly property int rowHeight: 36
    readonly property real fullHeight: Math.min(maxHeight, actions.length * rowHeight + 12)
    readonly property real shownHeight: fullHeight * (0.6 + 0.4 * reveal)
    readonly property bool openerShown: opener !== null && opener.visible

    visible: false
    z: 10000

    function openFrom(item: Item): void {
        if (shown) {
            close()
            return
        }
        let host = item
        while (host.parent)
            host = host.parent
        opener = item
        parent = host
        width = Qt.binding(() => host.width)
        height = Qt.binding(() => host.height)

        const at = item.mapToItem(host, 0, 0)
        const left = alignLeft ? at.x : at.x + item.width - menuWidth
        menuX = Math.round(Math.max(8, Math.min(left, host.width - menuWidth - 8)))
        anchorTop = Math.round(at.y - 6)
        anchorBottom = Math.round(at.y + item.height + 6)
        upward = anchorBottom + fullHeight > host.height - 8 && anchorTop - fullHeight >= 8

        current = -1
        list.contentY = 0
        closing.stop()
        shown = true
        visible = true
        opening.restart()
        forceActiveFocus()
    }

    function close(): void {
        if (!shown)
            return
        shown = false
        opening.stop()
        closing.restart()
    }

    function activate(index: int): void {
        if (index < 0 || index >= actions.length)
            return
        const value = actions[index].value
        close()
        picked(value)
    }

    function step(by: int): void {
        current = (current < 0 ? (by > 0 ? 0 : actions.length - 1) : (current + by + actions.length) % actions.length)
        const top = current * rowHeight
        list.contentY = Math.max(top + rowHeight - list.height, Math.min(list.contentY, top))
    }

    onOpenerShownChanged: if (!openerShown) close()

    Keys.onEscapePressed: close()
    Keys.onUpPressed: step(-1)
    Keys.onDownPressed: step(1)
    Keys.onReturnPressed: activate(current)

    NumberAnimation { id: opening; target: menu; property: "reveal"; from: 0; to: 1; duration: ControlBus.ms(220); easing.type: Easing.OutQuint }
    SequentialAnimation {
        id: closing
        NumberAnimation { target: menu; property: "reveal"; to: 0; duration: ControlBus.ms(120); easing.type: Easing.InCubic }
        PropertyAction { target: menu; property: "visible"; value: false }
    }

    // A press anywhere else closes the menu
    MouseArea {
        anchors.fill: parent
        enabled: menu.shown
        acceptedButtons: Qt.AllButtons
        onPressed: menu.close()
        onWheel: wheel => {
            wheel.accepted = true
            menu.close()
        }
    }

    Rectangle {
        x: menu.menuX
        y: menu.upward ? menu.anchorTop - height : menu.anchorBottom
        width: menu.menuWidth
        height: menu.shownHeight
        opacity: Math.min(1, menu.reveal * 2)
        radius: 14
        color: Qt.tint(menu.theme.colors.background, menu.theme.colors.card)
        border.width: 1
        border.color: menu.theme.colors.border

        // Swallows presses on the padding so they don't close the menu
        MouseArea { anchors.fill: parent }

        Flickable {
            id: list
            x: 6
            y: 6
            width: parent.width - 12
            height: parent.height - 12
            clip: true
            enabled: menu.shown
            contentHeight: menu.actions.length * menu.rowHeight
            boundsBehavior: Flickable.StopAtBounds
            interactive: menu.actions.length * menu.rowHeight + 12 > menu.maxHeight

            // One highlight that glides between rows
            Rectangle {
                id: highlight
                y: Math.max(0, menu.current) * menu.rowHeight
                width: list.width
                height: menu.rowHeight
                radius: 9
                color: menu.theme.colors.hover
                opacity: menu.current >= 0 ? 1 : 0
                Behavior on y {
                    enabled: highlight.opacity > 0
                    NumberAnimation { duration: ControlBus.ms(160); easing.type: Easing.OutCubic }
                }
                Behavior on opacity { NumberAnimation { duration: ControlBus.ms(100) } }
            }

            Repeater {
                model: menu.actions

                delegate: Item {
                    id: entry
                    required property var modelData
                    required property int index
                    readonly property color ink: modelData.danger ? menu.theme.colors.critical : menu.theme.colors.text

                    y: index * menu.rowHeight
                    width: list.width
                    height: menu.rowHeight
                    Accessible.role: Accessible.MenuItem
                    Accessible.name: modelData.label
                    Accessible.checked: modelData.checked === true
                    Accessible.onPressAction: menu.activate(index)

                    SbGlyph {
                        x: 10
                        anchors.verticalCenter: parent.verticalCenter
                        theme: menu.theme
                        text: entry.modelData.icon
                        color: entry.modelData.checked ? menu.theme.colors.accent : entry.ink
                        font.pixelSize: 16
                    }
                    Text {
                        x: 36
                        width: parent.width - 36 - (entry.modelData.checked ? 32 : 10)
                        anchors.verticalCenter: parent.verticalCenter
                        text: entry.modelData.label
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: entry.ink
                        font.family: menu.theme.popup.font.family
                        font.pixelSize: ControlBus.fs(12)
                        font.weight: entry.modelData.checked ? Font.DemiBold : Font.Normal
                    }
                    SbGlyph {
                        visible: entry.modelData.checked === true
                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        theme: menu.theme
                        text: "check"
                        color: menu.theme.colors.accent
                        font.pixelSize: 16
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: menu.current = entry.index
                        onExited: if (menu.current === entry.index) menu.current = -1
                        onClicked: menu.activate(entry.index)
                    }
                }
            }
        }
    }
}
