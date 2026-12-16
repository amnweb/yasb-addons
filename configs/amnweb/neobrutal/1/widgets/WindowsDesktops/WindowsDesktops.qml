pragma ComponentBehavior: Bound

// A copy of YASB's WindowsDesktops widget with a neo-brutalist popup. Delete this folder to get YASB's own back.

import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../BrutKit"
import "../BrutMenu"
import "../BrutSkin"

Item {
    id: windowsDesktops

    component Settings: QtObject {
        required property Theme theme

        // Button text can be {name} or {index}
        property string label: "{name}"
        property string activeLabel: "{name}"
        // For desktops other than the active one that have windows open, empty to use label
        property string populatedLabel: ""
        // What each mouse button does on a desktop's button. Actions: activate_workspace, toggle_context_menu,
        // move_window_here, delete_workspace, create_desktop, switch_desktop N, move_window_to N,
        // delete_desktop or delete_desktop N, rename_desktop or rename_desktop N, next_desktop, prev_desktop and do_nothing.
        // Without N, delete_desktop deletes the current desktop, and rename_desktop renames the clicked one, or the
        // current one from a hotkey
        property string leftClick: "activate_workspace"
        property string middleClick: "do_nothing"
        property string rightClick: "toggle_context_menu"
        // Scroll over the widget to switch desktops: down for the next one, up for the previous one
        property bool scrollSwitching: true
        property bool reverseScroll: false
        // The popup that renames a desktop
        property int popupWidth: 304
        // Global hotkeys, with the actions that need no button. Set to [] for none
        property var hotkeys: []
        // Example below, with the default hotkeys for switching and moving windows.
        // property var hotkeys: [
        //     { hotkey: "alt+1", action: "switch_desktop 1" },
        //     { hotkey: "alt+2", action: "switch_desktop 2" },
        //     { hotkey: "alt+3", action: "switch_desktop 3" },
        //     { hotkey: "alt+4", action: "switch_desktop 4" },
        //     { hotkey: "alt+5", action: "switch_desktop 5" },
        //     { hotkey: "alt+6", action: "switch_desktop 6" },
        //     { hotkey: "alt+7", action: "switch_desktop 7" },
        //     { hotkey: "alt+8", action: "switch_desktop 8" },
        //     { hotkey: "alt+9", action: "switch_desktop 9" },
        //     { hotkey: "alt+shift+1", action: "move_window_to 1" },
        //     { hotkey: "alt+shift+2", action: "move_window_to 2" },
        //     { hotkey: "alt+shift+3", action: "move_window_to 3" },
        //     { hotkey: "alt+shift+4", action: "move_window_to 4" },
        //     { hotkey: "alt+shift+5", action: "move_window_to 5" },
        //     { hotkey: "alt+shift+6", action: "move_window_to 6" },
        //     { hotkey: "alt+shift+7", action: "move_window_to 7" },
        //     { hotkey: "alt+shift+8", action: "move_window_to 8" },
        //     { hotkey: "alt+shift+9", action: "move_window_to 9" },
        //     { hotkey: "alt+pagedown", action: "next_desktop" },
        //     { hotkey: "alt+pageup", action: "prev_desktop" },
        //     { hotkey: "alt+shift+n", action: "create_desktop" },
        //     { hotkey: "alt+shift+d", action: "delete_desktop" },
        //     { hotkey: "alt+shift+r", action: "rename_desktop" }
        // ]
        // active, cursor or primary: which screen's widget runs a hotkey when several bars have one
        property string hotkeyScreen: "active"
        property int spacing: 7
        // The side of a desktop's square, and its colors: the desktop in use, one with windows, an empty one
        property int squareSize: 20
        property color inkColor: theme.bar.border
        property color activeColor: Skin.current.slab
        property color populatedColor: Skin.current.yellow
        property color emptyColor: theme.colors.card
        property int buttonPadding: 8
        // Text on the bar takes the theme's colour, and labels the bar's font; parts set in font replace the bar's
        property color textColor: theme.colors.text
        property font font
        // The popup: the theme's, unless set here
        property color popupColor: theme.popup.background
        property color popupBorderColor: theme.popup.border
        property color popupTextColor: theme.colors.text
        property real popupRadius: theme.popup.radius
        property real popupGap: theme.popup.gap
        // Text in the popup: the theme's font family, in this widget's sizes
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 13
        property font popupSmallFont
        popupSmallFont.family: theme.popup.font.family
        popupSmallFont.pixelSize: 12
        property int popupOpenDuration: theme.popup.openDuration
        property int popupCloseDuration: theme.popup.closeDuration
        property color popupDividerColor: theme.colors.divider
        property font popupTitleFont
        popupTitleFont.family: theme.popup.font.family
        popupTitleFont.pixelSize: 16
        popupTitleFont.weight: 600
        // The right-click menu: its width, and a look that is the theme's unless set here
        property int menuWidth: 310
        property color menuColor: theme.menu.background
        property color menuBorderColor: theme.menu.border
        property color menuTextColor: theme.colors.text
        property real menuRadius: theme.menu.radius
        property font menuFont: theme.menu.font
        // Milliseconds the right-click menu takes to fade in
        property int menuOpenDuration: theme.menu.openDuration
        // The icons in the text fields' right-click menu
        property int menuIconSize: 16
        // Glyphs in the right-click menu take the theme's icon font, each part unless the widget file sets it
        property font menuIconFont
        menuIconFont.family: theme.bar.iconFont.family
        menuIconFont.weight: theme.bar.iconFont.weight
        menuIconFont.variableAxes: theme.bar.iconFont.variableAxes
        // The background of the active desktop's button and of a hovered one, and how strongly desktops without windows
        // are dimmed
        property color activeBackground: theme.colors.selected
        property color hoverColor: theme.colors.hover
        property real emptyOpacity: 0.5
        property color popupSecondaryTextColor: theme.colors.textSecondary
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: windowsDesktops.theme
    }

    readonly property bool dark: theme.dark
    readonly property string edge: bar.edge

    readonly property alias service: virtualDesktops
    property real scrolled: 0
    // Held so the garbage collector doesn't destroy the open menu
    property Window openedMenu: null

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    function labelFor(desktop: var): string {
        const format = desktop.number === virtualDesktops.current ? settings.activeLabel
            : desktop.populated && settings.populatedLabel !== "" ? settings.populatedLabel : settings.label
        return format.replace(/\{index\}/g, desktop.number).replace(/\{name\}/g, desktop.name || desktop.number)
    }

    // Runs an action for the button of desktop number, or for no button when number is 0
    function run(action: string, number: int) {
        const [name, argument] = action.trim().split(/\s+/)
        const target = argument ? parseInt(argument) : number
        switch (name) {
        case "activate_workspace":
        case "switch_desktop":
            virtualDesktops.switchTo(target)
            break
        case "move_window_here":
        case "move_window_to":
            virtualDesktops.moveFrontWindowTo(target)
            break
        case "delete_workspace":
            virtualDesktops.remove(number)
            break
        case "delete_desktop":
            virtualDesktops.remove(argument ? target : 0)
            break
        case "create_desktop":
            virtualDesktops.create()
            break
        case "rename_desktop":
            openRename(argument ? target : number || virtualDesktops.current)
            break
        case "toggle_context_menu":
            openMenu(number)
            break
        case "next_desktop":
            virtualDesktops.step(1)
            break
        case "prev_desktop":
            virtualDesktops.step(-1)
            break
        case "do_nothing":
        case undefined:
        case "":
            break
        default:
            console.warn(`Windows desktops: unknown action "${action}"`)
        }
    }

    function openMenu(number: int) {
        // Before the menu takes focus from the window its entries act on
        virtualDesktops.readForeground()
        openedMenu?.close()
        const index = virtualDesktops.desktops.findIndex(desktop => desktop.number === (number || virtualDesktops.current))
        const button = desktopButtons.itemAt(index) ?? windowsDesktops
        const start = button.mapToGlobal(0, 0)
        const screen = windowsDesktops.Screen
        openedMenu = menuWindow.createObject(null, {
            number: number,
            anchor: Qt.rect(start.x, start.y, button.width, button.height),
            area: Qt.rect(screen.virtualX, screen.virtualY, screen.width, screen.desktopAvailableHeight)
        })
    }

    function openRename(number: int) {
        const desktop = virtualDesktops.desktops.find(item => item.number === number)
        if (!desktop)
            return
        renamePopup.number = number
        nameField.text = desktop.name || `Desktop ${number}`
        placePopup()
        renamePopup.open()
        nameField.forceActiveFocus()
        nameField.selectAll()
    }

    function placePopup() {
        renamePopup.place(windowsDesktops, edge, settings.popupGap, "center")
    }

    function chooseWallpaper(number: int) {
        wallpaperDialog.number = number
        wallpaperDialog.open()
    }

    VirtualDesktops {
        id: virtualDesktops
    }

    Instantiator {
        model: windowsDesktops.settings.hotkeys

        delegate: Hotkey {
            required property var modelData

            keys: modelData.hotkey ?? ""
            screen: windowsDesktops.settings.hotkeyScreen
            onActivated: windowsDesktops.run(modelData.action ?? "", 0)
        }
    }

    WheelHandler {
        enabled: windowsDesktops.settings.scrollSwitching
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            windowsDesktops.scrolled += event.angleDelta.y
            if (Math.abs(windowsDesktops.scrolled) < 120)
                return
            const up = windowsDesktops.scrolled > 0
            windowsDesktops.scrolled = 0
            virtualDesktops.step(up !== windowsDesktops.settings.reverseScroll ? -1 : 1)
        }
    }

    Row {
        id: row

        spacing: windowsDesktops.settings.spacing

        Repeater {
            id: desktopButtons

            model: virtualDesktops.desktops

            delegate: Item {
                id: button

                required property var modelData
                readonly property bool active: modelData.number === virtualDesktops.current
                readonly property string caption: windowsDesktops.labelFor(modelData)

                objectName: `desktop-${modelData.number}`
                width: windowsDesktops.settings.squareSize + 2
                height: Math.max(windowsDesktops.height, windowsDesktops.settings.squareSize + 4)
                Accessible.role: Accessible.Button
                Accessible.name: `Desktop ${modelData.name || modelData.number}`
                Accessible.onPressAction: windowsDesktops.run(windowsDesktops.settings.leftClick, modelData.number)

                Item {
                    y: Math.round((parent.height - height) / 2)
                    width: windowsDesktops.settings.squareSize
                    height: width

                    Rectangle {
                        x: 2
                        y: 2
                        width: parent.width
                        height: parent.height
                        radius: 6
                        color: windowsDesktops.settings.inkColor
                    }

                    Rectangle {
                        // Sinks into its shadow while pressed, and stays down on the desktop in use
                        x: area.pressed || button.active ? 1 : 0
                        y: x
                        width: parent.width
                        height: parent.height
                        radius: 6
                        color: button.active ? windowsDesktops.settings.activeColor
                            : area.containsMouse ? windowsDesktops.look.highlight
                            : button.modelData.populated ? windowsDesktops.settings.populatedColor
                            : windowsDesktops.settings.emptyColor
                        border.width: 2
                        border.color: windowsDesktops.settings.inkColor
                    }
                }

                MouseArea {
                    id: area

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                    onClicked: mouse => windowsDesktops.run(mouse.button === Qt.LeftButton ? windowsDesktops.settings.leftClick
                        : mouse.button === Qt.MiddleButton ? windowsDesktops.settings.middleClick : windowsDesktops.settings.rightClick,
                        button.modelData.number)
                }
            }
        }
    }

    FileDialog {
        id: wallpaperDialog

        // 0 for every desktop
        property int number: 0

        title: qsTr("Select wallpaper image")
        nameFilters: [qsTr("Images (*.png *.jpg *.jpeg *.bmp *.gif)")]
        onAccepted: {
            if (number)
                virtualDesktops.setWallpaper(number, selectedFile)
            else
                virtualDesktops.setWallpaperAll(selectedFile)
        }
    }

    // The menu sits in a window of its own: Qt keeps popup windows inside the work area and under the bar's
    // always-on-top window. The window leaves room for the submenu to open inside it, beside the menu
    Component {
        id: menuWindow

        Window {
            id: menuHost

            required property int number
            required property rect anchor
            required property rect area
            // Room beside the menu for the window submenu, which only exists when a window was in front
            readonly property bool withSubmenu: virtualDesktops.hasWindow
            readonly property int gap: 6
            readonly property int menuX: {
                const wanted = windowsDesktops.edge === "left" ? anchor.x + anchor.width + gap
                    : windowsDesktops.edge === "right" ? anchor.x - menu.width - gap : anchor.x + (anchor.width - menu.width) / 2
                return Math.round(Math.max(area.x, Math.min(wanted, area.x + area.width - menu.width)))
            }
            readonly property int menuY: {
                const wanted = windowsDesktops.edge === "bottom" ? anchor.y - menu.implicitHeight - gap
                    : windowsDesktops.edge === "top" ? anchor.y + anchor.height + gap : anchor.y
                return Math.round(Math.max(area.y, Math.min(wanted, area.y + area.height - menu.implicitHeight)))
            }

            flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.NoDropShadowWindowHint
            color: "transparent"
            // Keep the submenu's room on screen without shifting the main menu away from the button.
            x: Math.min(menuX, Math.max(area.x, area.x + area.width - width))
            y: Math.min(menuY, Math.max(area.y, area.y + area.height - height))
            width: menu.width + (withSubmenu ? moveMenu.width : 0)
            height: menu.implicitHeight + (withSubmenu ? moveMenu.implicitHeight : 0)

            // Entries that don't apply are taken out, not hidden: Menu still lays out a hidden entry
            Component.onCompleted: {
                if (virtualDesktops.desktops.length < 2)
                    menu.removeItem(deleteItem)
                if (!virtualDesktops.hasWindow) {
                    for (const item of [windowSeparator, moveHereItem, windowPinItem, appPinItem])
                        menu.removeItem(item)
                    menu.removeMenu(moveMenu)
                }
                if (!virtualDesktops.wallpaperSupported) {
                    for (const item of [wallpaperSeparator, wallpaperItem, wallpaperAllItem])
                        menu.removeItem(item)
                }
                // Measured before the window shows, so it doesn't open at the old size and then shrink
                (menu.contentItem as ListView)?.forceLayout()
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

            component ActionItem: BrutMenuItem {
                look: windowsDesktops.look
            }

            component BarLikeMenu: BrutMenu {
                look: windowsDesktops.look
                implicitWidth: windowsDesktops.settings.menuWidth
            }

            BarLikeMenu {
                id: menu

                x: menuHost.menuX - menuHost.x
                y: menuHost.menuY - menuHost.y
                popupType: Popup.Item
                onClosed: menuHost.close()

                delegate: ActionItem {
                    glyph: subMenu ? "\ue7c2" : ""
                }

                ActionItem {
                    glyph: "\ue70f"
                    text: qsTr("Rename")
                    onTriggered: windowsDesktops.openRename(menuHost.number)
                }

                ActionItem {
                    id: deleteItem

                    glyph: "\ue74d"
                    text: qsTr("Delete")
                    onTriggered: virtualDesktops.remove(menuHost.number)
                }

                BrutSeparator { look: windowsDesktops.look }

                ActionItem {
                    glyph: "\ue710"
                    text: qsTr("Create new desktop")
                    onTriggered: virtualDesktops.create()
                }

                BrutSeparator {
                    look: windowsDesktops.look
                    id: windowSeparator
                }

                ActionItem {
                    id: moveHereItem

                    glyph: "\ue7c2"
                    text: qsTr("Move window here")
                    onTriggered: virtualDesktops.moveWindowTo(menuHost.number)
                }

                BarLikeMenu {
                    id: moveMenu

                    title: qsTr("Move window to")
                    popupType: Popup.Item

                    Instantiator {
                        model: virtualDesktops.desktops

                        delegate: BrutMenuItem {
                            look: windowsDesktops.look

                            required property var modelData

                            text: modelData.name || qsTr("Desktop %1").arg(modelData.number)
                            onTriggered: virtualDesktops.moveWindowTo(modelData.number)
                        }

                        onObjectAdded: (index, object) => moveMenu.insertItem(index, object)
                        onObjectRemoved: (index, object) => moveMenu.removeItem(object)
                    }
                }

                ActionItem {
                    id: windowPinItem

                    glyph: virtualDesktops.windowPinned ? "\ue77a" : "\ue718"
                    text: virtualDesktops.windowPinned ? qsTr("Unpin window from all desktops") : qsTr("Pin window to all desktops")
                    onTriggered: virtualDesktops.toggleWindowPin()
                }

                ActionItem {
                    id: appPinItem

                    glyph: virtualDesktops.appPinned ? "\ue77a" : "\ue718"
                    text: virtualDesktops.appPinned ? qsTr("Unpin app from all desktops") : qsTr("Pin app to all desktops")
                    onTriggered: virtualDesktops.toggleAppPin()
                }

                BrutSeparator {
                    look: windowsDesktops.look
                    id: wallpaperSeparator
                }

                ActionItem {
                    id: wallpaperItem

                    glyph: "\ue8b9"
                    text: qsTr("Set wallpaper on this desktop")
                    onTriggered: windowsDesktops.chooseWallpaper(menuHost.number)
                }

                ActionItem {
                    id: wallpaperAllItem

                    glyph: "\ue8b9"
                    text: qsTr("Set wallpaper on all desktops")
                    onTriggered: windowsDesktops.chooseWallpaper(0)
                }
            }
        }
    }

    readonly property Look look: Look {
        theme: windowsDesktops.theme
    }

    BackdropPopup {
        id: renamePopup
        objectName: "rename"

        property int number: 0
        property real reveal: 0

        function save() {
            virtualDesktops.rename(number, nameField.text)
            close()
        }

        title: qsTr("Rename desktop")
        width: windowsDesktops.settings.popupWidth + windowsDesktops.look.shadow
        height: card.implicitHeight + windowsDesktops.look.shadow
        anchor: windowsDesktops
        font: windowsDesktops.settings.popupFont
        theme: windowsDesktops.theme
        backdropItem: surface
        enter: NumberAnimation { target: renamePopup; property: "reveal"; to: 1; duration: windowsDesktops.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: renamePopup; property: "reveal"; to: 0; duration: windowsDesktops.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onVisibleChanged: { if (!visible) reveal = 0 }

        Item {
            id: surface

            anchors.fill: parent
            opacity: renamePopup.reveal
            transform: Translate { y: (1 - renamePopup.reveal) * -10 }

            Card {
                id: card

                look: windowsDesktops.look
                width: windowsDesktops.settings.popupWidth
                spacing: 12

                Text {
                    text: qsTr("Rename desktop")
                    font: windowsDesktops.look.titleFont
                    color: windowsDesktops.look.text
                }

                BrutFieldMenu {
                    id: fieldMenu

                    look: windowsDesktops.look
                }

                BrutField {
                    id: nameField

                    look: windowsDesktops.look
                    width: parent.width - 3
                    // Qt's own text menu is replaced by fieldMenu, which the right button opens
                    ContextMenu.menu: null

                    // A right-click opens the menu at the mouse cursor, on press or release as Windows sets it
                    TapHandler {
                        acceptedButtons: Qt.RightButton
                        onPressedChanged: {
                            if (pressed === (Application.styleHints.contextMenuTrigger === Qt.ContextMenuTrigger.Press))
                                fieldMenu.popup(nameField)
                        }
                    }

                    placeholderText: qsTr("Desktop name")
                    onAccepted: renamePopup.save()
                }

                Row {
                    width: parent.width - 3
                    spacing: 10

                    Raised {
                        look: windowsDesktops.look
                        width: (parent.width - 10) / 2
                        label: qsTr("Rename")
                        fill: windowsDesktops.look.yellow
                        onClicked: renamePopup.save()
                    }

                    Raised {
                        look: windowsDesktops.look
                        width: (parent.width - 10) / 2
                        label: qsTr("Cancel")
                        onClicked: renamePopup.close()
                    }
                }
            }
        }
    }
}
