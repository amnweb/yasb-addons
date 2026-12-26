pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Yasb.Common
import Yasb
import Yasb.Bar
import "../widgets/FrameWelcome"

// The bar's right-click menu, YASB's own (Bar/BarMenu.qml) with its icons named for Material Symbols, the theme's
// icon font, and a submenu for the theme: its welcome guide, settings and notes of each version.
// The bar's right-click menu. Qt keeps its popup windows inside the screen's work area, under the bar's
// always-on-top window and resizes them while they animate, so the menu sits in a window of its own.
PopupWindow {
    id: barMenu

    required property BarBase bar
    required property point position
    required property rect area

    // At the click, opening away from the bar's edge, and inside the screen
    readonly property real menuX: Math.max(area.x, Math.min(bar.edge === "right" ? position.x - menu.width : position.x,
        area.x + area.width - menu.width))
    readonly property real menuY: Math.max(area.y, Math.min(bar.edge === "bottom" ? position.y - menu.implicitHeight : position.y,
        area.y + area.height - menu.implicitHeight))
    // Room in the window for the theme's submenu, which can't leave it: beside the menu, on the left when the right
    // has no space, where the submenu then opens by itself
    readonly property real subWidth: menu.width
    readonly property bool subLeft: menuX + menu.width + subWidth > area.x + area.width

    flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.NoDropShadowWindowHint
    color: "transparent"
    x: (subLeft ? menuX - subWidth : menuX) + menu.leftInset
    y: menuY + menu.topInset
    width: menu.width + subWidth - menu.leftInset - menu.rightInset
    height: menu.implicitHeight - menu.topInset - menu.bottomInset

    Component.onCompleted: {
        show()
        raise()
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

    component ActionItem: MenuItem {
        id: actionItem

        required property string glyph
        property int iconSize: 14
        leftPadding: mirrored ? 12 : Math.max(34, iconSize + 18)
        rightPadding: mirrored ? Math.max(34, iconSize + 18) : 12

        Text {
            x: actionItem.mirrored ? actionItem.width - width - 10 : 10
            anchors.verticalCenter: parent.verticalCenter
            text: actionItem.glyph
            font.family: barMenu.bar.theme.bar.iconFont.family
            font.weight: barMenu.bar.theme.bar.iconFont.weight
            font.variableAxes: barMenu.bar.theme.bar.iconFont.variableAxes
            font.pixelSize: actionItem.iconSize
            color: actionItem.palette.text
            Accessible.ignored: true
        }
    }

    Menu {
        id: menu

        font: barMenu.bar.theme.menu.font
        palette.text: barMenu.bar.theme.colors.text
        topInset: 0
        leftInset: 0
        rightInset: 0
        bottomInset: 0

        background: Rectangle {
            implicitWidth: 200
            radius: barMenu.bar.theme.menu.radius
            color: barMenu.bar.theme.menu.background
            border.color: barMenu.bar.theme.menu.border
        }

        popupType: Popup.Item
        // Fades in when it opens, in place of the style's growing from a third of its height
        enter: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: barMenu.bar.theme.menu.openDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.2, 0, 0, 1, 1, 1] }
        }
        x: (barMenu.subLeft ? barMenu.subWidth : 0) - leftInset
        y: -topInset
        onClosed: barMenu.close()
        // Only the theme's submenu takes this, for its entry's icon
        delegate: ActionItem {
            glyph: "palette"
        }

        ActionItem {
            glyph: "monitoring"
            text: "Task Manager"
            onTriggered: taskManager.start()
        }

        ActionItem {
            glyph: "screenshot_region"
            text: "Take Screenshot"
            onTriggered: barMenu.bar.context.screenshot()
        }

        MenuSeparator {}

        // The theme's own entries
        Menu {
            title: "yasbelestia"
            font: menu.font
            palette.text: menu.palette.text
            topInset: 0
            leftInset: 0
            rightInset: 0
            bottomInset: 0
            popupType: Popup.Item
            background: Rectangle {
                implicitWidth: 200
                radius: barMenu.bar.theme.menu.radius
                color: barMenu.bar.theme.menu.background
                border.color: barMenu.bar.theme.menu.border
            }
            enter: Transition {
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: barMenu.bar.theme.menu.openDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.2, 0, 0, 1, 1, 1] }
            }

            ActionItem {
                glyph: "waving_hand"
                text: "Welcome Guide"
                onTriggered: Welcome.openRequested("guide")
            }

            ActionItem {
                glyph: "settings"
                text: "Theme Settings"
                onTriggered: Welcome.openRequested("settings")
            }

            ActionItem {
                glyph: "new_releases"
                text: "What's New"
                onTriggered: Welcome.openRequested("changes")
            }
        }

        MenuSeparator {}

        ActionItem {
            glyph: barMenu.bar.context.autoHide ? "keep" : "keep_off"
            text: barMenu.bar.context.autoHide ? "Disable Auto Hide" : "Enable Auto Hide"
            onTriggered: barMenu.bar.context.autoHide = !barMenu.bar.context.autoHide
        }

        ActionItem {
            glyph: "refresh"
            text: "Reload Bar"
            onTriggered: barMenu.bar.context.reload()
        }

        ActionItem {
            glyph: "close"
            text: "Exit"
            onTriggered: barMenu.bar.context.exit()
        }
    }
}
