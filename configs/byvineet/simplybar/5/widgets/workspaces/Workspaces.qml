pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import "../bus"

// Unified Workspaces widget supporting both Komorebi and GlazeWM natively
// via YASB 3's built-in IPC services.
Item {
    id: root

    required property BarBase bar

    readonly property var prefs: ControlBus.prefs
    readonly property var colors: bar.theme.colors
    readonly property var layouts: [
        { value: "bsp", label: "BSP", key: "BSP" },
        { value: "columns", label: "Columns", key: "Columns" },
        { value: "rows", label: "Rows", key: "Rows" },
        { value: "grid", label: "Grid", key: "Grid" },
        { value: "vertical-stack", label: "Vertical stack", key: "VerticalStack" },
        { value: "horizontal-stack", label: "Horizontal stack", key: "HorizontalStack" },
        { value: "ultrawide-vertical-stack", label: "Ultrawide stack", key: "UltrawideVerticalStack" },
        { value: "right-main-vertical-stack", label: "Right main stack", key: "RightMainVerticalStack" },
        { value: "scrolling", label: "Scrolling", key: "Scrolling" }
    ]

    readonly property bool online: komorebi.connected
    readonly property bool glazeOnline: glazeLoader.item?.connected ?? false
    readonly property bool glazewmShown: prefs.ksEnabled
        && (prefs.wmBackend === "glazewm" || (prefs.wmBackend === "auto" && !online && glazeOnline))
        && (glazeOnline || !prefs.ksHideOffline)
    readonly property bool komorebiShown: prefs.ksEnabled
        && !glazewmShown
        && prefs.wmBackend !== "glazewm"
        && (online || !prefs.ksHideOffline)
    readonly property bool shown: komorebiShown || glazewmShown

    property int pendingIndex: -1
    property string pendingLayout: ""
    readonly property var wsList: online ? (komorebi.workspaces ?? []) : []
    readonly property var current: wsList.find(w => pendingIndex >= 0 ? w.index === pendingIndex : w.active) ?? null
    readonly property int activeIndex: current?.index ?? -1
    readonly property bool paused: online && komorebi.paused
    readonly property var entries: wsList.map(ws => ({
        key: ws.index,
        name: ws.name || qsTr("Workspace %1").arg(ws.index + 1),
        label: prefs.ksLabel === "name" && ws.name ? ws.name : String(ws.index + 1),
        current: ws.index === activeIndex,
        focused: pendingIndex >= 0 || ws.focused,
        populated: ws.populated,
        windowCount: ws.windowCount ?? 0,
        icons: ws.icons ?? []
    }))

    readonly property string layoutName: {
        if (!online)
            return ""
        if (komorebi.paused)
            return qsTr("Paused")
        if (!current)
            return ""
        if (current.maximized)
            return qsTr("Maximized")
        if (current.monocle)
            return qsTr("Monocle")
        if (!current.tile || current.layer === "Floating")
            return qsTr("Floating")
        const key = pendingLayout || current.layout
        return layouts.find(l => l.key === key)?.label ?? key
    }

    visible: shown
    implicitWidth: glazewmShown ? glazeLoader.implicitWidth : (komorebiShown ? strip.implicitWidth : 0)
    implicitHeight: glazewmShown ? glazeLoader.implicitHeight : (komorebiShown ? strip.implicitHeight : 0)

    function switchTo(index: int): void {
        if (!online || paused || index < 0 || wsList.some(w => w.index === index && w.focused))
            return
        pendingIndex = index
        pendingLayout = ""
        settle.restart()
        komorebi.activateWorkspace(index)
    }

    function closeLayoutPopout(): void {
        if (root.bar?.popout && root.bar.popout.pinnedWidget === layoutButton) {
            root.bar.popout.pinnedWidget = null
            root.bar.popout.close()
        }
    }

    // Open/close the layout switcher through the bar's shared Popout so it uses
    // the exact same animation and closes when clicking anywhere outside.
    function toggleLayoutMenu(): void {
        if (!komorebiShown || !online || !current)
            return
        if (root.bar?.popout)
            root.bar.popout.togglePin(layoutButton.visible ? layoutButton : root)
    }

    // One komorebic runs at a time; never spawn when offline
    property var queued: null
    function run(args: var): void {
        if (!online) {
            queued = null
            return
        }
        if (komorebic.running) {
            queued = args
            return
        }
        komorebic.command = ["komorebic.exe"].concat(args)
        komorebic.run()
    }

    KomorebiWorkspacesModel {
        id: komorebi
        screenName: root.bar.screenName
        appIcons: ({ enabledActive: root.prefs.ksIcons, enabledPopulated: root.prefs.ksIcons,
            maxIcons: root.prefs.ksMaxIcons, hideDuplicates: true, hideFloating: false })

        onConnectedChanged: {
            if (!connected) {
                settle.stop()
                root.pendingIndex = -1
                root.pendingLayout = ""
                root.queued = null
                root.closeLayoutPopout()
            }
        }
    }

    Connections {
        target: komorebi
        function onDataChanged(): void {
            if (!root.online)
                return
            if (root.wsList.some(w => w.index === root.pendingIndex && w.active))
                root.pendingIndex = -1
            if (root.current && root.current.layout === root.pendingLayout)
                root.pendingLayout = ""
        }
    }

    // Loaded only while it can be shown, so no GlazeWM reconnect loop runs beside Komorebi
    Loader {
        id: glazeLoader
        anchors.centerIn: parent
        active: root.prefs.ksEnabled && root.prefs.wmBackend !== "komorebi"
            && !(root.prefs.wmBackend === "auto" && root.online)
        visible: root.glazewmShown
        sourceComponent: Component { GlazewmPanel { bar: root.bar } }
    }

    // Komorebi did not confirm: revert to reported state
    Timer {
        id: settle
        interval: 1500
        onTriggered: { root.pendingIndex = -1; root.pendingLayout = "" }
    }

    Process {
        id: komorebic
        timeout: 2000
        onFinished: {
            const next = root.queued
            root.queued = null
            if (next && root.online)
                Qt.callLater(root.run, next)
        }
    }

    SbHotkey {
        action: "workspacesHotkey"
        keys: root.shown ? ControlBus.workspacesHotkey.trim() : ""
        // Komorebi opens the layout menu; GlazeWM flips the tiling direction
        onActivated: {
            if (root.glazewmShown)
                glazeLoader.item?.toggleDirection()
            else
                root.toggleLayoutMenu()
        }
    }

    WsStrip {
        id: strip
        visible: root.komorebiShown
        anchors.centerIn: parent
        bar: root.bar
        online: root.online
        paused: root.paused
        entries: root.entries
        offlineText: root.prefs.wmBackend === "auto" ? qsTr("No window manager") : qsTr("Komorebi offline")
        onActivate: key => root.switchTo(key)
        // Counted from the pending workspace, so fast scrolling keeps moving
        onStep: direction => {
            const count = root.wsList.length
            if (count > 0 && root.activeIndex >= 0)
                root.switchTo((root.activeIndex + direction + count) % count)
        }

        WsChip {
            id: layoutButton
            bar: root.bar
            Layout.alignment: Qt.AlignCenter
            visible: root.prefs.ksLayoutButton && root.online && root.current !== null && !root.bar.vertical
            Accessible.name: qsTr("Layout: %1").arg(root.layoutName)

            property real popoutPadding: 8
            property real popoutCornerRadius: root.bar.theme.popup.radius
            property bool takesFocus: true
            property Component fullPopout: layoutPopoutComponent

            onClicked: root.toggleLayoutMenu()

            contentItem: Row {
                spacing: 5
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "grid_view"
                    font.family: root.bar.theme.bar.iconFont.family
                    font.pixelSize: 14
                    color: root.colors.textSecondary
                }
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.layoutName
                    font: root.bar.theme.bar.font
                    color: root.colors.textSecondary
                }
            }
        }
    }

    // Fallback for hotkey when layoutButton is hidden
    property real popoutPadding: 8
    property real popoutCornerRadius: root.bar.theme.popup.radius
    property bool takesFocus: true
    property Component fullPopout: layoutPopoutComponent

    component LayoutRow: AbstractButton {
        id: lr
        property bool activeItem: false
        property string iconGlyph: ""
        Layout.fillWidth: true
        implicitWidth: 196
        implicitHeight: 32
        hoverEnabled: true
        leftPadding: 10
        rightPadding: 10
        HoverHandler { cursorShape: Qt.PointingHandCursor }
        background: Rectangle {
            radius: 9
            color: lr.activeItem
                ? Qt.alpha(root.colors.accent, 0.16)
                : lr.hovered ? root.colors.hover : "transparent"
            Behavior on color { ColorAnimation { duration: ControlBus.motionHoverDuration } }
        }
        contentItem: RowLayout {
            spacing: 8
            Text {
                visible: lr.iconGlyph !== ""
                text: lr.iconGlyph
                font.family: root.bar.theme.popup.iconFont.family
                font.pixelSize: 15
                color: lr.activeItem ? root.colors.accent : root.colors.textSecondary
            }
            Text {
                Layout.fillWidth: true
                text: lr.text
                verticalAlignment: Text.AlignVCenter
                color: lr.activeItem ? root.colors.accent : root.colors.text
                font.family: root.bar.theme.popup.font.family
                font.pixelSize: ControlBus.fs(12)
                font.weight: lr.activeItem ? Font.DemiBold : Font.Normal
            }
            Text {
                visible: lr.activeItem
                text: "check"
                font.family: root.bar.theme.popup.iconFont.family
                font.pixelSize: 15
                color: root.colors.accent
            }
        }
    }

    Component {
        id: layoutPopoutComponent

        ColumnLayout {
            implicitWidth: 208
            spacing: 2

            Repeater {
                model: root.layouts
                delegate: LayoutRow {
                    required property var modelData
                    text: modelData.label
                    activeItem: (root.pendingLayout || root.current?.layout) === modelData.key
                    onClicked: {
                        if (!root.current)
                            return
                        root.pendingLayout = modelData.key
                        settle.restart()
                        root.run(["workspace-layout", String(komorebi.monitorIndex), String(root.current.index), modelData.value])
                        root.closeLayoutPopout()
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.topMargin: 4
                Layout.bottomMargin: 4
                Layout.preferredHeight: 1
                color: root.colors.divider
            }

            LayoutRow {
                text: qsTr("Toggle monocle")
                iconGlyph: "fullscreen"
                onClicked: {
                    root.run(["toggle-monocle"])
                    root.closeLayoutPopout()
                }
            }

            LayoutRow {
                text: komorebi.paused ? qsTr("Resume Komorebi") : qsTr("Pause Komorebi")
                iconGlyph: komorebi.paused ? "play_arrow" : "pause"
                onClicked: {
                    root.run(["toggle-pause"])
                    root.closeLayoutPopout()
                }
            }
        }
    }
}
