pragma ComponentBehavior: Bound

// A copy of YASB's Cpu widget with a neo-brutalist popup. Delete this folder to get YASB's own back.

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Shapes
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../BrutKit"

Item {
    id: cpu

    component PopupIcons: QtObject {
        property string pin
        property string unpin
    }

    component Settings: QtObject {
        required property Theme theme

        // Label placeholders: {info[percent][total]} and {info[percent][core]} (every core, space-separated) in %,
        // {info[freq][current]} and {info[freq][max]} (base) in MHz, {info[cores][physical]} {info[cores][total]}.
        // :.2f after a name gives two decimals, as {info[freq][current]:.2f}. Right-click shows the alternate label.
        property string label: "{info[percent][total]:.0f}%"
        property string alternateLabel: "CPU: {info[percent][total]}% | freq: {info[freq][current]:.2f} MHz"
        property int updateInterval: 2000
        property color graphColor: theme.colors.accent
        // Square grid lines behind the graph
        property bool graphGrid: true
        // The glyph in front of the text, drawn in iconFont and the text colour; "" for none
        property string icon: "\ueea1"
        property int iconSize: theme.bar.iconFont.pixelSize
        // Hotkey that opens the popup, such as "alt+shift+c"
        property string hotkey: ""
        property int popupWidth: 400
        // Text on the bar takes the theme's colour, and labels the bar's font; parts set in font replace the bar's
        property color textColor: theme.colors.textOnAccent
        property font font
        // Glyphs take the theme's icon font, each part unless the widget file sets it
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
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
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color popupTertiaryTextColor: theme.colors.textTertiary
        property color popupCardColor: theme.colors.card
        property color popupCardBorderColor: theme.colors.cardBorder
        property font popupTitleFont
        popupTitleFont.family: theme.popup.font.family
        popupTitleFont.pixelSize: 16
        popupTitleFont.weight: 600
        readonly property PopupIcons popupIcons: PopupIcons {
            pin: "\ue840"
            unpin: "\ue77a"
        }
        property font popupIconFont
        popupIconFont.family: theme.popup.iconFont.family
        popupIconFont.weight: theme.popup.iconFont.weight
        popupIconFont.variableAxes: theme.popup.iconFont.variableAxes
        // The pin glyph, and each stat's value under its name
        property int popupIconSize: 14
        property font valueFont
        valueFont.family: theme.popup.font.family
        valueFont.pixelSize: 20
        valueFont.weight: 700
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: cpu.theme
    }

    property bool showAlternate: false
    readonly property string text: format(showAlternate ? settings.alternateLabel : settings.label)
    property list<real> history: []

    readonly property bool dark: theme.dark
    readonly property string edge: bar.edge

    function format(template: string): string {
        return template.replace(/\{info\[(percent|freq|cores)\]\[(\w+)\](?::\.(\d+)f)?\}/g, (match, group, key, decimals) => {
            const values = monitor.data[group]
            if (!Object.prototype.hasOwnProperty.call(values, key))
                return match
            const value = values[key]
            const show = number => decimals === undefined ? String(number) : number.toFixed(Number(decimals))
            return typeof value === "number" ? show(value) : Array.from(value, show).join(" ")
        })
    }

    function spline(points: var): string {
        if (points.length < 2)
            return ""
        let path = `M ${points[0].x} ${points[0].y}`
        const last = points.length - 1
        for (let index = 0; index < last; ++index) {
            const p0 = points[Math.max(0, index - 1)]
            const p1 = points[index]
            const p2 = points[index + 1]
            const p3 = points[Math.min(last, index + 2)]
            const low = Math.min(p1.y, p2.y)
            const high = Math.max(p1.y, p2.y)
            const y1 = Math.max(low, Math.min(p1.y + (p2.y - p0.y) * 0.2, high))
            const y2 = Math.max(low, Math.min(p2.y - (p3.y - p1.y) * 0.2, high))
            path += ` C ${p1.x + (p2.x - p0.x) * 0.2} ${y1} ${p2.x - (p3.x - p1.x) * 0.2} ${y2} ${p2.x} ${p2.y}`
        }
        return path
    }

    function placePopup() {
        popup.place(cpu, edge, settings.popupGap, "center")
    }

    function togglePopup() {
        if (popup.visible)
            popup.close()
        else {
            placePopup()
            popup.open()
        }
    }

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    Component.onDestruction: popup.hide()

    CpuMonitor {
        id: monitor

        updateInterval: cpu.settings.updateInterval
        onDataChanged: cpu.history = [...cpu.history, monitor.data.percent.total].slice(-60)
    }

    Connections {
        target: cpu.Window.window
        function onVisibleChanged() {
            if (!cpu.Window.window?.visible)
                popup.hide()
        }
        function onXChanged() { if (popup.visible && !popup.pinned) cpu.placePopup() }
        function onYChanged() { if (popup.visible && !popup.pinned) cpu.placePopup() }
    }

    Row {
        id: row

        height: parent.height
        spacing: 4

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: cpu.settings.icon !== ""
            text: cpu.settings.icon
            color: cpu.settings.textColor
            font.family: cpu.settings.iconFont.family
            font.weight: cpu.settings.iconFont.weight
            font.variableAxes: cpu.settings.iconFont.variableAxes
            font.pixelSize: cpu.settings.iconSize
        }

        Label {
            objectName: "label"
            anchors.verticalCenter: parent.verticalCenter
            visible: text !== ""
            text: cpu.text
            textFormat: Text.PlainText
            color: cpu.settings.textColor
            font: cpu.settings.font
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton)
                cpu.togglePopup()
            else
                cpu.showAlternate = !cpu.showAlternate
        }
    }

    Hotkey {
        keys: cpu.settings.hotkey
        onActivated: cpu.togglePopup()
    }

    readonly property Look look: Look {
        theme: cpu.theme
    }

    BackdropPopup {
        id: popup
        property real reveal: 0
        readonly property var stats: {
            const data = monitor.data
            return [
                ["Frequency", `${data.freq.current.toFixed(0)} MHz`],
                ["Max frequency", `${data.freq.max.toFixed(0)} MHz`],
                ["Cores (P / L)", `${data.cores.physical} / ${data.cores.total}`],
                ["Usage", `${data.percent.total.toFixed(0)}%`]
            ]
        }
        objectName: "menu"
        title: "CPU"
        width: cpu.settings.popupWidth + cpu.look.shadow
        height: cards.implicitHeight + cpu.look.shadow
        anchor: cpu
        font: cpu.settings.popupFont
        theme: cpu.theme
        backdropItem: surface
        enter: NumberAnimation { target: popup; property: "reveal"; to: 1; duration: cpu.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: popup; property: "reveal"; to: 0; duration: cpu.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onVisibleChanged: {
            if (!visible) {
                reveal = 0
                pinned = false
            }
        }

        Item {
            id: surface

            anchors.fill: parent
            opacity: popup.reveal
            transform: Translate { y: (1 - popup.reveal) * -10 }

            Column {
                id: cards

                width: cpu.settings.popupWidth
                spacing: 14

                Card {
                    look: cpu.look
                    width: parent.width
                    spacing: 12

                    Item {
                        width: parent.width
                        height: 32

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 44
                            text: "CPU usage"
                            font: cpu.look.titleFont
                            color: cpu.look.text

                            // A pinned popup moves by its title
                            MouseArea {
                                property point grab

                                anchors.fill: parent
                                enabled: popup.pinned
                                cursorShape: popup.pinned ? Qt.SizeAllCursor : Qt.ArrowCursor
                                onPressed: mouse => grab = Qt.point(popup.x - mapToGlobal(mouse.x, mouse.y).x,
                                    popup.y - mapToGlobal(mouse.x, mouse.y).y)
                                onPositionChanged: mouse => {
                                    const at = mapToGlobal(mouse.x, mouse.y)
                                    popup.x = at.x + grab.x
                                    popup.y = at.y + grab.y
                                }
                            }
                        }

                        Raised {
                            anchors.right: parent.right
                            anchors.rightMargin: 3
                            look: cpu.look
                            glyph: popup.pinned ? cpu.settings.popupIcons.unpin : cpu.settings.popupIcons.pin
                            fill: popup.pinned ? cpu.look.accent : cpu.look.face
                            Accessible.name: popup.pinned ? "Unpin this window" : "Pin this window"
                            onClicked: popup.pinned = !popup.pinned
                        }
                    }

                    Row {
                        spacing: 12

                        Text {
                            text: `${monitor.data.percent.total.toFixed(0)}%`
                            font: cpu.look.bigFont
                            color: cpu.look.text
                        }

                        Tag {
                            anchors.verticalCenter: parent.verticalCenter
                            look: cpu.look
                            fill: cpu.look.yellow
                            label: `${(monitor.data.freq.current / 1000).toFixed(1)} GHz`
                        }
                    }

                    Graph {
                        width: parent.width
                        look: cpu.look
                        history: cpu.history
                    }
                }

                Card {
                    look: cpu.look
                    width: parent.width

                    Grid {
                        width: parent.width - 3
                        columns: 2
                        spacing: 10

                        Repeater {
                            model: popup.stats.length

                            delegate: Tile {
                                required property int index

                                look: cpu.look
                                width: (parent.width - 10) / 2
                                fill: [cpu.look.green, cpu.look.purple, cpu.look.pink, cpu.look.accent, cpu.look.yellow, cpu.look.coral][index]
                                label: popup.stats[index][0]
                                value: popup.stats[index][1]
                            }
                        }
                    }
                }
            }
        }
    }
}
