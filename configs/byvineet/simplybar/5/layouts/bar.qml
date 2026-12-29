pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Yasb
import Yasb.Bar
import Yasb.Common
import "../widgets/bus"

// SimplyBar IslandBar
IslandBar {
    id: bar

    // Flat translucent glass — tints smoothly with active music accent when playing,
    // falling back to the theme's neutral smoked glass.
    color: theme.popup.background
    border.width: ControlBus.barShowBorder ? 0.5 : 0
    border.color: theme.colors.border

    // Animate colour changes on wallpaper / accent / dark-mode changes
    Behavior on color { ColorAnimation { duration: ControlBus.motionSpatialDuration; easing.type: Easing.InOutQuad } }
    Behavior on border.color { ColorAnimation { duration: ControlBus.motionSpatialDuration; easing.type: Easing.InOutQuad } }

    // Connected top rail + floating-bottom islands
    railHeight: ControlBus.barRailHeight
    radius: ControlBus.barRadius
    edgeRadius: 0

    // Spacing around bar content
    padding: ControlBus.barPadding
    spacing: ControlBus.barSpacing

    // Shared Popout Panel
    property Popout popout: Popout { bar: bar }

    function popoutWidgetAt(position: point): Item {
        for (const slot of (bar.slots ?? [])) {
            // A slot can lose its contents while the bar reloads
            for (const loader of slot?.content?.children ?? []) {
                const item = (loader as Loader)?.item as Item
                if (!item || !loader.visible || !loader.contains(loader.mapFromItem(null, position)))
                    continue
                const parts = item.popoutParts ?? []
                for (let i = 0; i < parts.length; i++) {
                    const part = parts[i]
                    if (part && part.visible && part.popout && part.contains(part.mapFromItem(null, position)))
                        return part
                }
                if (item.popout)
                    return item
            }
        }
        return null
    }

    // Runtime Widget Placement

    function configWidgets(): var {
        const rows = []
        const bySlot = context.widgets ?? ({})
        const startName = vertical ? "top" : "left"
        const endName = vertical ? "bottom" : "right"
        const names = [startName, "center", endName]
        for (const slot of slots) {
            if (names.indexOf(slot.name) === -1)
                names.push(slot.name)
        }
        for (const slotName of names) {
            const list = bySlot[slotName] ?? []
            for (let i = 0; i < list.length; i++) {
                if (list[i])
                    rows.push({ name: list[i].name, slot: slotName })
            }
        }
        return rows
    }

    // The live Loader of a widget, or null
    function loaderFor(widgetName: string): Loader {
        for (const slot of (slots ?? [])) {
            for (const child of (slot?.content?.children ?? [])) {
                const loader = child as Loader
                if (loader && loader.modelData && loader.modelData.name === widgetName)
                    return loader
            }
        }
        return null
    }

    // Horizontal bars use left/center/right; vertical bars top/center/bottom
    function targetSlotName(requested: string): string {
        if (!vertical)
            return requested
        if (requested === "left")
            return "top"
        if (requested === "right")
            return "bottom"
        return "center"
    }

    function applyWidgetPositions(): void {
        const positions = ControlBus.barWidgetPositions ?? ({})
        const available = []

        // Collect the live instances before detaching — once a loader has
        // no slot, it is no longer listed in any slot's children
        for (const row of configWidgets()) {
            const loader = loaderFor(row.name)
            if (loader)
                available.push({ name: row.name, slot: row.slot, loader: loader })
        }
        if (available.length === 0)
            return

        // Saved order first; widgets it doesn't list keep their config.yaml order after it
        const order = ControlBus.barWidgetOrder ?? []
        const rank = row => order.indexOf(row.name) < 0 ? order.length : order.indexOf(row.name)
        available.forEach((row, i) => row.index = i)
        available.sort((a, b) => rank(a) - rank(b) || a.index - b.index)

        // Detach every widget first, then rebuild each panel.
        for (let i = 0; i < available.length; i++)
            available[i].loader.parent = null

        // Re-attach each slot in order.
        for (const slot of slots) {
            const rows = available.filter(row => {
                const wanted = positions[row.name] !== undefined
                    ? targetSlotName(positions[row.name])
                    : row.slot
                return wanted === slot.name
            })
            for (let i = 0; i < rows.length; i++) {
                if (rows[i].loader.parent === null)
                    rows[i].loader.parent = slot.content
            }
        }
    }

    // Called by the arrange overlay: put a widget in a section, before another one ("" = end)
    function moveWidget(name: string, slotName: string, before: string): void {
        if (name === before)
            return
        const names = []
        for (const slot of slots)
            for (const child of slot.content.children)
                if (child.modelData !== undefined && child.modelData.name !== name)
                    names.push(child.modelData.name)
        const at = names.indexOf(before)
        names.splice(at < 0 ? names.length : at, 0, name)
        const positions = Object.assign({}, ControlBus.barWidgetPositions ?? ({}))
        positions[name] = slotName === "top" ? "left" : slotName === "bottom" ? "right" : slotName
        ControlBus.barWidgetOrder = names
        ControlBus.setSetting("barWidgetPositions", positions)
        scheduleWidgetPositionApply()
    }

    SbBarArrange { bar: bar }
    SbBarGroups { bar: bar }

    // Coalesce successive placement changes so live widgets are only
    // reparented once after the last setting update.
    Timer {
        id: widgetLayoutApplyTimer
        interval: 1
        repeat: false
        onTriggered: bar.applyWidgetPositions()
    }

    function scheduleWidgetPositionApply(): void {
        widgetLayoutApplyTimer.restart()
    }

    // Re-apply saved slot positions briefly after startup so widgets whose
    // loaders or settings finish after Component.onCompleted still land in
    // their saved left/center/right slot.
    property int _startupApplyPass: 0
    Timer {
        id: startupPositionRetryTimer
        interval: 250
        repeat: true
        running: false
        onTriggered: {
            bar.applyWidgetPositions()
            bar._startupApplyPass++
            if (bar._startupApplyPass >= 4)
                stop()
        }
    }

    Component.onCompleted: {
        applyWidgetPositions()
        scheduleWidgetPositionApply()
        _startupApplyPass = 0
        startupPositionRetryTimer.restart()
    }
    Component.onDestruction: popout.hide()

    Connections {
        target: ControlBus
        function onBarWidgetPositionsChanged(): void { bar.scheduleWidgetPositionApply() }
        function onBarWidgetOrderChanged(): void { bar.scheduleWidgetPositionApply() }
        function onArrangeModeChanged(): void { if (ControlBus.arrangeMode) bar.popout.hide() }
        function onSettingsLoadedChanged(): void {
            if (ControlBus.settingsLoaded)
                bar.scheduleWidgetPositionApply()
        }
    }

    // Widgets added to config.yaml while running take their saved place too
    Connections {
        target: bar.context
        ignoreUnknownSignals: true
        function onWidgetsChanged(): void { bar.scheduleWidgetPositionApply() }
    }

    HoverHandler {
        onHoveredChanged: {
            if (hovered)
                ControlBus.setTargetScreen(bar.Screen)
            else
                bar.popout.hoveredWidget = null
        }
        onPointChanged: bar.popout.hoveredWidget = hovered && !ControlBus.arrangeMode ? bar.popoutWidgetAt(point.scenePosition) : null
    }

    // Native YASB 3.0 bar contextMenu using PopupWindow and bar.context
    contextMenu: Component {
        PopupWindow {
            id: barMenu

            required property point position
            required property rect area

            readonly property real menuX: Math.max(
                area.x,
                Math.min(bar.edge === "right" ? position.x - menu.width : position.x, area.x + area.width - menu.width)
            )
            readonly property real menuY: Math.max(
                area.y,
                Math.min(bar.edge === "bottom" ? position.y - menu.implicitHeight : position.y, area.y + area.height - menu.implicitHeight)
            )

            flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.NoDropShadowWindowHint
            color: "transparent"
            x: menuX + menu.leftInset
            y: menuY + menu.topInset
            width: menu.width - menu.leftInset - menu.rightInset
            height: menu.implicitHeight - menu.topInset - menu.bottomInset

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

            component ActionItem: MenuItem {
                id: actionItem

                required property string glyph
                property int iconSize: 15
                leftPadding: mirrored ? 12 : Math.max(34, iconSize + 18)
                rightPadding: mirrored ? Math.max(34, iconSize + 18) : 12

                Text {
                    x: actionItem.mirrored ? actionItem.width - width - 10 : 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: actionItem.glyph
                    font.family: bar.theme.bar.iconFont.family
                    font.weight: bar.theme.bar.iconFont.weight
                    font.variableAxes: bar.theme.bar.iconFont.variableAxes
                    font.pixelSize: actionItem.iconSize
                    color: actionItem.highlighted ? bar.theme.colors.accent : actionItem.palette.text
                    Accessible.ignored: true
                }
            }

            Menu {
                id: menu

                font: bar.theme.menu.font
                palette.text: bar.theme.colors.text
                topInset: 0
                leftInset: 0
                rightInset: 0
                bottomInset: 0

                background: Rectangle {
                    implicitWidth: 215
                    radius: bar.theme.menu.radius
                    color: bar.theme.menu.background
                    border.width: 1
                    border.color: bar.theme.menu.border
                }

                popupType: Popup.Item
                enter: Transition {
                    ParallelAnimation {
                        NumberAnimation {
                            property: "opacity"
                            from: 0
                            to: 1
                            duration: bar.theme.menu.openDuration
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: ControlBus.motionFadeInCurve
                        }
                        NumberAnimation {
                            property: "scale"
                            from: 0.96
                            to: 1
                            duration: bar.theme.menu.openDuration
                            easing.type: Easing.OutCubic
                        }
                    }
                }
                exit: Transition {
                    ParallelAnimation {
                        NumberAnimation {
                            property: "opacity"
                            from: 1
                            to: 0
                            duration: Math.max(90, Math.round(bar.theme.menu.openDuration * ControlBus.motionExitScale))
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: ControlBus.motionFadeOutCurve
                        }
                        NumberAnimation {
                            property: "scale"
                            from: 1
                            to: 0.96
                            duration: Math.max(90, Math.round(bar.theme.menu.openDuration * ControlBus.motionExitScale))
                            easing.type: Easing.InCubic
                        }
                    }
                }
                x: -leftInset
                y: -topInset
                onClosed: barMenu.close()

                ActionItem {
                    glyph: "monitoring"
                    text: qsTr("Task Manager")
                    onTriggered: taskManager.start()
                }

                ActionItem {
                    glyph: "folder_open"
                    text: qsTr("Open Config Folder")
                    onTriggered: Qt.openUrlExternally(Qt.resolvedUrl("../"))
                }

                MenuSeparator {}

                ActionItem {
                    glyph: "drag_indicator"
                    text: ControlBus.arrangeMode ? qsTr("Done Arranging") : qsTr("Arrange Widgets")
                    onTriggered: ControlBus.arrangeMode = !ControlBus.arrangeMode
                }

                ActionItem {
                    glyph: "settings"
                    text: qsTr("SimplyBar Settings")
                    onTriggered: ControlBus.openSettingsOn("general", bar.Screen)
                }

                ActionItem {
                    glyph: "auto_awesome"
                    text: qsTr("Setup Wizard")
                    onTriggered: ControlBus.openOnboardingOn(bar.Screen)
                }

                MenuSeparator {}
                
                ActionItem {
                    glyph: "refresh"
                    text: qsTr("Reload Bar")
                    onTriggered: bar.context.reload()
                }

                ActionItem {
                    glyph: "close"
                    text: qsTr("Exit")
                    onTriggered: bar.context.exit()
                }
            }
        }
    }
}