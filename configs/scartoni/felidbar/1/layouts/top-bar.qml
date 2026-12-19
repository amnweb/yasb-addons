pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Shapes
import Yasb.Bar as YasbBar
import "../themes" as Themes
import "../themes/ColorSchemes"
import "TopBarConfig.js" as BarConfig

TopBarServices {
    id: classicBar

    readonly property Themes.FelidbarTheme felidbarTheme: theme as Themes.FelidbarTheme
    readonly property bool pillFormat: ColorSchemes.options.barFormat === "pills"
    // Reserve room for the end controls before the native slots reach their minimum widths.
    readonly property bool compactLabels: !vertical && width < 1280
    readonly property bool iconsOnlyWeather: compactLabels && width < 1024
    readonly property bool compactWindow: !vertical && width < 1500
    readonly property int pillHeight: 26
    readonly property int compactPairInset: 4
    readonly property real surfaceOpacity: ColorSchemes.options.barOpacity / 100
    readonly property color capsuleFill: Qt.tint(theme.bar.background, Qt.alpha(theme.colors.accent, 0.16))
    readonly property color capsuleColor: felidbarTheme?.barSurface(capsuleFill) ?? capsuleFill
    readonly property real screenX: Screen.virtualX
    readonly property real screenY: Screen.virtualY
    readonly property real barScreenX: (Window.window?.x ?? screenX) + x
    readonly property real barScreenY: (Window.window?.y ?? screenY) + y
    readonly property bool topGap: barScreenY > screenY
    readonly property bool rightGap: barScreenX + width < screenX + Screen.width
    readonly property bool bottomGap: barScreenY + height < screenY + Screen.height
    readonly property bool leftGap: barScreenX > screenX
    readonly property bool insetGroups: ColorSchemes.options.autoBarGroupInset
        && (vertical ? topGap && bottomGap : leftGap && rightGap)

    contextMenu: Component {
        TopBarMenu {}
    }

    color: Qt.alpha(theme.bar.background, surfaceOpacity)
    radius: ColorSchemes.options.barRadius
    leftPadding: vertical ? 0 : insetGroups ? 6 : pillFormat ? 4 : 0
    rightPadding: leftPadding
    topPadding: !vertical ? 0 : insetGroups ? 6 : pillFormat ? 4 : 0
    bottomPadding: topPadding
    spacing: 12
    readonly property int startGap: pillFormat ? 14 : 10
    readonly property int middleGap: pillFormat ? 14 : 7
    readonly property int endGap: pillFormat ? 16 : 10
    // Measure loaders, not contentLength: the latter already includes the spacing we set.
    readonly property int sideGapLimit: {
        if (!vertical)
            return endGap
        let room = height - topPadding - bottomPadding
        const gaps = [leftSlot, centerSlot, rightSlot].map(slot => {
            let count = 0
            for (const child of slot.content.children) {
                const loader = child as Loader
                if (loader?.visible && loader.height > 0) {
                    room -= loader.height
                    ++count
                }
            }
            return Math.max(0, count - 1)
        })
        if (room >= gaps[0] * startGap + gaps[1] * middleGap + gaps[2] * endGap)
            return endGap
        const count = gaps[0] + gaps[1] + gaps[2]
        // Leave room between sections as well as between neighboring widgets.
        return Math.max(0, Math.floor(room / (count + 2)))
    }
    leftSlot.spacing: Math.min(startGap, sideGapLimit)
    centerSlot.spacing: Math.min(middleGap, sideGapLimit)
    rightSlot.spacing: Math.min(endGap, sideGapLimit)
    // A temporary name leaves the native repeater empty while the preview supplies that slot.
    leftSlot.name: widgetPreview?.[0] ? "preview-left" : vertical ? "top" : "left"
    centerSlot.name: widgetPreview?.[1] ? "preview-center" : "center"
    rightSlot.name: widgetPreview?.[2] ? "preview-right" : vertical ? "bottom" : "right"

    readonly property var pillLinks: appearance?.linkPreview ?? ColorSchemes.options.pillLinks
    readonly property var widgetText: BarConfig.widgetText(vertical,
        appearance?.widgetEditor.textPreview ?? ColorSchemes.options.widgetText ?? {})
    readonly property bool weatherLinked: BarConfig.linked("Clock", "Weather", pillLinks)

    component WidgetPreview: Repeater {
        id: preview

        required property YasbBar.WidgetSlot slot
        parent: slot.content

        delegate: Loader {
            required property var modelData
            readonly property bool widgetPreviewOnly: true

            width: classicBar.vertical ? preview.slot.width : Math.ceil(implicitWidth)
            height: classicBar.vertical ? Math.ceil(implicitHeight) : preview.slot.height
            asynchronous: true
            visible: status === Loader.Ready
            ContextMenu.onRequested: {}
            Component.onCompleted: setSource(modelData.url, { bar: classicBar })
            onStatusChanged: {
                if (status === Loader.Error)
                    console.warn(`Widget "${modelData.name}" failed to load in the preview from ${modelData.url}`)
            }
        }
    }

    WidgetPreview { slot: classicBar.leftSlot; model: classicBar.widgetPreview?.[0] ?? [] }
    WidgetPreview { slot: classicBar.centerSlot; model: classicBar.widgetPreview?.[1] ?? [] }
    WidgetPreview { slot: classicBar.rightSlot; model: classicBar.widgetPreview?.[2] ?? [] }

    component SlotSurface: Rectangle {
        required property YasbBar.WidgetSlot slot

        readonly property int inset: classicBar.sideGapLimit < classicBar.endGap
            ? Math.floor(slot.spacing / 2) : 8
        readonly property real length: slot.contentLength
        property bool flushStart: false
        property bool flushEnd: false
        readonly property int leadingInset: flushStart ? 0 : inset
        readonly property int trailingInset: flushEnd ? 0 : inset

        parent: classicBar.background
        visible: !classicBar.pillFormat && length > 0
        opacity: classicBar.surfaceOpacity
        x: classicBar.vertical ? 4 : classicBar.leftPadding + slot.x + slot.contentStart - leadingInset
        y: classicBar.vertical ? classicBar.topPadding + slot.y + slot.contentStart - leadingInset : 4
        width: classicBar.vertical ? classicBar.width - 8 : length + leadingInset + trailingInset
        height: classicBar.vertical ? length + leadingInset + trailingInset : classicBar.height - 8
        radius: Math.min(width, height) / 2
        readonly property real outerRadius: classicBar.insetGroups ? radius : Math.min(classicBar.radius, radius)
        topLeftRadius: flushStart ? outerRadius : radius
        topRightRadius: (classicBar.vertical ? flushStart : flushEnd) ? outerRadius : radius
        bottomLeftRadius: (classicBar.vertical ? flushEnd : flushStart) ? outerRadius : radius
        bottomRightRadius: flushEnd ? outerRadius : radius
        color: classicBar.capsuleColor
    }

    SlotSurface {
        slot: classicBar.leftSlot
        flushStart: true
    }
    SlotSurface {
        slot: classicBar.centerSlot
    }
    SlotSurface {
        slot: classicBar.rightSlot
        flushEnd: true
    }

    // Translate the loader, leaving the widget's own position and transforms intact.
    component PillPlacement: Instantiator {
        id: placements
        required property PillSurfaces surfaces
        active: classicBar.pillFormat
        model: surfaces.slot.content.children
        delegate: Translate {
            id: placement
            required property var modelData
            readonly property Loader loader: modelData as Loader
            x: classicBar.vertical ? 0 : displacement
            y: classicBar.vertical ? displacement : 0
            readonly property real displacement: {
                if (classicBar.pillFormat && loader) {
                    for (const span of placements.surfaces.model) {
                        const index = span.members.indexOf(loader)
                        if (index >= 0)
                            return span.shift + span.offsets[index]
                    }
                }
                return 0
            }
            Component.onCompleted: {
                if (loader)
                    loader.transform.push(placement)
            }
        }
    }

    component PillSurfaces: Repeater {
        id: pills

        required property YasbBar.WidgetSlot slot
        readonly property int inset: Math.min(slot === classicBar.rightSlot ? 6 : 5,
            Math.max(0, Math.floor((slot.spacing - 2) / 2)))
        parent: classicBar.background
        model: classicBar.pillFormat ? spans() : []

        function spans(): var {
            const result = []
            let current = null
            let controlEnd
            let powerStart
            let custom = false
            // Both the native slot and the live preview use the same primary axis.
            for (const child of slot.content.children) {
                const loader = child as Loader
                if (!loader || !loader.visible)
                    continue
                const start = classicBar.vertical ? loader.y : loader.x
                const length = classicBar.vertical ? loader.height : loader.width
                if (length <= 0)
                    continue
                const end = start + length
                const name = loader.modelData.name
                if (name === "ControlCenter" || name === "PowerMenu") {
                    if (name === "ControlCenter")
                        controlEnd = end
                    else
                        powerStart = start
                    current = null
                    continue
                }
                if (current && BarConfig.linked(current.last, name, classicBar.pillLinks)) {
                    const key = BarConfig.linkKey(current.last, name)
                    custom = custom || classicBar.pillLinks.includes(key)
                    // Match the horizontal gap before the divider to the calendar icon's inset.
                    const inset = key === "Clock|Weather" ? (classicBar.vertical ? 0 : 3)
                        : Math.min(classicBar.compactPairInset, pills.inset)
                    current.start += inset
                    current.trim += inset
                    current.end = end - current.trim
                    current.members.push(loader)
                    current.offsets.push(-2 * current.trim)
                    current.last = name
                } else {
                    current = { last: name, start, end, trim: 0, shift: 0, members: [loader], offsets: [0] }
                    result.push(current)
                }
            }
            for (const span of result)
                span.offsets = span.offsets.map(offset => offset + span.trim)
            if (slot === classicBar.leftSlot && controlEnd !== undefined) {
                let next = controlEnd + slot.spacing - inset
                for (const span of result) {
                    span.shift = next - span.start
                    next = span.end + span.shift + slot.spacing
                }
            } else if (custom || classicBar.vertical) {
                // Anchor a custom run to the right edge or balance it around the center.
                const total = result.reduce((sum, span) => sum + span.trim, 0)
                let shift = slot === classicBar.rightSlot ? 2 * total : total
                for (const span of result) {
                    span.shift = shift - span.trim
                    shift -= 2 * span.trim
                }
                if (classicBar.vertical && result.length) {
                    const delta = verticalOffset(result, controlEnd, powerStart)
                    for (const span of result)
                        span.shift += delta
                }
            }
            // Split only the background; the native loader keeps one placement and hit area.
            const surfaces = []
            for (const span of result) {
                let start = span.start
                for (let i = 0; i < span.members.length; ++i) {
                    const loader = span.members[i]
                    if (loader.modelData.name !== "HardwareMonitor")
                        continue
                    const origin = (classicBar.vertical ? loader.y : loader.x) + span.offsets[i]
                    for (const gap of loader.item?.pillBreaks ?? []) {
                        surfaces.push(Object.assign({}, span, { start, end: origin + gap.end }))
                        start = origin + gap.start
                    }
                }
                surfaces.push(start === span.start ? span : Object.assign({}, span, { start }))
            }
            return surfaces
        }

        function verticalOffset(groups, controlEnd, powerStart) {
            const first = groups[0]
            const last = groups[groups.length - 1]
            const end = last.end + last.shift + inset
            if (slot === classicBar.rightSlot && powerStart !== undefined && powerStart >= end) {
                // Power draws its own background without the usual pill inset.
                return powerStart - (slot.spacing - 2 * inset) - end
            }
            // A compressed center slot needs the free space on both sides.
            if (slot !== classicBar.centerSlot || controlEnd !== undefined || powerStart !== undefined
                    || classicBar.sideGapLimit < classicBar.endGap)
                return 0

            // Unequal outer sections can move the native slot away from the screen center.
            const start = first.start + first.shift - inset
            const target = classicBar.height / 2 - classicBar.topPadding - slot.y - slot.contentStart
            const desired = Math.round(target - (start + end) / 2)
            const up = Math.max(0, slot.contentStart + start)
            const down = Math.max(0, slot.height - slot.contentStart - end)
            return Math.max(-up, Math.min(desired, down))
        }

        delegate: Rectangle {
            required property var modelData
            readonly property real shift: modelData.shift ?? 0

            readonly property real start: pills.slot.contentStart + modelData.start + shift - pills.inset
            readonly property real length: modelData.end - modelData.start + 2 * pills.inset
            x: classicBar.vertical ? Math.round((classicBar.width - width) / 2) : classicBar.leftPadding + pills.slot.x + start
            y: classicBar.vertical ? classicBar.topPadding + pills.slot.y + start : Math.round((classicBar.height - height) / 2)
            width: classicBar.vertical ? classicBar.pillHeight : length
            height: classicBar.vertical ? length : classicBar.pillHeight
            radius: Math.min(width, height) / 2
            color: classicBar.capsuleColor
            opacity: classicBar.surfaceOpacity
        }
    }

    PillSurfaces { id: leftPills; slot: classicBar.leftSlot }
    PillSurfaces { id: centerPills; slot: classicBar.centerSlot }
    PillSurfaces { id: rightPills; slot: classicBar.rightSlot }
    PillPlacement { surfaces: leftPills }
    PillPlacement { surfaces: centerPills }
    PillPlacement { surfaces: rightPills }

    Shape {
        id: outline

        parent: classicBar.background
        anchors.fill: parent
        visible: ColorSchemes.options.barOutline
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: "transparent"
            strokeWidth: 1
            strokeColor: classicBar.theme.bar.border
            capStyle: ShapePath.FlatCap

            PathSvg {
                path: {
                    const start = 0.5
                    const right = outline.width - start
                    const bottom = outline.height - start
                    const radius = Math.max(0, Math.min(classicBar.radius, outline.width / 2, outline.height / 2) - start)
                    const arc = (x, y) => ` A ${radius} ${radius} 0 0 1 ${x} ${y}`
                    const segments = []
                    if (classicBar.topGap)
                        segments.push(`M ${start + radius} ${start} H ${right - radius}`
                            + (radius && classicBar.rightGap ? arc(right, start + radius) : ""))
                    if (classicBar.rightGap)
                        segments.push(`M ${right} ${start + radius} V ${bottom - radius}`
                            + (radius && classicBar.bottomGap ? arc(right - radius, bottom) : ""))
                    if (classicBar.bottomGap)
                        segments.push(`M ${right - radius} ${bottom} H ${start + radius}`
                            + (radius && classicBar.leftGap ? arc(start, bottom - radius) : ""))
                    if (classicBar.leftGap)
                        segments.push(`M ${start} ${bottom - radius} V ${start + radius}`
                            + (radius && classicBar.topGap ? arc(start + radius, start) : ""))
                    return segments.join(" ")
                }
            }
        }
    }
}
