pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import "../bus"

// Native GlazeWM workspaces panel using YASB 3's built-in GlazewmWorkspaceList,
// GlazewmTiling, and GlazewmBindingModes services (zero polling, direct IPC).
Item {
    id: glazeRoot

    required property BarBase bar

    readonly property var prefs: ControlBus.prefs
    readonly property var colors: bar.theme.colors
    readonly property bool connected: glazeWs.connected
    readonly property var wsList: connected ? (glazeWs.workspaces ?? []) : []

    property string pendingName: ""
    readonly property var entries: wsList.map(w => {
        const pending = pendingName !== ""
        const current = pending ? w.name === pendingName : (w.focused || w.displayed)
        const count = w.windowCount ?? 0
        return {
            key: w.name,
            name: w.displayName || qsTr("Workspace %1").arg(w.name),
            label: prefs.ksLabel === "name" && w.displayName ? w.displayName : String(w.name),
            current: current,
            focused: pending || w.focused,
            populated: count > 0,
            windowCount: count,
            icons: w.icons ?? []
        }
    })

    implicitWidth: strip.implicitWidth
    implicitHeight: strip.implicitHeight

    function switchTo(name: string): void {
        if (!connected || !name || wsList.some(w => w.name === name && w.focused))
            return
        pendingName = name
        settle.restart()
        glazeWs.activateWorkspace(name)
    }

    // Used by the workspaces hotkey
    function toggleDirection(): void {
        if (glazeTiling.connected)
            glazeTiling.toggleTilingDirection()
    }

    Timer {
        id: settle
        interval: 1200
        onTriggered: glazeRoot.pendingName = ""
    }

    GlazewmWorkspaceList {
        id: glazeWs
        screenName: glazeRoot.bar.screenName
        monitorExclusive: true
        appIcons: ({
            enabledActive: glazeRoot.prefs.ksIcons,
            enabledPopulated: glazeRoot.prefs.ksIcons,
            maxIcons: glazeRoot.prefs.ksMaxIcons,
            hideDuplicates: true,
            hideFloating: false
        })

        onConnectedChanged: {
            if (!connected) {
                settle.stop()
                glazeRoot.pendingName = ""
            }
        }

        onWorkspacesChanged: {
            if (glazeRoot.pendingName !== "" && glazeRoot.wsList.some(w => w.name === glazeRoot.pendingName && w.focused))
                glazeRoot.pendingName = ""
        }
    }

    GlazewmTiling {
        id: glazeTiling
    }

    GlazewmBindingModes {
        id: glazeModes
    }

    WsStrip {
        id: strip
        anchors.centerIn: parent
        bar: glazeRoot.bar
        online: glazeRoot.connected
        entries: glazeRoot.entries
        offlineText: qsTr("GlazeWM offline")
        onActivate: key => glazeRoot.switchTo(key)
        // GlazeWM: a positive direction means previous
        onStep: direction => glazeWs.switchWorkspace(-direction)

        // Active binding mode pill (click to exit mode)
        WsChip {
            bar: glazeRoot.bar
            Layout.alignment: Qt.AlignCenter
            visible: glazeRoot.connected && glazeModes.active && !glazeRoot.bar.vertical
            Accessible.name: qsTr("Binding mode: %1").arg(glazeModes.displayName || glazeModes.name)
            onClicked: glazeModes.disableBindingMode()
            contentItem: Row {
                spacing: 4
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "keyboard"
                    font.family: glazeRoot.bar.theme.bar.iconFont.family
                    font.pixelSize: 13
                    color: glazeRoot.colors.accent
                }
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: glazeModes.displayName || glazeModes.name
                    font: glazeRoot.bar.theme.bar.font
                    color: glazeRoot.colors.accent
                }
            }
        }

        // Tiling direction switcher button (horizontal <-> vertical)
        WsChip {
            bar: glazeRoot.bar
            Layout.alignment: Qt.AlignCenter
            visible: glazeRoot.prefs.ksLayoutButton && glazeRoot.connected && glazeTiling.connected && glazeTiling.direction !== "" && !glazeRoot.bar.vertical
            Accessible.name: qsTr("Tiling direction: %1").arg(glazeTiling.direction)
            onClicked: glazeTiling.toggleTilingDirection()
            contentItem: Row {
                spacing: 4
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: glazeTiling.direction === "vertical" ? "splitscreen" : "view_column"
                    font.family: glazeRoot.bar.theme.bar.iconFont.family
                    font.pixelSize: 14
                    color: glazeRoot.colors.textSecondary
                }
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: glazeTiling.direction === "vertical" ? qsTr("Vertical") : qsTr("Horizontal")
                    font: glazeRoot.bar.theme.bar.font
                    color: glazeRoot.colors.textSecondary
                }
            }
        }
    }
}
