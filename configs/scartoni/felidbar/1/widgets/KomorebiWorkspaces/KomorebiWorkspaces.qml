pragma ComponentBehavior: Bound

import QtQuick
import Yasb
import Yasb.Bar
import "../../components"
import "../../themes/ColorSchemes"

Item {
    id: root

    required property BarBase bar
    readonly property color emptyDotColor: Qt.tint(bar.theme.bar.background,
        Qt.alpha(bar.theme.colors.textSecondary, 0.75))
    readonly property color occupiedDotColor: Qt.tint(bar.theme.bar.background,
        Qt.alpha(bar.theme.colors.textSecondary, 0.85))
    readonly property string workspaceSource: workspaces.connected ? "komorebi"
        : ColorSchemes.options.workspaceVirtualDesktops ? "windows" : ""
    readonly property VirtualDesktops desktops: desktopLoader.item as VirtualDesktops
    readonly property var workspaceList: {
        if (workspaceSource === "komorebi")
            return workspaces.workspaces
        if (!desktops)
            return []
        const current = desktops.current
        return desktops.desktops.map(desktop => ({
            index: desktop.number - 1,
            name: desktop.name,
            active: desktop.number === current,
            populated: desktop.populated
        }))
    }
    readonly property var shownWorkspaces: ColorSchemes.options.hideEmptyWorkspaces
        ? workspaceList.filter(workspace => workspace.active || workspace.populated) : workspaceList
    readonly property int confirmedIndex: workspaceList.find(workspace => workspace.active)?.index ?? -1
    readonly property int activeIndex: switchingTo >= 0 ? switchingTo : confirmedIndex
    property int switchingTo: -1
    property real scrollDelta: 0

    implicitWidth: visible ? dots.implicitWidth : 0
    implicitHeight: visible ? (bar.vertical ? dots.implicitHeight : 30) : 0
    visible: shownWorkspaces.length > 0

    onWorkspaceSourceChanged: {
        switchTimeout.stop()
        switchingTo = -1
        scrollDelta = 0
    }

    onConfirmedIndexChanged: {
        if (confirmedIndex === switchingTo) {
            switchTimeout.stop()
            switchingTo = -1
        }
    }

    function switchWorkspace(index: int) {
        if (index === activeIndex)
            return
        switchingTo = index
        switchTimeout.restart()
        if (workspaceSource === "komorebi")
            workspaces.activateWorkspace(index)
        else
            desktops?.switchTo(index + 1)
    }

    KomorebiWorkspacesModel {
        id: workspaces
        screenName: root.bar.screenName
    }

    Loader {
        id: desktopLoader
        active: root.workspaceSource === "windows"
        sourceComponent: VirtualDesktops {}
    }

    Timer {
        id: switchTimeout
        interval: 1500
        onTriggered: root.switchingTo = -1
    }

    Grid {
        id: dots
        columns: root.bar.vertical ? 1 : Math.max(1, root.shownWorkspaces.length)
        anchors.left: root.bar.vertical ? undefined : parent.left
        anchors.horizontalCenter: root.bar.vertical ? parent.horizontalCenter : undefined
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Repeater {
            model: root.shownWorkspaces

            delegate: Item {
                id: pill
                required property var modelData
                readonly property bool active: modelData.index === root.activeIndex

                width: root.bar.vertical ? 26 : active ? 28 : 15
                height: root.bar.vertical ? (active ? 22 : 12) : Math.min(30, root.height)

                Behavior on width { NumberAnimation { duration: 180 } }

                Rectangle {
                    anchors.centerIn: parent
                    // Align the indicators optically with the neighboring bar glyphs.
                    anchors.verticalCenterOffset: root.bar.vertical ? 0 : 1
                    width: root.bar.vertical ? (pill.active ? 12 : 7)
                        : pill.active ? parent.width : mouse.containsMouse || pill.modelData.populated ? 11 : 7
                    height: root.bar.vertical ? (pill.active ? parent.height : mouse.containsMouse || pill.modelData.populated ? 11 : 7)
                        : pill.active ? 13 : 7
                    radius: height / 2
                    color: workspaceHover.color
                    Behavior on width { NumberAnimation { duration: 180 } }
                    Behavior on height { NumberAnimation { duration: 180 } }

                    BarIconHover {
                        id: workspaceHover
                        theme: root.bar.theme
                        baseColor: pill.active ? root.bar.theme.colors.accent
                            : pill.modelData.populated ? root.occupiedDotColor : root.emptyDotColor
                        hovered: mouse.containsMouse
                    }
                }

                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.switchWorkspace(pill.modelData.index)
                }

                BarInfoToolTip {
                    bar: root.bar
                    anchorItem: pill
                    hoverRequested: mouse.containsMouse && !mouse.pressed
                    tonalDetail: true
                    text: pill.modelData.name || ColorSchemes.translate("komorebi.workspaceNumber").arg(pill.modelData.index + 1)
                    detail: Number.isInteger(pill.modelData.windowCount) ? ColorSchemes.translate(
                        pill.modelData.windowCount === 1 ? "komorebi.oneWindow" : "komorebi.windowCount").arg(pill.modelData.windowCount)
                        : ""
                }
            }
        }
    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            root.scrollDelta += event.angleDelta.y || event.angleDelta.x
            const workspaces = root.shownWorkspaces
            if (Math.abs(root.scrollDelta) < 120 || workspaces.length < 2)
                return
            const direction = root.scrollDelta > 0 ? -1 : 1
            root.scrollDelta = 0
            const current = workspaces.findIndex(workspace => workspace.index === root.activeIndex)
            const start = current < 0 && direction < 0 ? 0 : current
            const next = (start + direction + workspaces.length) % workspaces.length
            root.switchWorkspace(workspaces[next].index)
        }
    }
}
