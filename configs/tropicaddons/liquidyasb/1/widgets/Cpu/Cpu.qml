pragma ComponentBehavior: Bound

import "../_optical/PrismStrings.js" as Strings
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Shapes
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../_optical" as Glass

Item {
    id: cpu
    FontLoader { id: roundedFont; source: Qt.resolvedUrl("../../assets/MaterialSymbolsRounded.ttf") }
    readonly property bool useRounded: roundedFont.status === FontLoader.Ready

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
        property color textColor: theme.colors.text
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
    readonly property bool reducedMotion: bar?.reducedMotion === true || Qt.styleHints.accessibility?.motionPreference === 1 || Environment.value("PRISM_REDUCED_MOTION") === "1"
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: cpu.theme

        iconFont.family: useRounded ? roundedFont.name : "Segoe Fluent Icons"
        iconSize: useRounded ? 17 : 15
        icon: useRounded ? "\ue322" : "\ueea1"
        label: "{info[percent][total]:.0f}%"
        updateInterval: 1000
        textColor: theme.colors.text
        graphColor: theme.colors.accent
        popupWidth: 374
    }

    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: Strings.tr("CPU usage: %1").arg(cpu.text)
    Accessible.description: Strings.tr("Open or close usage details")
    Accessible.onPressAction: cpu.togglePopup()
    Keys.onReturnPressed: cpu.togglePopup()
    Keys.onEnterPressed: cpu.togglePopup()
    Keys.onSpacePressed: cpu.togglePopup()
    Rectangle {
        anchors.fill: parent
        visible: cpu.activeFocus
        radius: height / 2
        color: "transparent"
        border.width: 1
        border.color: cpu.theme.colors.text
        Accessible.ignored: true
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

    BackdropPopup {
        id: popup
        property real reveal: 0
        readonly property var stats: {
            const data = monitor.data
            return [
                [Strings.tr("Logical processors"), String(data.cores.total)],
                [Strings.tr("Current frequency"), `${data.freq.current.toFixed(0)} MHz`],
                [Strings.tr("Physical cores"), String(data.cores.physical)],
                [Strings.tr("Maximum frequency"), `${data.freq.max.toFixed(0)} MHz`]
            ]
        }
        objectName: "menu"
        title: "CPU"
        width: cpu.settings.popupWidth
        height: popupContent.implicitHeight
        anchor: cpu
        font: cpu.settings.popupFont
        theme: cpu.theme

        backdropItem: surface
        enter: NumberAnimation { target: popup; property: "reveal"; to: 1; duration: cpu.reducedMotion ? 0 : cpu.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: popup; property: "reveal"; to: 0; duration: cpu.reducedMotion ? 0 : cpu.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onVisibleChanged: {
            // Normal popup use is intentionally not logged.
            if (!visible) {
                reveal = 0
                pinned = false
            }
        }

        Rectangle {
            id: surface
            anchors.fill: parent
            radius: cpu.settings.popupRadius
            color: cpu.settings.popupColor
            border.width: 1
            border.color: cpu.settings.popupBorderColor
            opacity: popup.reveal
            scale: 0.90 + popup.reveal * 0.10
            transformOrigin: cpu.edge === "bottom" ? Item.Bottom : Item.Top

            Glass.UsagePanel { systemReducedMotion: cpu.reducedMotion; 
                id: popupContent
                width: parent.width
                theme: cpu.theme
                heading: Strings.tr("CPU usage")
                subheading: Strings.tr("Processor performance")
                usage: monitor.data.percent.total
                samples: cpu.history
                metrics: popup.stats
                pinned: popup.pinned
                onTogglePin: popup.pinned = !popup.pinned
                onDragBy: (dx,dy) => { popup.x += dx; popup.y += dy }
            }
            Glass.PopupLight { systemReducedMotion: cpu.reducedMotion; }
        }
    }
}