pragma ComponentBehavior: Bound

import QtQuick

Item {
    id: handlers

    signal menuRequested(point position)

    property TextInput input
    property TextEdit edit
    anchors.fill: parent

    HoverHandler { id: textHover }

    // Grab a click on the selection before the text control can clear it.
    TapHandler {
        acceptedButtons: Qt.LeftButton
        gesturePolicy: TapHandler.ReleaseWithinBounds
        enabled: pressed || (textHover.hovered && handlers.hitSelection(textHover.point.position))
        onTapped: eventPoint => {
            const p = eventPoint.position
            const start = eventPoint.pressPosition
            if (Math.hypot(p.x - start.x, p.y - start.y) < Application.styleHints.startDragDistance)
                handlers.menuRequested(p)
        }
    }

    TapHandler {
        acceptedButtons: Qt.RightButton
        onPressedChanged: {
            if (pressed && Application.styleHints.contextMenuTrigger === Qt.ContextMenuTrigger.Press)
                handlers.menuRequested(point.position)
        }
        onTapped: eventPoint => {
            if (Application.styleHints.contextMenuTrigger === Qt.ContextMenuTrigger.Release)
                handlers.menuRequested(eventPoint.position)
        }
    }

    function hitSelection(p: point): bool {
        const start = input ? input.selectionStart : edit.selectionStart
        const end = input ? input.selectionEnd : edit.selectionEnd
        if (start === end)
            return false
        const pos = input ? input.positionAt(p.x, p.y, TextInput.CursorOnCharacter)
            : edit.positionAt(p.x, p.y)
        if (input || (pos !== start && pos !== end))
            return pos >= start && pos < end

        // TextEdit returns the nearest caret, even over the last selected glyph.
        const boundary = edit.positionToRectangle(pos)
        const inside = edit.positionToRectangle(pos === start ? pos + 1 : pos - 1)
        if (boundary.y !== inside.y || boundary.x === inside.x)
            return pos === start
        return p.y >= boundary.y && p.y < boundary.y + boundary.height
            && p.x >= Math.min(inside.x, boundary.x) && p.x < Math.max(inside.x, boundary.x)
    }
}
