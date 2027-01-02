pragma ComponentBehavior: Bound

import "../_optical/LiquidStrings.js" as Strings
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
    id: memory
    FontLoader { id: roundedFont; source: Qt.resolvedUrl("../../assets/MaterialSymbolsRounded.ttf") }
    readonly property bool useRounded: roundedFont.status === FontLoader.Ready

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
    readonly property bool reducedMotion: bar?.reducedMotion === true || Qt.styleHints.accessibility?.motionPreference === 1 || Environment.value("LIQUIDYASB_REDUCED_MOTION") === "1"
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: memory.theme

        iconFont.family: useRounded ? roundedFont.name : "Segoe Fluent Icons"
        iconSize: useRounded ? 17 : 15
        icon: useRounded ? "\ue30d" : "\ueea0"
        label: Strings.tr("%1%").arg("{virtual_mem_percent:.0f}")
        updateInterval: 2000
        // Every digit as wide as the others, so what is beside it stays still
        font.features: ({ "tnum": 1 })
        textColor: theme.colors.text
        graphColor: theme.colors.accent
        popupWidth: 340
    }

    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: Strings.tr("Memory usage: %1").arg(memory.text)
    Accessible.description: Strings.tr("Open or close usage details")
    Accessible.onPressAction: memory.togglePopup()
    Keys.onReturnPressed: memory.togglePopup()
    Keys.onEnterPressed: memory.togglePopup()
    Keys.onSpacePressed: memory.togglePopup()
    Rectangle {
        anchors.fill: parent
        visible: memory.activeFocus
        radius: height / 2
        color: "transparent"
        border.width: 1
        border.color: memory.theme.colors.text
        Accessible.ignored: true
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

    function gigabytes(bytes: real): string { return (bytes/1073741824).toLocaleString(Qt.locale(), "f", 1) }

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
        return `${(bytes / unit).toLocaleString(Qt.locale(), "f", decimals)}${units[index]}`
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

    // A widget that is turned off measures nothing
    readonly property bool measuring: !bar.asleep && (!bar.prefs?.hidden?.includes("Memory") || popup.visible)
    onMeasuringChanged: if (!measuring && !bar.asleep) history = []
    QtObject {
        id: monitor
        readonly property var data: meter.item?.data ?? ({ virtual: { total: 0, available: 0, percent: 0, used: 0, free: 0 }, swap: { total: 0, used: 0, free: 0, percent: 0 }, cached_bytes: 0 })
    }
    Loader {
        id: meter
        active: memory.measuring
        sourceComponent: MemoryMonitor {
            updateInterval: memory.settings.updateInterval
            onDataChanged: memory.history = [...memory.history, data.virtual.percent].slice(-60)
        }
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
            // Room for two digits, so what is beside it stays still when 9% turns into 10%
            width: /^(%\d|\d\s?%)$/.test(text) ? Math.max(implicitWidth, twoDigits.implicitWidth) : implicitWidth
            // Measured as it is drawn: TextMetrics can come out narrower
            Text { id: twoDigits; visible: false; font: parent.font; text: Strings.tr("%1%").arg("00"); textFormat: Text.PlainText }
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
                memory.bar.showWidgetMenu(memory, "Memory", [
                    ["\ue8f4", Strings.tr("Change display"), () => { memory.showAlternate = !memory.showAlternate }]
                ])
        }
    }

    BackdropPopup {
        id: popup
        property real reveal: 0
        objectName: "menu"
        title: Strings.tr("Memory")
        width: memory.settings.popupWidth
        height: popupContent.implicitHeight
        anchor: memory
        font: memory.settings.popupFont
        theme: memory.theme

        backdropItem: surface
        enter: Glass.Move { target: popup; name: "reveal"; to: 1; duration: memory.reducedMotion ? 0 : memory.settings.popupOpenDuration; curve: Easing.OutCubic }
        exit: Glass.Move { target: popup; name: "reveal"; to: 0; duration: memory.reducedMotion ? 0 : memory.settings.popupCloseDuration; curve: Easing.InCubic }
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
            radius: memory.settings.popupRadius
            color: memory.settings.popupColor
            border.width: 1
            border.color: memory.settings.popupBorderColor
            opacity: popup.reveal
            scale: 0.90 + popup.reveal * 0.10
            transformOrigin: memory.edge === "bottom" ? Item.Bottom : Item.Top

            Glass.UsagePanel { systemReducedMotion: memory.reducedMotion; 
                id: popupContent
                width: parent.width
                theme: memory.theme
                heading: Strings.tr("Memory usage")
                usage: monitor.data.virtual.percent
                samples: memory.history
                detail: Strings.tr("%1 of %2 GB").arg(memory.gigabytes(monitor.data.virtual.used)).arg(memory.gigabytes(monitor.data.virtual.total))
                facts: [Strings.tr("%1 GB available").arg(memory.gigabytes(monitor.data.virtual.available)),
                    Strings.tr("Page file %1 of %2 GB").arg(memory.gigabytes(monitor.data.swap.used)).arg(memory.gigabytes(monitor.data.swap.total))]
                pinned: popup.pinned
                onTogglePin: popup.pinned = !popup.pinned
                onDragBy: (dx,dy) => { popup.x += dx; popup.y += dy }
            }
            Glass.PopupLight { systemReducedMotion: memory.reducedMotion; }
        }
    }
}