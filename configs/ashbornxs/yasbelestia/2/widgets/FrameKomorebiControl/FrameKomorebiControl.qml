pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Themes

// komorebi's state as a live drawing of the active workspace's layout on the bar: the accent colour while it runs, the warning colour while paused and the
// critical colour while stopped. Its version, workspace layout and buttons to start, stop, reload and pause it show in
// the bar's shared panel (Popout.qml, via `property Component popout`).
Item {
    id: control

    required property BarBase bar
    readonly property Theme theme: bar.theme

    // The icon is a small drawing of the active workspace's layout, one tile per window (up to maxTiles)
    property int iconSize: 18
    property int maxTiles: 4
    // Arguments after komorebic for each button; --whkd also starts or stops whkd with komorebi
    property list<string> startArgs: ["start", "--whkd"]
    property list<string> stopArgs: ["stop", "--whkd"]
    property list<string> reloadArgs: ["reload-configuration"]
    property list<string> pauseArgs: ["toggle-pause"]
    property color runningColor: theme.colors.accent
    property color pausedColor: theme.colors.warning
    property color stoppedColor: theme.colors.critical
    property color textColor: theme.colors.text
    property color secondaryColor: theme.colors.textSecondary
    property font popupFont
    popupFont.family: theme.popup.font.family
    popupFont.pixelSize: 12

    readonly property bool running: komorebi.connected
    readonly property color stateColor: !running ? stoppedColor : komorebi.paused ? pausedColor : runningColor
    readonly property string stateText: !running ? qsTr("Stopped") : komorebi.paused ? qsTr("Paused") : qsTr("Running")
    readonly property var activeWorkspace: komorebi.workspaces.find(workspace => workspace.active) ?? null
    // The layout is always drawn with at least three tiles so its shape shows; tiles without a window are faint
    readonly property int windowCount: activeWorkspace?.windowCount ?? 0
    readonly property var layoutTiles: tiles(activeWorkspace?.layout ?? "BSP",
        Math.max(3, Math.min(maxTiles, windowCount)), activeWorkspace?.monocle ?? false,
        activeWorkspace?.tile ?? true)

    // komorebi's layout as tiles [x, y, width, height] in a unit square, for count windows
    function tiles(layout: string, count: int, monocle: bool, tiling: bool): var {
        if (monocle)
            return [[0, 0, 1, 1]]
        if (!tiling)
            return [[0, 0, 0.62, 0.62], [0.38, 0.38, 0.62, 0.62]]
        const strip = (x, y, w, h, n, across) => Array.from({ length: n }, (_, i) =>
            across ? [x + i * w / n, y, w / n, h] : [x, y + i * h / n, w, h / n])
        switch (layout) {
        case "Columns":
        case "Scrolling":
            return strip(0, 0, 1, 1, count, true)
        case "Rows":
            return strip(0, 0, 1, 1, count, false)
        case "VerticalStack":
            return [[0, 0, 0.5, 1], ...strip(0.5, 0, 0.5, 1, count - 1, false)]
        case "RightMainVerticalStack":
            return [[0.5, 0, 0.5, 1], ...strip(0, 0, 0.5, 1, count - 1, false)]
        case "HorizontalStack":
            return [[0, 0, 1, 0.5], ...strip(0, 0.5, 1, 0.5, count - 1, true)]
        case "UltrawideVerticalStack":
            if (count === 2)
                return strip(0, 0, 1, 1, 2, true)
            return [[0.25, 0, 0.5, 1], [0, 0, 0.25, 1], ...strip(0.75, 0, 0.25, 1, count - 2, false)]
        case "Grid": {
            const columns = Math.ceil(Math.sqrt(count))
            const rows = Math.ceil(count / columns)
            return Array.from({ length: count }, (_, i) =>
                [(i % columns) / columns, Math.floor(i / columns) / rows, 1 / columns, 1 / rows])
        }
        default: {
            // BSP: each window halves what is left, side by side, then one over the other
            const result = []
            let area = [0, 0, 1, 1]
            for (let i = 0; i < count; i++) {
                if (i === count - 1) {
                    result.push(area)
                } else if (i % 2 === 0) {
                    result.push([area[0], area[1], area[2] / 2, area[3]])
                    area = [area[0] + area[2] / 2, area[1], area[2] / 2, area[3]]
                } else {
                    result.push([area[0], area[1], area[2], area[3] / 2])
                    area = [area[0], area[1] + area[3] / 2, area[2], area[3] / 2]
                }
            }
            return result
        }
        }
    }

    // The layout drawn at a size: rounded tiles in the state's colour that glide to their new places
    component LayoutIcon: Item {
        id: layoutIcon

        property real size: control.iconSize
        // The active workspace by default; the layout picker draws others
        property var shape: control.layoutTiles
        property int filled: control.windowCount
        property color tint: control.stateColor
        readonly property real gap: Math.max(1.5, size * 0.1)

        implicitWidth: size
        implicitHeight: size

        Repeater {
            model: control.maxTiles

            delegate: Rectangle {
                id: tile

                required property int index
                readonly property var area: layoutIcon.shape[index] ?? null

                x: (area ? area[0] : 0.5) * layoutIcon.size + layoutIcon.gap / 2
                y: (area ? area[1] : 0.5) * layoutIcon.size + layoutIcon.gap / 2
                width: area ? Math.max(1, area[2] * layoutIcon.size - layoutIcon.gap) : 0
                height: area ? Math.max(1, area[3] * layoutIcon.size - layoutIcon.gap) : 0
                radius: Math.max(1.5, layoutIcon.size * 0.12)
                color: layoutIcon.tint
                opacity: !area ? 0 : index < layoutIcon.filled ? 1 : 0.3

                Behavior on x {
                    NumberAnimation { duration: 380; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.42, 1.67, 0.21, 0.9, 1, 1] }
                }
                Behavior on y {
                    NumberAnimation { duration: 380; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.42, 1.67, 0.21, 0.9, 1, 1] }
                }
                Behavior on width {
                    NumberAnimation { duration: 380; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.42, 1.67, 0.21, 0.9, 1, 1] }
                }
                Behavior on height {
                    NumberAnimation { duration: 380; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.42, 1.67, 0.21, 0.9, 1, 1] }
                }
                Behavior on opacity {
                    NumberAnimation { duration: 200 }
                }
                Behavior on color {
                    ColorAnimation { duration: 200 }
                }
            }
        }
    }
    property string version: ""
    // The layouts the picker offers, as komorebi names them
    property list<string> layouts: ["BSP", "VerticalStack", "RightMainVerticalStack", "HorizontalStack",
        "UltrawideVerticalStack", "Columns", "Rows", "Grid", "Scrolling"]

    function run(args: list<string>) {
        command.command = ["komorebic", ...args]
        command.run()
    }

    property Component popout: Component {
        ColumnLayout {
            spacing: 10

            Component.onCompleted: versionCheck.run()

            RowLayout {
                spacing: 10

                LayoutIcon {
                    size: 28
                }

                ColumnLayout {
                    spacing: 0

                    Text {
                        text: "komorebi"
                        color: control.textColor
                        font.family: control.popupFont.family
                        font.pixelSize: 15
                        font.weight: 600
                    }

                    Text {
                        text: control.version || qsTr("Version unknown")
                        color: control.secondaryColor
                        font.family: control.popupFont.family
                        font.pixelSize: 11
                    }
                }
            }

            Text {
                text: control.stateText + (control.activeWorkspace ? ` · ${control.activeWorkspace.layout}` : "")
                color: control.stateColor
                font.family: control.popupFont.family
                font.pixelSize: 12
                font.weight: 600
            }

            // Layout picker: each layout drawn with three windows; a click gives it to the focused workspace
            GridLayout {
                Layout.alignment: Qt.AlignHCenter
                visible: control.running
                columns: 5
                columnSpacing: 4
                rowSpacing: 4

                Repeater {
                    model: control.layouts

                    delegate: Rectangle {
                        id: choice

                        required property string modelData
                        readonly property bool current: control.activeWorkspace?.layout === modelData
                            && !(control.activeWorkspace?.monocle ?? false)

                        implicitWidth: 34
                        implicitHeight: 34
                        radius: 10
                        color: current ? Qt.alpha(control.runningColor, 0.18) : choiceHover.hovered
                            ? control.theme.colors.controlHover : "transparent"

                        LayoutIcon {
                            anchors.centerIn: parent
                            size: 20
                            shape: control.tiles(choice.modelData, 3, false, true)
                            filled: 3
                            tint: choice.current ? control.runningColor : control.secondaryColor
                        }

                        HoverHandler {
                            id: choiceHover

                            cursorShape: Qt.PointingHandCursor
                        }

                        TapHandler {
                            enabled: !choice.current
                            // BSP is bsp, VerticalStack is vertical-stack
                            onTapped: control.run(["change-layout",
                                choice.modelData.replace(/([a-z])([A-Z])/g, "$1-$2").toLowerCase()])
                        }
                    }
                }
            }

            GridLayout {
                columns: 2
                columnSpacing: 6
                rowSpacing: 6

                Repeater {
                    model: [
                        { label: qsTr("Start"), args: control.startArgs, enabled: !control.running },
                        { label: qsTr("Stop"), args: control.stopArgs, enabled: control.running },
                        { label: qsTr("Reload"), args: control.reloadArgs, enabled: control.running },
                        { label: komorebi.paused ? qsTr("Resume") : qsTr("Pause"), args: control.pauseArgs,
                            enabled: control.running }
                    ]

                    delegate: Rectangle {
                        id: button

                        required property var modelData
                        readonly property bool usable: modelData.enabled && !command.running

                        Layout.fillWidth: true
                        implicitWidth: 92
                        implicitHeight: 30
                        radius: 8
                        color: !usable ? "transparent" : press.pressed ? control.theme.colors.controlPressed
                            : hover.hovered ? control.theme.colors.controlHover : control.theme.colors.control
                        border.width: 1
                        border.color: control.theme.colors.controlBorder
                        opacity: usable ? 1 : 0.45

                        Text {
                            anchors.centerIn: parent
                            text: button.modelData.label
                            color: control.textColor
                            font.family: control.popupFont.family
                            font.pixelSize: 12
                        }

                        HoverHandler {
                            id: hover

                            enabled: button.usable
                            cursorShape: Qt.PointingHandCursor
                        }

                        TapHandler {
                            id: press

                            enabled: button.usable
                            onTapped: control.run(button.modelData.args)
                        }
                    }
                }
            }
        }
    }

    // Hidden without komorebi: shown once it runs or komorebic answers
    readonly property bool installed: running || version !== ""

    implicitWidth: installed ? icon.implicitWidth : 0
    implicitHeight: installed ? icon.implicitHeight + 8 : 0
    visible: installed
    Component.onCompleted: versionCheck.run()

    KomorebiWorkspacesModel {
        id: komorebi

        screenName: control.bar?.screenName ?? ""
    }

    Process {
        id: command
    }

    Process {
        id: versionCheck

        command: ["komorebic", "--version"]
        onOutputChanged: control.version = output.split("\n")[0].trim()
    }

    LayoutIcon {
        id: icon

        anchors.centerIn: parent
    }
}
