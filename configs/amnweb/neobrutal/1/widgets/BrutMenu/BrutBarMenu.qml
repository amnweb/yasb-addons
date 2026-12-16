pragma ComponentBehavior: Bound

import QtQuick
import Yasb
import Yasb.Bar
import "../BrutKit"

// The bar's right-click menu, with the entries of YASB's own. A layout sets it as its contextMenu.
Window {
    id: barMenu

    required property BarBase bar
    required property point position
    required property rect area

    readonly property Look look: Look {
        theme: barMenu.bar.theme
    }

    // At the click, opening away from the bar's edge, and inside the screen
    readonly property real menuX: Math.max(area.x, Math.min(bar.edge === "right" ? position.x - menu.width : position.x,
        area.x + area.width - menu.width))
    readonly property real menuY: Math.max(area.y, Math.min(bar.edge === "bottom" ? position.y - menu.implicitHeight : position.y,
        area.y + area.height - menu.implicitHeight))

    flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.NoDropShadowWindowHint
    color: "transparent"
    x: menuX
    y: menuY
    width: menu.width
    height: menu.implicitHeight

    Component.onCompleted: {
        show()
        requestActivate()
        menu.open()
    }

    onActiveChanged: {
        if (!active)
            close()
    }

    onVisibleChanged: {
        if (!visible)
            destroy()
    }

    Process {
        id: taskManager

        command: "taskmgr"
    }

    BrutMenu {
        id: menu

        look: barMenu.look
        onClosed: barMenu.close()

        BrutMenuItem {
            look: barMenu.look
            glyph: "\uf120"
            text: "Task Manager"
            onTriggered: taskManager.start()
        }

        BrutMenuItem {
            look: barMenu.look
            glyph: "\ue722"
            text: "Take Screenshot"
            onTriggered: barMenu.bar.context.screenshot()
        }

        BrutSeparator {
            look: barMenu.look
        }

        BrutMenuItem {
            look: barMenu.look
            glyph: barMenu.bar.context.autoHide ? "\ue718" : "\ue77a"
            text: barMenu.bar.context.autoHide ? "Disable Auto Hide" : "Enable Auto Hide"
            onTriggered: barMenu.bar.context.autoHide = !barMenu.bar.context.autoHide
        }

        BrutMenuItem {
            look: barMenu.look
            glyph: "\ue72c"
            text: "Reload Bar"
            onTriggered: barMenu.bar.context.reload()
        }

        BrutMenuItem {
            look: barMenu.look
            glyph: "\ue8bb"
            glyphSize: 11
            text: "Exit"
            onTriggered: barMenu.bar.context.exit()
        }
    }
}
