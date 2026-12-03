pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Yasb
import Yasb.Bar
import Yasb.Themes

// komorebi workspaces as pills instead of numbers or names: the workspace the monitor shows is a long pill in the
// accent colour, workspaces with windows are short pills and empty ones are dots. Click a pill to switch to it.
// The active pill grows to hold the icons of its windows; click an icon to focus that window.
// Add  KomorebiPills  to a bar's widgets in config.yaml
Item {
    id: root

    required property BarBase bar
    readonly property Theme theme: bar.theme
    // Shown while komorebi is not running; empty hides the widget then
    property string offlineLabel: ""
    property bool hideEmptyWorkspaces: false
    // Scroll over the widget to switch workspaces: down for the next one, up for the previous one
    property bool enableScrollSwitching: true
    property bool reverseScrollDirection: false
    // The workspace's name, or its number when komorebi has no name for it, while the pointer rests on a pill
    property bool tooltip: false
    // Length of each pill along the bar, in pixels: the active workspace, one with windows, an empty one
    property int activeLength: 32
    property int populatedLength: 12
    property int emptyLength: 12
    // Thickness of the pills across the bar, in pixels; the active pill is thick enough for its icons
    property int pillThickness: 12
    readonly property int activeThickness: showAppIcons ? iconSize + 2 * iconPadding : pillThickness
    // Space between pills, and between the pills and the container's edges, in pixels
    property int spacing: 6
    property int crossPadding: 6
    // The rounded box behind all the pills; transparent hides it
    property color containerColor: theme.colors.card
    // How much a pressed pill shrinks, 1 for not at all
    property real pressScale: 0.85
    // How long a pill takes to stretch or change colour, in milliseconds; 0 turns the animation off
    property int animationDuration: 320
    property color activeColor: theme.colors.accent
    property color activeHoveredColor: Qt.lighter(activeColor, 1.2)
    property color populatedColor: Qt.alpha(activeColor, 0.85)
    property color emptyColor: theme.colors.border
    property color hoveredColor: activeColor
    // Icons of the active workspace's windows inside its pill
    property bool showAppIcons: true
    property int iconSize: 16
    property int iconSpacing: 6
    // Space between the icons and the pill's sides, and between the icons and its ends, in pixels
    property int iconPadding: 2
    property int iconEndPadding: 8
    // At most this many icons, 0 for no limit; one icon per app when hideDuplicates is on
    property int maxIcons: 0
    property bool hideDuplicates: false

    readonly property bool dark: bar ? bar.dark : Application.styleHints.colorScheme === Qt.ColorScheme.Dark
    readonly property string edge: bar?.edge ?? "top"
    readonly property bool vertical: bar?.vertical ?? false
    property color textColor: theme.colors.text
    property font font
    font.family: theme.bar.font.family
    font.pixelSize: theme.bar.font.pixelSize
    font.weight: theme.bar.font.weight

    readonly property bool shown: workspaceModel.connected || offlineLabel !== ""
    // The workspace clicked or scrolled to stretches at once. komorebi reports the switch a moment later, and until
    // then the old workspace would still look active
    property int switchingTo: -1
    readonly property int activeIndex: (workspaceModel.workspaces.find(
        workspace => switchingTo >= 0 ? workspace.index === switchingTo : workspace.active) ?? null)?.index ?? -1
    property real scrolled: 0
    property AbstractButton hoveredPill: null

    implicitWidth: !shown ? 0 : workspaceModel.connected ? pills.implicitWidth : offline.implicitWidth
    implicitHeight: !shown ? 0 : workspaceModel.connected ? pills.implicitHeight : offline.implicitHeight
    visible: shown

    function nameOf(workspace: var): string {
        return workspace.name || String(workspace.index + 1)
    }

    function switchTo(index: int) {
        if (index === activeIndex)
            return
        switchingTo = index
        switchTimeout.restart()
        workspaceModel.activateWorkspace(index)
    }

    SystemPalette {
        id: system
    }

    KomorebiWorkspacesModel {
        id: workspaceModel
        screenName: root.bar?.screenName ?? ""
        appIcons: ({ enabledActive: root.showAppIcons, maxIcons: root.maxIcons, hideDuplicates: root.hideDuplicates })
    }

    // Only to focus a window when its icon is clicked
    TaskbarApps {
        id: apps
    }

    Connections {
        target: workspaceModel

        function onDataChanged() {
            if (!workspaceModel.connected || workspaceModel.workspaces[root.switchingTo]?.active)
                root.switchingTo = -1
        }
    }

    Timer {
        id: switchTimeout
        // komorebi didn't switch, so the workspace it shows is active again
        interval: 1500
        onTriggered: root.switchingTo = -1
    }

    Text {
        id: offline
        anchors.verticalCenter: parent.verticalCenter
        visible: !workspaceModel.connected && root.shown
        text: root.offlineLabel
        textFormat: Text.PlainText
        color: root.textColor
        font: root.font
    }

    Rectangle {
        anchors.fill: pills
        visible: pills.visible
        radius: Math.min(width, height) / 2
        color: root.containerColor
    }

    Flow {
        id: pills
        anchors.verticalCenter: root.vertical ? undefined : parent.verticalCenter
        anchors.horizontalCenter: root.vertical ? parent.horizontalCenter : undefined
        flow: root.vertical ? Flow.TopToBottom : Flow.LeftToRight
        visible: workspaceModel.connected
        // With each pill's spacing / 2, the ends get the same room as the sides
        topPadding: root.vertical ? root.crossPadding - root.spacing / 2 : 0
        bottomPadding: topPadding
        leftPadding: root.vertical ? 0 : root.crossPadding - root.spacing / 2
        rightPadding: leftPadding

        Repeater {
            model: workspaceModel.workspaces

            delegate: AbstractButton {
                id: pill

                required property var modelData
                readonly property bool active: modelData.index === root.activeIndex
                readonly property var icons: active && root.showAppIcons ? modelData.icons ?? [] : []
                readonly property int iconExtent: icons.length === 0 ? 0
                    : icons.length * root.iconSize + (icons.length - 1) * root.iconSpacing + 2 * root.iconEndPadding
                readonly property int length: active ? Math.max(root.activeLength, iconExtent)
                    : modelData.populated ? root.populatedLength : root.emptyLength
                readonly property int thickness: active ? root.activeThickness : root.pillThickness
                // Every pill takes the active one's room across the bar, so they all line up on its center
                readonly property real crossInset: root.crossPadding + (root.activeThickness - thickness) / 2

                objectName: "workspace-" + modelData.index
                visible: !root.hideEmptyWorkspaces || active || modelData.populated
                leftPadding: root.vertical ? crossInset : root.spacing / 2
                rightPadding: leftPadding
                topPadding: root.vertical ? root.spacing / 2 : crossInset
                bottomPadding: topPadding
                hoverEnabled: true
                background: null
                Accessible.name: qsTr("Workspace %1").arg(root.nameOf(modelData))
                Accessible.checkable: true
                Accessible.checked: active
                onClicked: root.switchTo(modelData.index)
                onHoveredChanged: {
                    if (hovered)
                        root.hoveredPill = pill
                    else if (root.hoveredPill === pill)
                        root.hoveredPill = null
                }
                Component.onDestruction: {
                    if (root.hoveredPill === pill)
                        root.hoveredPill = null
                }

                HoverHandler {
                    cursorShape: Qt.PointingHandCursor
                }

                contentItem: Rectangle {
                    implicitWidth: root.vertical ? pill.thickness : pill.length
                    implicitHeight: root.vertical ? pill.length : pill.thickness
                    radius: Math.min(width, height) / 2
                    clip: true
                    color: pill.active ? (pill.hovered ? root.activeHoveredColor : root.activeColor)
                        : pill.hovered ? root.hoveredColor
                        : pill.modelData.populated ? root.populatedColor : root.emptyColor
                    scale: pill.pressed ? root.pressScale : 1

                    Flow {
                        anchors.centerIn: parent
                        flow: root.vertical ? Flow.TopToBottom : Flow.LeftToRight
                        spacing: root.iconSpacing
                        opacity: pill.icons.length > 0 ? 1 : 0

                        Behavior on opacity {
                            enabled: root.animationDuration > 0
                            NumberAnimation { duration: root.animationDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.2, 0, 0, 1, 1, 1] }
                        }

                        Repeater {
                            model: pill.icons

                            delegate: Image {
                                id: icon

                                required property var modelData

                                width: root.iconSize
                                height: root.iconSize
                                sourceSize: Qt.size(root.iconSize, root.iconSize)
                                source: modelData.source
                                smooth: true
                                asynchronous: true

                                TapHandler {
                                    onTapped: apps.focus(icon.modelData.hwnd)
                                }
                            }
                        }
                    }

                    // Both axes animate: the active pill stretches along the bar and thickens to fit its icons
                    Behavior on implicitWidth {
                        enabled: root.animationDuration > 0
                        NumberAnimation {
                            duration: root.animationDuration
                            easing.type: Easing.BezierSpline; easing.bezierCurve: [0.42, 1.67, 0.21, 0.9, 1, 1]
                        }
                    }
                    Behavior on implicitHeight {
                        enabled: root.animationDuration > 0
                        NumberAnimation {
                            duration: root.animationDuration
                            easing.type: Easing.BezierSpline; easing.bezierCurve: [0.42, 1.67, 0.21, 0.9, 1, 1]
                        }
                    }
                    Behavior on color {
                        enabled: root.animationDuration > 0
                        ColorAnimation { duration: root.animationDuration * 0.6; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.2, 0, 0, 1, 1, 1] }
                    }
                    Behavior on scale {
                        enabled: root.animationDuration > 0
                        NumberAnimation { duration: 140; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.2, 0, 0, 1, 1, 1] }
                    }
                }
            }
        }
    }

    ToolTip {
        parent: root.hoveredPill ?? root
        popupType: Popup.Window
        visible: root.tooltip && root.hoveredPill !== null && !root.hoveredPill.pressed
        delay: 400
        text: root.hoveredPill ? root.nameOf(root.hoveredPill.modelData) : ""
        x: root.edge === "left" ? parent.width + 6 : root.edge === "right" ? -implicitWidth - 6
            : (parent.width - implicitWidth) / 2
        y: root.edge === "bottom" ? -implicitHeight - 6 : root.vertical ? (parent.height - implicitHeight) / 2
            : parent.height + 6
    }

    WheelHandler {
        enabled: root.enableScrollSwitching && workspaceModel.connected
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            // A touchpad scrolls in small steps, which add up to one workspace per mouse wheel notch
            root.scrolled += event.angleDelta.y || event.angleDelta.x
            if (Math.abs(root.scrolled) < 120)
                return
            const delta = root.reverseScrollDirection ? -root.scrolled : root.scrolled
            root.scrolled = 0
            // From the workspace shown as active, so each notch moves one on before komorebi has caught up.
            // Up goes to the previous workspace and down to the next, both wrapping around
            const count = workspaceModel.workspaces.length
            if (root.activeIndex >= 0)
                root.switchTo((root.activeIndex + (delta > 0 ? count - 1 : 1)) % count)
        }
    }
}
