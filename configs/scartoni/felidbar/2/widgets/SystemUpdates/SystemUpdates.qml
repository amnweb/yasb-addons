pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Themes
import "../../components"
import "../../layouts" as Layouts
import "../../themes" as Themes
import "../../themes/ColorSchemes"

Item {
    id: root

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property bool preview: parent?.widgetPreviewOnly === true
    readonly property var service: monitor.item
    readonly property int count: service?.count ?? 0
    readonly property bool restart: service?.restartRequired ?? false
    readonly property bool shown: count > 0
    readonly property string updateGlyph: "\uf090"
    readonly property string updateFont: Qt.fontFamilies().includes("Material Symbols Outlined")
        ? "Material Symbols Outlined" : theme.bar.iconFont.family
    readonly property var sources: service ? service.sources.filter(s => s.installed) : []
    readonly property bool failed: sources.some(s => s.error)
    readonly property string status: service?.checking ? tr("checking")
        : count > 0 ? count === 1 ? tr("one") : tr("count").arg(count)
        : restart ? tr("restart") : failed ? tr("failed") : tr("current")
    readonly property color accent: theme.colors.accent
    readonly property color tonalSurface: Qt.tint(theme.colors.card, Qt.alpha(accent, 0.06))

    function openWindowsUpdate(): void {
        Qt.openUrlExternally("ms-settings:windowsupdate")
    }

    function tr(key: string): string {
        return ColorSchemes.translate("updates." + key)
    }

    function place(): void {
        if (!panel.manuallyPositioned)
            panel.placeOnMonitor(root, theme.popup.gap, "center")
    }

    function toggle(): void {
        if (panel.visible)
            panel.close()
        else if (service) {
            place()
            panel.open()
        }
    }

    // A draft in the widget editor must not start system checks.
    Loader {
        id: monitor
        active: !root.preview
        sourceComponent: AvailableUpdates {
            windowsInterval: ColorSchemes.options.windowsCheckHours * 3600000
            packageInterval: ColorSchemes.options.packageCheckHours * 3600000
        }
    }

    visible: shown
    implicitWidth: shown ? trigger.implicitWidth : 0
    implicitHeight: shown ? trigger.implicitHeight : 0
    activeFocusOnTab: shown
    Accessible.role: Accessible.Button
    Accessible.name: tr("title") + " · " + status
    Accessible.expanded: panel.visible
    Accessible.onPressAction: toggle()
    Keys.onReturnPressed: toggle()
    Keys.onEnterPressed: toggle()
    Keys.onSpacePressed: toggle()
    Component.onDestruction: panel.hide()

    Grid {
        id: trigger
        anchors.centerIn: parent
        columns: 2
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter
        spacing: 4

        Text {
            width: root.theme.bar.iconFont.pixelSize
            height: width
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: root.updateGlyph
            font.family: root.updateFont
            font.pixelSize: root.theme.bar.iconFont.pixelSize + 2
            font.weight: Font.Normal
            font.variableAxes: ({ "FILL": 0, "wght": 400, "GRAD": 0, "opsz": 24 })
            color: hover.color
            Accessible.ignored: true
            BarIconHover {
                id: hover
                theme: root.theme
                baseColor: root.accent
                hovered: area.containsMouse
            }
            Rectangle {
                anchors.right: parent.right
                anchors.top: parent.top
                visible: !badge.visible
                width: 5
                height: width
                radius: width / 2
                color: root.restart ? root.theme.colors.critical : root.theme.colors.warning
            }
        }
        Rectangle {
            id: badge
            visible: root.bar.widgetText.SystemUpdates && root.count > 0
            width: Math.max(height, Math.min(24, badgeText.implicitWidth + 7))
            height: 15
            radius: height / 2
            color: Qt.alpha(hover.color, 0.17)
            Text {
                id: badgeText
                anchors.centerIn: parent
                text: root.count > 99 ? "99+" : String(root.count)
                font.family: root.theme.bar.font.family
                font.pixelSize: 10
                font.weight: Font.DemiBold
                color: hover.color
            }
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton)
                root.toggle()
            else
                root.service?.check("")
        }
    }
    BarInfoToolTip {
        bar: root.bar
        anchorItem: root
        hoverRequested: root.shown && area.containsMouse && !area.pressed && !panel.visible && !root.preview
        badgeGlyph: root.updateGlyph
        badgeTone: root.restart ? root.theme.colors.warning : root.accent
        text: root.tr("title") + " · " + root.status
        detail: root.sources.filter(s => s.count).map(s => `${s.name}: ${s.count}`).join(" · ")
    }

    component Caption: Text {
        font: root.theme.popup.font
        color: root.theme.colors.text
        textFormat: Text.PlainText
        elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
    }

    component Symbol: Text {
        font.family: root.theme.popup.iconFont.family
        font.weight: root.theme.popup.iconFont.weight
        font.variableAxes: root.theme.popup.iconFont.variableAxes
        font.pixelSize: 18
        color: root.accent
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        Accessible.ignored: true
    }

    component Action: Button {
        id: action
        property string glyph: ""
        property bool primary: false
        property bool external: false
        property bool refresh: false
        implicitHeight: refresh ? 34 : glyph ? 30 : 28
        implicitWidth: glyph ? implicitHeight : implicitContentWidth + 24
        leftPadding: glyph ? 0 : 10
        rightPadding: leftPadding
        topPadding: 0
        bottomPadding: 0
        opacity: enabled ? 1 : 0.5
        Accessible.name: text
        Keys.onReturnPressed: click()
        HoverHandler { cursorShape: Qt.PointingHandCursor }
        InternalToolTip {
            theme: root.theme
            requested: action.glyph !== "" && (action.hovered || action.visualFocus)
            delay: 450
            text: action.text
        }
        background: Rectangle {
            readonly property color fill: action.primary ? root.accent
                : action.glyph ? root.theme.colors.cardBorder : root.tonalSurface
            color: Qt.tint(fill, Qt.alpha(action.primary ? root.theme.colors.textOnAccent : root.theme.colors.text,
                action.down ? 0.18 : action.hovered ? 0.09 : 0))
            radius: action.down ? 7 : action.glyph ? height / 3 : height / 2
            border.width: action.visualFocus ? 2 : 0
            border.color: root.theme.colors.text
            Behavior on radius { NumberAnimation { duration: 110 } }
        }
        contentItem: RowLayout {
            spacing: 6
            Caption {
                visible: !action.glyph
                Layout.fillWidth: true
                text: action.text
                horizontalAlignment: Text.AlignHCenter
                color: action.primary ? root.theme.colors.textOnAccent : root.theme.colors.text
                font.pixelSize: 13
                font.weight: action.primary ? Font.DemiBold : Font.Medium
                Accessible.ignored: true
            }
            Symbol {
                visible: !!action.glyph || action.external
                Layout.fillWidth: !action.external
                text: action.external ? "\uf8ce" : action.glyph
                font.pixelSize: action.external ? 14 : action.refresh ? 22 : 19
                color: action.primary ? root.theme.colors.textOnAccent
                    : action.refresh || action.external ? root.accent : root.theme.colors.text
            }
        }
    }

    MovableBackdropPopup {
        id: panel
        property real reveal: 0
        property bool skipped: false
        property var pending: null
        readonly property var source: pending ? root.sources.find(s => s.id === pending.source) : null
        readonly property bool confirming: pending !== null
        readonly property bool showSkippedAction: !confirming && (skipped || root.service?.skipped.length > 0)
        readonly property int footerHeight: showSkippedAction ? 36 : 23
        readonly property int baseHeight: 24 + 58 + footerHeight + 15
        readonly property int feedHeight: rows.reduce((sum, row) => sum + row.height, 0)
        readonly property int limit: Math.min(420, root.Screen.height - 70)
        readonly property var rows: {
            if (!visible || !root.service)
                return []
            const result = []
            for (const origin of root.sources) {
                const items = (skipped ? root.service.skipped : root.service.updates).filter(u => u.source === origin.id)
                if (!items.length && (skipped || !(origin.error || origin.installing || (origin.id === "windows" && root.restart))))
                    continue
                const gap = result.length ? 7 : 0
                const hasStatus = !skipped && (origin.error || origin.installing || origin.checking
                    || (origin.id === "windows" && root.restart))
                result.push({ origin, items, gap, height: gap + (hasStatus ? 42 : 32) })
                items.forEach((update, i) => result.push({ origin, update, first: i === 0,
                    last: i === items.length - 1, height: origin.id === "windows" ? 44 : 53 }))
            }
            return result
        }

        title: root.tr("title")
        width: Math.min(360, root.Screen.width - 16)
        height: Math.min(limit, baseHeight + (confirming ? 126 : Math.max(44, feedHeight)))
        anchor: root
        theme: root.theme
        font: root.theme.popup.font
        backdropItem: surface
        dragHandle: null
        Component.onCompleted: Qt.callLater(() => (root.bar as Layouts.PopupWatchingBar)?.watchPopup(panel,
            () => root.toggle(), () => area.containsMouse, () => panelHover.hovered, () => panel.confirming))
        enter: NumberAnimation { target: panel; property: "reveal"; to: 1; duration: root.theme.popup.openDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: panel; property: "reveal"; to: 0; duration: root.theme.popup.closeDuration; easing.type: Easing.InCubic }
        onHeightChanged: if (visible) root.place()
        onVisibleChanged: {
            if (!visible) {
                reveal = 0
                pending = null
                skipped = false
            }
        }
        onRowsChanged: {
            if (pending) {
                const group = rows.find(row => row.items && row.origin.id === pending.source)
                if (!group || JSON.stringify(group.items) !== pending.snapshot)
                    pending = null
            }
        }

        PanelSurface {
            id: surface
            anchors.fill: parent
            radius: (root.theme as Themes.FelidbarTheme)?.popupCornerRadius ?? root.theme.popup.radius
            border.width: (root.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
            border.color: root.theme.popup.border
            color: ColorSchemes.popupSurface(root.theme.popup.background)
            progress: panel.reveal
            HoverHandler { id: panelHover }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 0
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 58
                    Layout.bottomMargin: 6
                    radius: 16
                    color: root.tonalSurface
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 13
                        spacing: 10
                        Caption {
                            readonly property int total: panel.skipped ? root.service?.skipped.length ?? 0 : root.count
                            text: String(total)
                            color: root.accent
                            font.pixelSize: total > 999 ? 24 : 35
                            font.weight: Font.Bold
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            spacing: 0
                            Caption {
                                Layout.fillWidth: true
                                text: root.tr("title")
                                font.pixelSize: 17
                                font.weight: Font.DemiBold
                                Accessible.role: Accessible.Heading
                            }
                            Caption {
                                Layout.fillWidth: true
                                text: panel.skipped ? root.tr("skipped").arg(root.service?.skipped.length ?? 0)
                                    : root.service?.checking || !root.count ? root.status
                                    : root.tr(root.count === 1 ? "availableOne" : "availableMany")
                                font.pixelSize: 13
                                color: root.theme.colors.textSecondary
                            }
                        }
                        Action {
                            refresh: true
                            glyph: "\ue5d5"
                            text: root.tr("check")
                            enabled: !root.service?.checking && !panel.confirming
                            onClicked: root.service.check("")
                        }
                    }
                }

                ListView {
                    id: feed
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: !panel.confirming
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: panel.rows
                    ScrollBar.vertical: ThemedScrollBar { ink: root.accent }
                    delegate: Loader {
                        id: line
                        required property var modelData
                        required property int index
                        width: feed.width
                        height: modelData.height
                        sourceComponent: modelData.items ? groupHeading : packageRow
                        Component {
                            id: groupHeading
                            Item {
                                SourceHeading {
                                    anchors.fill: parent
                                    anchors.topMargin: line.modelData.gap
                                    anchors.bottomMargin: 3
                                    group: line.modelData
                                }
                            }
                        }
                        Component {
                            id: packageRow
                            UpdateRow { row: line.modelData }
                        }
                    }
                    Caption {
                        anchors.centerIn: parent
                        visible: !feed.count
                        text: root.tr("none")
                        color: root.theme.colors.textSecondary
                    }
                }
                Rectangle {
                    visible: panel.confirming
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    color: root.theme.colors.card
                    radius: 18
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        Caption {
                            Layout.fillWidth: true
                            text: panel.pending ? root.tr("confirm").arg(panel.pending.name).arg(panel.pending.ids.length) : ""
                            wrapMode: Text.Wrap
                            horizontalAlignment: Text.AlignHCenter
                            font.weight: Font.DemiBold
                            Accessible.role: Accessible.AlertMessage
                        }
                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            Action {
                                text: ColorSchemes.translate("common.cancel")
                                onClicked: panel.pending = null
                                onVisibleChanged: if (visible) forceActiveFocus(Qt.TabFocusReason)
                            }
                            Action {
                                text: root.tr("proceed")
                                primary: true
                                enabled: !!panel.source && !panel.source.error && !panel.source.installing && !panel.source.checking
                                onClicked: {
                                    const request = panel.pending
                                    panel.pending = null
                                    root.service.install(request.source, request.ids)
                                }
                            }
                        }
                    }
                }
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    Layout.topMargin: 9
                    color: root.theme.colors.cardBorder
                }
                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 4
                    Layout.preferredHeight: panel.footerHeight - 5
                    Action {
                        visible: panel.showSkippedAction
                        text: panel.skipped ? ColorSchemes.translate("barMenu.back")
                            : root.tr("skipped").arg(root.service?.skipped.length ?? 0)
                        onClicked: panel.skipped = !panel.skipped
                    }
                    Caption {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        Layout.rightMargin: 3
                        horizontalAlignment: Text.AlignRight
                        font.pixelSize: 12
                        color: root.theme.colors.textSecondary
                        text: {
                            const at = root.service?.checked
                            if (!(at instanceof Date) || isNaN(at))
                                return ColorSchemes.translate("gettingStarted.notChecked")
                            return root.tr("checked").arg(ColorSchemes.locale.toString(at,
                                at.toDateString() === new Date().toDateString() ? "HH:mm" : "dd MMM HH:mm"))
                        }
                    }
                }
            }
        }
    }

    component SourceHeading: RowLayout {
        id: section
        required property var group
        readonly property var origin: group.origin
        readonly property bool windows: origin.id === "windows"
        readonly property bool retry: !windows && (!!origin.error || !group.items.length)
        spacing: 5

        Symbol {
            text: section.windows ? "\ue30c" : section.origin.id === "winget" ? "\ueb8e" : "\ue1a1"
            Layout.preferredWidth: 25
            font.pixelSize: 20
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: 0
            RowLayout {
                Layout.fillWidth: true
                spacing: 5
                Caption {
                    Layout.minimumWidth: 0
                    text: section.origin.name
                    font.weight: Font.DemiBold
                    font.pixelSize: 15
                    Accessible.role: Accessible.Heading
                }
                Rectangle {
                    implicitHeight: 23
                    implicitWidth: Math.max(24, total.implicitWidth + 14)
                    radius: 8
                    color: root.tonalSurface
                    Caption {
                        id: total
                        anchors.centerIn: parent
                        text: String(section.group.items.length)
                        color: root.accent
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                }
                Item { Layout.fillWidth: true }
            }
            Caption {
                Layout.fillWidth: true
                visible: !panel.skipped && text !== ""
                font.pixelSize: 11
                color: section.origin.error || (section.windows && root.restart)
                    ? root.theme.colors.warning : root.theme.colors.textSecondary
                text: section.windows && root.restart ? root.tr("restart") : section.origin.installing
                    ? root.tr("installing") : section.origin.checking ? root.tr("checking")
                    : section.origin.error ? root.tr("failed") : ""
            }
        }
        Action {
            visible: !panel.skipped
            Layout.preferredWidth: section.windows ? 123 : section.retry ? implicitWidth : 130
            external: section.windows
            text: root.tr(section.windows ? "open" : section.retry ? "retry" : "all")
            primary: !section.windows && !section.retry
            enabled: !section.origin.installing && !section.origin.checking
            onClicked: {
                const items = section.group.items
                if (section.windows)
                    root.openWindowsUpdate()
                else if (section.retry)
                    root.service.check(section.origin.id)
                else
                    panel.pending = { source: section.origin.id, name: section.origin.name,
                        ids: items.map(u => u.id), snapshot: JSON.stringify(items) }
            }
        }
    }

    component UpdateRow: Item {
        id: entry
        required property var row
        readonly property var update: row.update
        readonly property bool windows: update.source === "windows"
        // Windows Update can include a driver version in the title instead of the version field.
        readonly property var driverVersion: windows ? /\s+\((\d+(?:\.\d+){3})\)$/.exec(update.name) : null
        readonly property bool busy: row.origin.installing || row.origin.checking
        readonly property bool highlighted: rowHover.hovered || windowsButton.visualFocus
            || skipButton.activeFocus || installButton.activeFocus

        HoverHandler { id: rowHover }
        Rectangle {
            anchors.fill: parent
            anchors.bottomMargin: 2
            radius: entry.windows ? 4 : 16
            topLeftRadius: entry.row.first ? 16 : radius
            topRightRadius: topLeftRadius
            bottomLeftRadius: entry.row.last ? 16 : radius
            bottomRightRadius: bottomLeftRadius
            color: Qt.tint(root.theme.colors.card, Qt.alpha(root.accent,
                windowsButton.down ? 0.2 : entry.highlighted ? 0.13 : 0))
            border.color: root.accent
            border.width: windowsButton.visualFocus ? 2 : 0
            Behavior on color { ColorAnimation { duration: 110 } }
        }
        Button {
            id: windowsButton
            anchors.fill: parent
            anchors.bottomMargin: 2
            visible: entry.windows
            enabled: !entry.busy
            hoverEnabled: true
            background: null
            contentItem: null
            Accessible.name: root.tr("open") + " · " + entry.update.name
            onClicked: root.openWindowsUpdate()
            Keys.onReturnPressed: click()
            HoverHandler { cursorShape: Qt.PointingHandCursor }
        }
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 11
            anchors.rightMargin: 10
            anchors.bottomMargin: 2
            spacing: 5
            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: 1
                Caption {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    text: entry.windows ? entry.update.name.slice(0, entry.driverVersion?.index ?? entry.update.name.length)
                        .replace(" - Other hardware - ", " - ") : entry.update.name
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    HoverHandler { id: nameHover }
                    id: updateName
                    InternalToolTip {
                        theme: root.theme
                        requested: updateName.truncated && nameHover.hovered
                        width: Math.min(implicitWidth, panel.width - 40)
                        x: Math.max(0, Math.round((updateName.width - width) / 2))
                        text: entry.update.name
                        delay: 400
                    }
                }
                Caption {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    visible: text !== ""
                    color: root.theme.colors.textSecondary
                    font.pixelSize: 12
                    text: panel.skipped ? entry.update.version ?? ""
                        : entry.windows ? [entry.update.availableVersion || entry.driverVersion?.[1], entry.update.category,
                            entry.update.kb, entry.update.severity].filter(Boolean).join(" · ")
                        : `${entry.update.installedVersion || "—"}  →  ${entry.update.availableVersion}`
                }
            }
            Symbol {
                visible: entry.windows
                Layout.preferredWidth: 20
                text: "\uf8ce"
            }
            Action {
                id: skipButton
                visible: !entry.windows && !panel.skipped
                glyph: "\ue14c"
                text: root.tr("skip").arg(entry.update.name)
                enabled: !entry.busy
                onClicked: root.service.skip(entry.update.source, entry.update.id)
            }
            Action {
                id: installButton
                visible: !entry.windows
                primary: !panel.skipped
                glyph: panel.skipped ? "\ue166" : root.updateGlyph
                text: root.tr(panel.skipped ? "restore" : "action").arg(entry.update.name)
                enabled: !entry.busy && (panel.skipped || !entry.row.origin.error)
                onClicked: {
                    const item = entry.update
                    if (panel.skipped)
                        root.service.restore(item.source, item.id)
                    else
                        root.service.install(item.source, [item.id])
                }
            }
        }
    }
}
