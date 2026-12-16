pragma ComponentBehavior: Bound

// A copy of YASB's Memory widget with a neo-brutalist popup. Delete this folder to get YASB's own back.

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
    id: memory

    component PopupIcons: QtObject {
        property string pin
        property string unpin
    }

    component Settings: QtObject {
        required property Theme theme

        // Label placeholders: {virtual_mem_percent} and {swap_mem_percent} in %; sizes such as 8.0G: {virtual_mem_used}
        // {virtual_mem_free} (the same as {virtual_mem_avail}) {virtual_mem_total} {virtual_mem_cached} {swap_mem_used}
        // {swap_mem_free} {swap_mem_total}, and {virtual_mem_outof} for used / total. :.0f after a name sets the decimals,
        // as {virtual_mem_percent:.0f}. Right-click shows the alternate label.
        property string label: "{virtual_mem_percent:.0f}%"
        property string alternateLabel: "{virtual_mem_free}/{virtual_mem_total}"
        property int updateInterval: 5000
        property color graphColor: theme.colors.accent
        // Square grid lines behind the graph
        property bool graphGrid: true
        // The glyph in front of the text, drawn in iconFont and the text colour; "" for none
        property string icon: "\ueea0"
        property int iconSize: theme.bar.iconFont.pixelSize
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
        theme: memory.theme
    }

    property bool showAlternate: false
    readonly property string text: format(showAlternate ? settings.alternateLabel : settings.label)
    property list<real> history: []

    readonly property bool dark: theme.dark
    readonly property string edge: bar.edge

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

    function popupSize(bytes: real): string {
        if (Math.abs(bytes) === 1)
            return "1 Byte"
        if (Math.abs(bytes) < 1024)
            return `${Math.trunc(bytes)} Bytes`
        const units = ["KB", "MB", "GB", "TB", "PB", "EB", "ZB", "YB"]
        let unit = 1024
        let index = 0
        while (index < units.length - 1 && Math.abs(bytes) >= unit * 1024) {
            unit *= 1024
            ++index
        }
        return `${(bytes / unit).toFixed(1)} ${units[index]}`
    }

    function size(bytes: real, decimals: int): string {
        if (Math.abs(bytes) < 1024)
            return `${Math.trunc(bytes)}B`
        const units = "KMGTPEZY"
        let unit = 1024
        let index = 0
        while (index < units.length - 1 && Math.abs(bytes) >= unit * 1024) {
            unit *= 1024
            ++index
        }
        return `${(bytes / unit).toFixed(decimals)}${units[index]}`
    }

    function format(template: string): string {
        const data = monitor.data
        const sizes = {
            virtual_mem_used: data.virtual.used,
            virtual_mem_free: data.virtual.free,
            virtual_mem_avail: data.virtual.available,
            virtual_mem_total: data.virtual.total,
            virtual_mem_cached: data.cached_bytes,
            swap_mem_used: data.swap.used,
            swap_mem_free: data.swap.free,
            swap_mem_total: data.swap.total
        }
        const percents = { virtual_mem_percent: data.virtual.percent, swap_mem_percent: data.swap.percent }
        return template.replace(/\{((?:virtual|swap)_mem_\w+)(?::\.(\d+)f)?\}/g, (match, name, decimals) => {
            const places = decimals === undefined ? 1 : Number(decimals)
            if (sizes[name] !== undefined)
                return size(sizes[name], places)
            if (percents[name] !== undefined)
                return decimals === undefined ? String(percents[name]) : percents[name].toFixed(places)
            if (name === "virtual_mem_outof")
                return `${size(data.virtual.used, places)} / ${size(data.virtual.total, places)}`
            return match
        })
    }

    function placePopup() {
        popup.place(memory, edge, settings.popupGap, "center")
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

    MemoryMonitor {
        id: monitor

        updateInterval: memory.settings.updateInterval
        onDataChanged: memory.history = [...memory.history, monitor.data.virtual.percent].slice(-60)
    }

    Connections {
        target: memory.Window.window
        function onVisibleChanged() {
            if (!memory.Window.window?.visible)
                popup.hide()
        }
        function onXChanged() { if (popup.visible && !popup.pinned) memory.placePopup() }
        function onYChanged() { if (popup.visible && !popup.pinned) memory.placePopup() }
    }

    Row {
        id: row

        height: parent.height
        spacing: 4

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: memory.settings.icon !== ""
            text: memory.settings.icon
            color: memory.settings.textColor
            font.family: memory.settings.iconFont.family
            font.weight: memory.settings.iconFont.weight
            font.variableAxes: memory.settings.iconFont.variableAxes
            font.pixelSize: memory.settings.iconSize
        }

        Label {
            objectName: "label"
            anchors.verticalCenter: parent.verticalCenter
            visible: text !== ""
            text: memory.text
            textFormat: Text.PlainText
            color: memory.settings.textColor
            font: memory.settings.font
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton)
                memory.togglePopup()
            else
                memory.showAlternate = !memory.showAlternate
        }
    }

    readonly property Look look: Look {
        theme: memory.theme
    }

    BackdropPopup {
        id: popup
        property real reveal: 0
        readonly property var stats: {
            const data = monitor.data
            return [
                ["In use", memory.popupSize(data.virtual.used)],
                ["All memory", memory.popupSize(data.virtual.total)],
                ["Cached", memory.popupSize(data.cached_bytes)],
                ["Available", memory.popupSize(data.virtual.available)],
                ["Swap used", memory.popupSize(data.swap.used)],
                ["Utilization", `${data.virtual.percent.toFixed(0)}%`]
            ]
        }
        objectName: "menu"
        title: "Memory"
        width: memory.settings.popupWidth + memory.look.shadow
        height: cards.implicitHeight + memory.look.shadow
        anchor: memory
        font: memory.settings.popupFont
        theme: memory.theme
        backdropItem: surface
        enter: NumberAnimation { target: popup; property: "reveal"; to: 1; duration: memory.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: popup; property: "reveal"; to: 0; duration: memory.settings.popupCloseDuration; easing.type: Easing.InCubic }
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

                width: memory.settings.popupWidth
                spacing: 14

                Card {
                    look: memory.look
                    width: parent.width
                    spacing: 12

                    Item {
                        width: parent.width
                        height: 32

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 44
                            text: "Memory usage"
                            font: memory.look.titleFont
                            color: memory.look.text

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
                            look: memory.look
                            glyph: popup.pinned ? memory.settings.popupIcons.unpin : memory.settings.popupIcons.pin
                            fill: popup.pinned ? memory.look.accent : memory.look.face
                            Accessible.name: popup.pinned ? "Unpin this window" : "Pin this window"
                            onClicked: popup.pinned = !popup.pinned
                        }
                    }

                    Row {
                        spacing: 12

                        Text {
                            text: `${monitor.data.virtual.percent.toFixed(0)}%`
                            font: memory.look.bigFont
                            color: memory.look.text
                        }

                        Tag {
                            anchors.verticalCenter: parent.verticalCenter
                            look: memory.look
                            fill: memory.look.yellow
                            label: `${memory.popupSize(monitor.data.virtual.used)} used`
                        }
                    }

                    Graph {
                        width: parent.width
                        look: memory.look
                        history: memory.history
                    }
                }

                Card {
                    look: memory.look
                    width: parent.width

                    Grid {
                        width: parent.width - 3
                        columns: 2
                        spacing: 10

                        Repeater {
                            model: popup.stats.length

                            delegate: Tile {
                                required property int index

                                look: memory.look
                                width: (parent.width - 10) / 2
                                fill: [memory.look.green, memory.look.purple, memory.look.pink, memory.look.accent, memory.look.yellow, memory.look.coral][index]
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
