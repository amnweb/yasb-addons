pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Templates as Templates
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../components"
import "../integrations"
import "../themes/ColorSchemes"

// A separate window keeps the menu above the bar and allows it to open at the click.
PopupWindow {
    id: barMenu

    required property BarBase bar
    required property point position
    required property rect area

    readonly property Theme theme: bar.theme
    readonly property int margin: 6
    readonly property int panelPadding: 7
    readonly property color menuSurface: theme.colors.card
    readonly property color rowHighlight: Qt.tint(menuSurface, Qt.alpha(theme.colors.accent, 0.14))
    property bool confirming: false
    property bool restartFailed: false
    property point dragOffset: Qt.point(0, 0)

    width: Math.min(266, area.width - 2 * margin)
    height: Math.min(viewport.contentHeight + 2 * panelPadding, area.height - 2 * margin)
    x: dragOffset.x + Math.round(Math.max(area.x + margin, Math.min(
        bar.edge === "right" ? position.x - width - margin : position.x + margin,
        area.x + area.width - width - margin)))
    y: dragOffset.y + Math.round(Math.max(area.y + margin, Math.min(
        bar.edge === "bottom" ? position.y - height - margin : position.y + margin,
        area.y + area.height - height - margin)))

    Component.onCompleted: {
        show()
        requestActivate()
        taskAction.forceActiveFocus()
    }

    function releaseIfDone() {
        if (!visible && !komorebiStop.running && !komorebiStart.running && !explorer.running)
            destroy()
    }

    function dismissConfirmation() {
        confirming = false
        explorerAction.forceActiveFocus()
    }

    onActiveChanged: {
        if (!active)
            close()
    }

    onVisibleChanged: {
        if (!visible)
            releaseIfDone()
    }

    Process {
        id: taskManager
        command: "taskmgr"
    }

    Process {
        id: terminal
        command: "wt.exe"
    }

    Process {
        id: adminTerminal
        command: ["powershell.exe", "-NoProfile", "-NonInteractive", "-WindowStyle", "Hidden",
            "-Command", "Start-Process -FilePath wt.exe -ArgumentList '-w new' -Verb RunAs"]
    }

    KomorebiCommand {
        id: komorebiStop
        args: ["stop"]
        onFinished: barMenu.releaseIfDone()
        onFailed: barMenu.releaseIfDone()
    }

    KomorebiCommand {
        id: komorebiStart
        args: ["start"]
        onFinished: barMenu.releaseIfDone()
        onFailed: barMenu.releaseIfDone()
    }

    Process {
        id: explorer
        command: ["powershell.exe", "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass",
            "-File", FileStore.resolve(Qt.resolvedUrl("../integrations/RestartExplorer.ps1").toString())]
        timeout: 20000
        onFinished: {
            if (barMenu.visible)
                barMenu.close()
            else
                barMenu.releaseIfDone()
        }
        onFailed: error => {
            console.warn("Reiniciar Explorer:", error)
            if (barMenu.visible) {
                barMenu.restartFailed = true
                cancelAction.forceActiveFocus()
            } else {
                barMenu.releaseIfDone()
            }
        }
    }

    component ActionButton: Templates.Button {
        id: action
        required property string glyph
        property string detail: ""
        property bool destructive: false
        readonly property color iconColor: destructive ? barMenu.theme.colors.critical : barMenu.theme.colors.accent

        width: parent.width
        implicitHeight: 28
        leftPadding: 9
        rightPadding: 9
        topPadding: 2
        bottomPadding: 2
        hoverEnabled: true
        focusPolicy: Qt.StrongFocus
        Accessible.description: detail
        Keys.onUpPressed: nextItemInFocusChain(false).forceActiveFocus(Qt.BacktabFocusReason)
        Keys.onDownPressed: nextItemInFocusChain(true).forceActiveFocus(Qt.TabFocusReason)
        Keys.onReturnPressed: click()
        onActiveFocusChanged: {
            if (activeFocus)
                viewport.contentY = Math.max(0, Math.min(y,
                    Math.max(viewport.contentY, y + height - viewport.height)))
        }

        background: Rectangle {
            radius: 10
            color: action.down ? barMenu.theme.colors.controlPressed
                : action.hovered || action.visualFocus ? barMenu.rowHighlight : "transparent"
            Behavior on color { ColorAnimation { duration: 105 } }
        }

        contentItem: RowLayout {
            spacing: 8
            Text {
                Layout.preferredWidth: 18
                text: action.glyph
                font.family: barMenu.theme.popup.iconFont.family
                font.pixelSize: 14
                horizontalAlignment: Text.AlignHCenter
                color: action.enabled ? action.iconColor : barMenu.theme.colors.textTertiary
                Accessible.ignored: true
            }
            Label {
                Layout.fillWidth: true
                text: action.text
                font: barMenu.theme.popup.font
                color: !action.enabled ? barMenu.theme.colors.textTertiary
                    : action.destructive ? barMenu.theme.colors.critical : barMenu.theme.colors.text
                elide: Text.ElideRight
                Accessible.ignored: true
            }
            Label {
                visible: action.detail !== ""
                text: action.detail
                font.family: barMenu.theme.menu.font.family
                font.pixelSize: 11
                color: barMenu.theme.colors.textSecondary
                Accessible.ignored: true
            }
        }
    }

    component SectionLabel: Label {
        id: section

        property bool separated: false
        width: parent.width
        leftPadding: 10
        topPadding: separated ? 9 : 3
        font.family: barMenu.theme.menu.font.family
        font.pixelSize: 11
        font.weight: Font.DemiBold
        color: barMenu.theme.colors.textSecondary
        Accessible.role: Accessible.Heading

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: 5
            anchors.rightMargin: 5
            anchors.topMargin: 3
            height: 1
            visible: section.separated
            color: Qt.alpha(barMenu.theme.colors.accent, 0.20)
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: 16
        color: ColorSchemes.popupSurface(barMenu.menuSurface)
        NumberAnimation on opacity {
            from: 0
            to: 1
            duration: barMenu.theme.menu.openDuration
            easing.type: Easing.OutCubic
        }

        Flickable {
            id: viewport

            anchors.fill: parent
            anchors.margins: barMenu.panelPadding
            contentWidth: width
            contentHeight: barMenu.confirming ? confirmation.implicitHeight : actions.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            ScrollBar.vertical: ScrollBar {}
            Keys.onEscapePressed: {
                if (barMenu.confirming && !explorer.running)
                    barMenu.dismissConfirmation()
                else
                    barMenu.close()
            }

            Column {
                id: actions
                width: viewport.width
                spacing: 2
                visible: !barMenu.confirming

                Label {
                    width: parent.width
                    leftPadding: 10
                    topPadding: 1
                    text: ColorSchemes.translate("barMenu.barMenu")
                    font.family: barMenu.theme.menu.font.family
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                    color: barMenu.theme.colors.text
                    Accessible.role: Accessible.Heading
                    PopupDragArea {
                        onMoved: (dx, dy) => barMenu.dragOffset = Qt.point(
                            barMenu.dragOffset.x + dx, barMenu.dragOffset.y + dy)
                    }
                }
                SectionLabel { text: ColorSchemes.translate("barMenu.tools") }
                ActionButton {
                    id: taskAction
                    glyph: "\uf190"
                    text: ColorSchemes.translate("barMenu.taskManager")
                    onClicked: {
                        taskManager.start()
                        barMenu.close()
                    }
                }
                ActionButton {
                    glyph: "\ueb8e"
                    text: ColorSchemes.translate("barMenu.terminal")
                    onClicked: {
                        terminal.start()
                        barMenu.close()
                    }
                }
                ActionButton {
                    glyph: "\uef3d"
                    text: ColorSchemes.translate("barMenu.terminalAsAdministrator")
                    onClicked: {
                        adminTerminal.start()
                        barMenu.close()
                    }
                }
                ActionButton {
                    glyph: "\uec08"
                    text: ColorSchemes.translate("barMenu.takeScreenshot")
                    onClicked: {
                        barMenu.bar.context.screenshot()
                        barMenu.close()
                    }
                }

                SectionLabel { text: ColorSchemes.translate("barMenu.komorebi"); separated: true }
                ActionButton {
                    glyph: "\ue037"
                    text: ColorSchemes.translate("barMenu.startKomorebi")
                    onClicked: {
                        komorebiStart.run()
                        barMenu.close()
                    }
                }
                ActionButton {
                    glyph: "\ue047"
                    text: ColorSchemes.translate("barMenu.stopKomorebi")
                    onClicked: {
                        komorebiStop.run()
                        barMenu.close()
                    }
                }

                SectionLabel { text: ColorSchemes.translate("barMenu.barAndSystem"); separated: true }
                ActionButton {
                    glyph: "\ue40a"
                    text: ColorSchemes.translate("appearance.open")
                    visible: (barMenu.bar as TopBarServices) !== null
                    onClicked: {
                        (barMenu.bar as TopBarServices)?.openAppearance(barMenu.area)
                        barMenu.close()
                    }
                }
                ActionButton {
                    glyph: barMenu.bar.context.autoHide ? "\ue8f5" : "\ue8f4"
                    text: ColorSchemes.translate("barMenu.autoHide")
                    detail: barMenu.bar.context.autoHide ? ColorSchemes.translate("common.enabledFeminine") : ColorSchemes.translate("common.disabledFeminine")
                    Accessible.checkable: true
                    Accessible.checked: barMenu.bar.context.autoHide
                    onClicked: {
                        barMenu.bar.context.autoHide = !barMenu.bar.context.autoHide
                        barMenu.close()
                    }
                }
                ActionButton {
                    glyph: "\ue5d5"
                    text: ColorSchemes.translate("barMenu.reloadBar")
                    onClicked: {
                        barMenu.bar.context.reload()
                        barMenu.close()
                    }
                }
                ActionButton {
                    id: explorerAction
                    glyph: "\uf053"
                    text: ColorSchemes.translate("barMenu.restartExplorer")
                    onClicked: {
                        barMenu.restartFailed = false
                        barMenu.confirming = true
                        viewport.contentY = 0
                        cancelAction.forceActiveFocus(Qt.TabFocusReason)
                    }
                }
                ActionButton {
                    glyph: "\ue9ba"
                    text: ColorSchemes.translate("barMenu.exitYasb")
                    destructive: true
                    onClicked: barMenu.bar.context.exit()
                }
            }

            Column {
                id: confirmation
                width: viewport.width
                spacing: 6
                visible: barMenu.confirming

                Label {
                    width: parent.width
                    padding: 8
                    text: ColorSchemes.translate("barMenu.restartExplorerConfirmation")
                    font.family: barMenu.theme.menu.font.family
                    font.pixelSize: 18
                    font.weight: Font.DemiBold
                    color: barMenu.theme.colors.critical
                    Accessible.role: Accessible.Heading
                    PopupDragArea {
                        onMoved: (dx, dy) => barMenu.dragOffset = Qt.point(
                            barMenu.dragOffset.x + dx, barMenu.dragOffset.y + dy)
                    }
                }
                Label {
                    width: parent.width
                    leftPadding: 8
                    rightPadding: 8
                    bottomPadding: 8
                    text: barMenu.restartFailed ? ColorSchemes.translate("barMenu.couldNotRestartExplorer")
                        : ColorSchemes.translate("barMenu.theTaskbarAndDesktopWillDisappear")
                    color: barMenu.restartFailed ? barMenu.theme.colors.critical : barMenu.theme.colors.textSecondary
                    font: barMenu.theme.popup.font
                    wrapMode: Text.WordWrap
                }
                ActionButton {
                    id: cancelAction
                    glyph: "\ue5c4"
                    text: ColorSchemes.translate("barMenu.back")
                    enabled: !explorer.running
                    onClicked: barMenu.dismissConfirmation()
                }
                ActionButton {
                    glyph: "\uf053"
                    text: explorer.running ? ColorSchemes.translate("barMenu.restarting") : ColorSchemes.translate("barMenu.restartExplorer")
                    destructive: true
                    enabled: !explorer.running
                    onClicked: {
                        barMenu.restartFailed = false
                        explorer.run()
                    }
                }
            }
        }
    }
}
