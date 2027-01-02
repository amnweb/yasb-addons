pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "LiquidStrings.js" as Strings

// The bar's right-click menu, drawn like its panels: Windows' blur behind it and the light that follows the pointer
Item {
    id: root

    required property BarBase bar
    readonly property Theme theme: bar.theme
    property Item target: root
    // Runs once the menu is gone, so what it opens keeps the focus
    property var chosen: null

    function openAt(item: Item) {
        chosen = null
        target = item
        panel.place(item, bar.edge, 6, "left")
        panel.open()
        firstItem.forceActiveFocus(Qt.PopupFocusReason)
    }

    Component.onDestruction: panel.hide()

    Process {
        id: taskManager
        command: "taskmgr"
    }

    component MenuAction: GlassAction {
        id: action
        required property string glyph
        property var run: null
        property bool on: false
        Layout.fillWidth: true
        implicitHeight: 34
        systemReducedMotion: root.bar.reducedMotion
        quiet: true
        opticalCornerRadius: 11
        opticalKind: "bar-menu"
        Accessible.role: Accessible.MenuItem
        Keys.onDownPressed: nextItemInFocusChain(true).forceActiveFocus(Qt.TabFocusReason)
        Keys.onUpPressed: nextItemInFocusChain(false).forceActiveFocus(Qt.BacktabFocusReason)
        Keys.onReturnPressed: click()
        Keys.onEnterPressed: click()
        onClicked: {
            root.chosen = run
            panel.close()
        }
        Accessible.checked: on
        contentItem: Row {
            leftPadding: 4
            spacing: 11
            Symbol {
                width: 18
                anchors.verticalCenter: parent.verticalCenter
                text: action.glyph
                size: 17
                color: root.theme.colors.text
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: action.text
                textFormat: Text.PlainText
                font: root.theme.menu.font
                color: root.theme.colors.text
            }
            Symbol { visible: action.on; anchors.verticalCenter: parent.verticalCenter; text: "\ue5ca"; size: 17; color: root.theme.colors.text }
        }
    }

    component Line: Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: 8
        Layout.rightMargin: 8
        Layout.topMargin: 3
        Layout.bottomMargin: 3
        implicitHeight: 1
        color: root.theme.colors.divider
    }

    BackdropPopup {
        id: panel
        property real reveal: 0
        title: Strings.tr("Bar menu")
        width: Math.max(230, items.implicitWidth + 12)
        height: items.implicitHeight + 12
        anchor: root.target
        theme: root.theme
        font: root.theme.menu.font
        backdropItem: surface
        enter: Move { target: panel; name: "reveal"; to: 1; duration: root.bar.reducedMotion ? 0 : 170; curve: Easing.OutCubic }
        exit: Move { target: panel; name: "reveal"; to: 0; duration: root.bar.reducedMotion ? 0 : 110; curve: Easing.InCubic }
        onVisibleChanged: {
            if (visible)
                return
            reveal = 0
            const run = root.chosen
            root.chosen = null
            if (run)
                Qt.callLater(run)
        }

        Rectangle {
            id: surface
            anchors.fill: parent
            radius: 17
            color: root.theme.popup.background
            border.width: 1
            border.color: root.theme.popup.border
            opacity: panel.reveal
            // Grows from the corner at the pointer
            scale: root.bar.reducedMotion ? 1 : 0.94 + panel.reveal * 0.06
            transformOrigin: root.bar.edge === "bottom" ? Item.BottomLeft : Item.TopLeft
            PopupLight { systemReducedMotion: root.bar.reducedMotion }

            ColumnLayout {
                id: items
                x: 6; y: 6
                width: parent.width - 12
                spacing: 1

                MenuAction {
                    id: firstItem
                    glyph: "\ue8b8"
                    text: Strings.tr("Bar settings")
                    run: () => root.bar.openSettings(root.target, false)
                }
                MenuAction {
                    glyph: "\ue8f5"
                    text: Strings.tr("Hide the bar automatically")
                    on: root.bar.context.autoHide
                    run: () => root.bar.setAutoHide(!root.bar.context.autoHide)
                }
                Line {}
                MenuAction {
                    glyph: "\uf190"
                    text: Strings.tr("Task Manager")
                    run: () => taskManager.start()
                }
                Line {}
                MenuAction {
                    glyph: "\ue5d5"
                    text: Strings.tr("Restart YASB")
                    run: () => root.bar.context.reload()
                }
                MenuAction {
                    glyph: "\ue5cd"
                    text: Strings.tr("Exit YASB")
                    run: () => root.bar.context.exit()
                }
            }
        }
    }
}
