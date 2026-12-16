pragma ComponentBehavior: Bound

// Workspaces as a powerline segment, like a terminal multiplexer's window list: the one in view in reverse video, ones
// with windows bright, empty ones dim. They come from Windows' virtual desktops, komorebi or GlazeWM, as picked in the
// control center. A click switches, the wheel steps through them, a middle click adds a Windows desktop.
//
// With a tiling window manager the segment ends with its layout: komorebi's, such as bsp or vstack, or GlazeWM's
// tiling direction, or its binding mode while one is on. A click on GlazeWM's turns the direction, or ends the mode.
import QtQml
import QtQuick
import QtQuick.Controls
import Yasb
import Yasb.Bar
import Yasb.Themes
import "../PlKit"

Item {
    id: root

    component Settings: QtObject {
        required property Theme theme

        // The segment's place in the scheme's colours, from the bar's outer ends inwards
        property int tone: 1
        property color fill: Powerline.fill(tone)
        property color ink: Powerline.ink(tone)
        // {number} is the workspace's number, {name} its name, or its number while it has none
        property string label: "{number}"
        // Hides empty workspaces, except the one in view
        property bool hideEmpty: false
        // Opacity of the label of a workspace with no windows
        property real emptyOpacity: 0.5
        // Adds a Windows desktop on a middle click
        property bool middleClickAdds: true
        // Shows komorebi's layout, or GlazeWM's tiling direction and binding mode, after the workspaces
        property bool showLayout: true
        // Short names of komorebi's layouts
        property var layoutNames: ({
            BSP: "bsp",
            Columns: "cols",
            Rows: "rows",
            VerticalStack: "vstack",
            HorizontalStack: "hstack",
            RightMainVerticalStack: "rstack",
            UltrawideVerticalStack: "wide",
            Grid: "grid",
            Scrolling: "scroll",
            Custom: "custom"
        })
        // Names of GlazeWM's tiling directions
        property var directionNames: ({ horizontal: "hsplit", vertical: "vsplit" })
        // Shown while the window manager picked isn't running; {wm} is its name
        property string offlineLabel: "{wm} off"
        property real offlineOpacity: 0.65
        property real layoutOpacity: 0.8
        property int tabPadding: 6
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: root.theme
    }

    // Only the window manager picked is watched: the others' services aren't made. YASB keeps the kit loaded while
    // widgets reload, so after an update this file can briefly meet a kit without these
    readonly property string manager: Powerline.windowManager ?? "windows"
    readonly property string managerName: (Powerline.windowManagers ?? []).find(entry => entry.id === manager)?.name
        ?? manager
    readonly property VirtualDesktops desktops: desktopsService.object as VirtualDesktops
    readonly property KomorebiWorkspacesModel komorebi: komorebiService.object as KomorebiWorkspacesModel
    readonly property GlazewmWorkspaceList glaze: glazeService.object as GlazewmWorkspaceList
    readonly property GlazewmTiling glazeTiling: glazeTilingService.object as GlazewmTiling
    readonly property GlazewmBindingModes glazeModes: glazeModesService.object as GlazewmBindingModes

    readonly property bool connected: manager === "komorebi" ? komorebi?.connected ?? false
        : manager === "glazewm" ? glaze?.connected ?? false
        : desktops !== null

    // Each workspace as {key, number, name, current, populated}, in the window manager's order; key switches to it
    readonly property var workspaces: {
        if (manager === "komorebi")
            return (komorebi?.workspaces ?? []).map(workspace => ({
                key: workspace.index,
                number: workspace.index + 1,
                name: workspace.name,
                current: workspace.active,
                populated: workspace.populated
            }))
        if (manager === "glazewm")
            return (glaze?.workspaces ?? []).map(workspace => ({
                key: workspace.name,
                number: workspace.name,
                name: workspace.displayName,
                current: workspace.displayed,
                populated: workspace.windowCount > 0
            }))
        const current = desktops?.current ?? -1
        return (desktops?.desktops ?? []).map(desktop => ({
            key: desktop.number,
            number: desktop.number,
            name: desktop.name,
            current: desktop.number === current,
            populated: desktop.populated
        }))
    }

    // The workspace clicked or scrolled to shows as current at once: the window manager reports the switch a moment
    // later, and until then the old one would still look current
    property var pending: null
    readonly property var currentKey: workspaces.find(workspace => workspace.current)?.key ?? null
    readonly property var shownKey: pending !== null ? pending : currentKey
    readonly property var shown: workspaces.filter(workspace =>
        !settings.hideEmpty || workspace.populated || workspace.key === shownKey)
    readonly property var shownWorkspace: workspaces.find(workspace => workspace.key === shownKey) ?? null

    readonly property var komorebiActive: komorebi?.workspaces.find(workspace => workspace.active) ?? null
    readonly property string layoutText: {
        if (!settings.showLayout || !connected)
            return ""
        if (manager === "komorebi") {
            if (komorebi.paused)
                return "paused"
            if (!komorebiActive)
                return ""
            if (komorebiActive.monocle)
                return "monocle"
            if (komorebiActive.maximized)
                return "max"
            if (!komorebiActive.tile)
                return "float"
            return settings.layoutNames[komorebiActive.layout] ?? komorebiActive.layout.toLowerCase()
        }
        if (manager === "glazewm") {
            if (glazeModes?.active)
                return glazeModes.displayName
            return settings.directionNames[glazeTiling?.direction ?? ""] ?? ""
        }
        return ""
    }
    // komorebi paused or a GlazeWM binding mode on, which change what the keys do
    readonly property bool layoutAlert: manager === "komorebi" ? komorebi?.paused ?? false
        : manager === "glazewm" ? glazeModes?.active ?? false
        : false
    property real scrolled: 0

    implicitWidth: segment.implicitWidth
    implicitHeight: segment.implicitHeight

    onCurrentKeyChanged: {
        if (currentKey === pending)
            pending = null
    }
    onManagerChanged: pending = null

    function label(workspace: var): string {
        return settings.label.replace("{number}", workspace.number).replace("{name}", workspace.name || workspace.number)
    }

    function activate(key: var) {
        if (key === shownKey)
            return
        pending = key
        pendingTimeout.restart()
        if (manager === "komorebi")
            komorebi?.activateWorkspace(key)
        else if (manager === "glazewm")
            glaze?.activateWorkspace(key)
        else
            desktops?.switchTo(key)
    }

    // To the next workspace shown, or the previous for -1, wrapping around
    function step(direction: int) {
        const at = shown.findIndex(workspace => workspace.key === shownKey)
        if (at >= 0 && shown.length > 1)
            activate(shown[(at + direction + shown.length) % shown.length].key)
    }

    Instantiator {
        id: desktopsService

        active: root.manager !== "komorebi" && root.manager !== "glazewm"

        delegate: VirtualDesktops {}
    }

    Instantiator {
        id: komorebiService

        active: root.manager === "komorebi"

        delegate: KomorebiWorkspacesModel {
            screenName: root.bar.screenName
        }
    }

    Instantiator {
        id: glazeService

        active: root.manager === "glazewm"

        delegate: GlazewmWorkspaceList {
            screenName: root.bar.screenName
        }
    }

    Instantiator {
        id: glazeTilingService

        active: root.manager === "glazewm" && root.settings.showLayout

        delegate: GlazewmTiling {}
    }

    Instantiator {
        id: glazeModesService

        active: root.manager === "glazewm" && root.settings.showLayout

        delegate: GlazewmBindingModes {}
    }

    Timer {
        id: pendingTimeout

        // The window manager didn't switch, so the workspace it shows is current again
        interval: 1500
        onTriggered: root.pending = null
    }

    Segment {
        id: segment

        anchors.fill: parent
        home: Qt.resolvedUrl(".")
        fill: root.settings.fill
        ink: root.settings.ink
        spacing: 2
        acceptedButtons: root.settings.middleClickAdds && root.manager === "windows" ? Qt.MiddleButton : Qt.NoButton
        toolTip: {
            if (!root.connected)
                return qsTr("%1 isn't running").arg(root.managerName)
            const workspace = root.shownWorkspace
            if (!workspace)
                return root.managerName
            const fallback = root.manager === "windows" ? qsTr("Desktop %1") : qsTr("Workspace %1")
            return [workspace.name || fallback.arg(workspace.number),
                root.manager === "komorebi" ? root.komorebiActive?.layout ?? "" : ""].filter(part => part !== "").join(" · ")
        }
        onClicked: mouse => {
            if (mouse.button === Qt.MiddleButton)
                root.desktops?.create()
        }
        onWheel: wheel => {
            // A touchpad scrolls in small steps, which add up to one workspace per mouse wheel notch
            root.scrolled += wheel.angleDelta.y || wheel.angleDelta.x
            if (Math.abs(root.scrolled) < 120)
                return
            root.step(root.scrolled > 0 ? -1 : 1)
            root.scrolled = 0
        }

        // While the window manager picked isn't running
        Label {
            anchors.verticalCenter: parent.verticalCenter
            visible: !root.connected
            text: root.settings.offlineLabel.replace("{wm}", root.managerName.toLowerCase())
            textFormat: Text.PlainText
            color: segment.shownInk
            opacity: root.settings.offlineOpacity
        }

        Label {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.connected && root.shown.length === 0
            text: "-"
            color: segment.shownInk
        }

        Repeater {
            model: root.connected ? root.shown : []

            delegate: Item {
                id: tab

                required property var modelData
                readonly property bool current: modelData.key === root.shownKey

                width: label.implicitWidth + 2 * root.settings.tabPadding
                height: Math.max(18, segment.span - 6)
                anchors.verticalCenter: parent.verticalCenter
                Accessible.role: Accessible.Button
                Accessible.name: label.text

                // The workspace in view in reverse video
                Rectangle {
                    anchors.fill: parent
                    radius: 4
                    color: segment.shownInk
                    opacity: tab.current ? 1 : tabArea.containsMouse ? 0.16 : 0

                    Behavior on opacity {
                        NumberAnimation { duration: 150 }
                    }
                }

                Label {
                    id: label

                    anchors.centerIn: parent
                    text: root.label(tab.modelData)
                    textFormat: Text.PlainText
                    color: tab.current ? segment.shown : segment.shownInk
                    opacity: tab.current || tab.modelData.populated ? 1 : root.settings.emptyOpacity
                }

                MouseArea {
                    id: tabArea

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.activate(tab.modelData.key)
                }
            }
        }

        // The layout, after a thin chevron
        Chevron {
            anchors.verticalCenter: parent.verticalCenter
            visible: layout.visible
            color: segment.shownInk
            opacity: 0.55
        }

        Item {
            id: layout

            readonly property bool turns: root.manager === "glazewm"

            visible: root.layoutText !== ""
            width: layoutLabel.implicitWidth + 2 * root.settings.tabPadding
            height: Math.max(18, segment.span - 6)
            anchors.verticalCenter: parent.verticalCenter
            Accessible.role: turns ? Accessible.Button : Accessible.StaticText
            Accessible.name: root.layoutText

            Rectangle {
                anchors.fill: parent
                radius: 4
                color: root.layoutAlert ? Powerline.scheme.warning : segment.shownInk
                opacity: root.layoutAlert ? 1 : layoutArea.containsMouse && layout.turns ? 0.16 : 0

                Behavior on opacity {
                    NumberAnimation { duration: 150 }
                }
            }

            Label {
                id: layoutLabel

                anchors.centerIn: parent
                text: root.layoutText
                textFormat: Text.PlainText
                color: root.layoutAlert ? Powerline.scheme.base : segment.shownInk
                opacity: root.layoutAlert ? 1 : root.settings.layoutOpacity
            }

            MouseArea {
                id: layoutArea

                anchors.fill: parent
                enabled: layout.turns
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (root.glazeModes?.active)
                        root.glazeModes.disableBindingMode()
                    else
                        root.glazeTiling?.toggleTilingDirection()
                }
            }
        }
    }
}
