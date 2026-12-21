pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Shapes
import Yasb.Common
import Yasb
import Yasb.Bar
import Yasb.Themes
import "../FrameWelcome"
import "../FrameTaskbar"

// Caelestia's launcher: Quick Launch's search, with app icons, in a panel that grows up out of a bottom bar. A click
// on the middle of the bar or Alt+Space opens it (a hover too, when set). Type to search: apps, / files, = maths,
// > system commands, ? the web, and : the theme's own actions (colour scheme, dark or light). Arrows pick a result,
// Enter runs it, Escape closes. Above the search, the app bar (AppList.qml): the favourite apps, like apps pinned to
// Windows' taskbar, then the other open ones, a dot under each app with windows. + (at the row's end on hover) pins
// one, dragging moves it, a right-click changes its icon, adds a divider after it, unpins it or pins an open app. The
// guide's settings show the search, the row or both, or put the app bar under the workspaces (FrameTaskbar) instead.
Item {
    id: launcher

    // The icons come once the bars are up: an icon from YASB's providers made while YASB is still creating the bars can
    // lock it up for good (its image thread waits on Python while the bars wait on the image thread)
    property bool iconsReady: false
    Timer {
        running: true
        interval: 1500
        onTriggered: launcher.iconsReady = true
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme

    // Every screen's bar has it; the hotkey opens the one under the pointer. Set "" to open it only by clicking
    // Set in the welcome guide's settings
    property string hotkey: ThemeSettings.launcherHotkey
    // Length of the stretch in the middle of the bar that opens it, in pixels; whether resting there opens it too
    property int zoneLength: 300
    property bool openOnHover: ThemeSettings.launcherOnHover
    property int iconSize: 28
    // launcher, favorites or both; set in the welcome guide's settings
    property string mode: ThemeSettings.bottomPanel
    property int favoriteSize: 34
    property int favoriteIconSize: 22
    // Around the favourites alone, a slimmer dock than the search's padding
    property real dockPadding: 8
    property int dividerWidth: 9
    readonly property bool showFavorites: mode !== "launcher" && ThemeSettings.appBar === "launcher"
    // While picking an app to pin, the search lists the apps
    property bool adding: false
    readonly property bool showSearch: mode !== "favorites" || adding || !showFavorites
    // The id of the favourite whose actions show, "" for none
    property string editing: ""
    // The favourite being dragged, the place among the others it would drop at, and how far the others step aside
    property string dragId: ""
    property int dragPlace: 0
    property real dragShift: 0
    property bool reordering: false
    // The theme's actions after ":", run through matugen/apply.ps1
    property string themeScript: decodeURIComponent(Qt.resolvedUrl("../../matugen/apply.ps1").toString().replace("file:///", ""))
    readonly property var schemes: [
        { id: "scheme-smart", name: "Smart" }, { id: "scheme-tonal-spot", name: "Tonal" },
        { id: "scheme-vibrant", name: "Vibrant" }, { id: "scheme-expressive", name: "Expressive" },
        { id: "scheme-fidelity", name: "Fidelity" }, { id: "scheme-monochrome", name: "Mono" }
    ]
    readonly property bool actionMode: field.text.startsWith(":")
    property int panelWidth: 480
    property int rowHeight: 40
    // Results shown before the list scrolls
    property int visibleRows: 8
    property int maxResults: 50
    // Each search provider as Quick Launch names it: on or off, its prefix ("*" for none), its order, its options.
    // Quick Launch turns on any provider left out, so every one is listed.
    property var providers: ({
        apps: { enabled: true, prefix: "*", priority: 0, show_recent: true, max_recent: 10, show_description: true },
        file_search: { enabled: true, prefix: "/", priority: 0, backend: "disk", show_path: true, show_preview: false },
        calculator: { enabled: true, prefix: "=", priority: 0 },
        system_commands: { enabled: true, prefix: ">", priority: 0 },
        web_search: { enabled: true, prefix: "?", priority: 0, engine: "google", custom_engines: [], remove_engines: [] },
        bookmarks: { enabled: false },
        clipboard_history: { enabled: false },
        color: { enabled: false },
        binance: { enabled: false },
        currency: { enabled: false },
        dev_tools: { enabled: false },
        emoji: { enabled: false },
        hacker_news: { enabled: false },
        ip_info: { enabled: false },
        kill_process: { enabled: false },
        port_viewer: { enabled: false },
        settings: { enabled: false },
        snippets: { enabled: false },
        ssh: { enabled: false },
        unit_converter: { enabled: false },
        window_switcher: { enabled: false },
        windows_terminal: { enabled: false },
        world_clock: { enabled: false },
        vscode: { enabled: false },
        github_notifications: { enabled: false },
        wsl: { enabled: false }
    })
    property string placeholder: qsTr("Search apps · / files · = maths · : theme")
    // The curves where the panel meets the bar, its top corners and the space around its contents
    property real fillet: 18
    property real cornerRadius: 24
    property real padding: 16
    property int spatialDuration: 450
    property list<real> spatialCurve: [0.38, 1.21, 0.22, 1, 1, 1]
    property int fadeDuration: 220
    property color panelColor: theme.colors.background
    property color textColor: theme.colors.text
    property color secondaryColor: theme.colors.textSecondary
    property color placeholderColor: theme.colors.textTertiary
    property color selectedColor: theme.colors.control
    property color hoverColor: theme.colors.hover
    property color dividerColor: theme.colors.divider
    property color accentColor: theme.colors.accent
    property font iconFont
    iconFont.family: theme.popup.iconFont.family
    property font queryFont
    queryFont.family: theme.popup.font.family
    queryFont.pixelSize: 22
    property font resultFont
    resultFont.family: theme.popup.font.family
    resultFont.pixelSize: 14
    property font descriptionFont
    descriptionFont.family: theme.popup.font.family
    descriptionFont.pixelSize: 11

    // The bar hides widgets with no size, so the launcher takes the stretch that opens it; nothing is drawn there
    implicitWidth: bar.vertical ? bar.width : zoneLength
    implicitHeight: bar.vertical ? zoneLength : bar.height

    HoverHandler {
        cursorShape: Qt.PointingHandCursor
        onHoveredChanged: {
            if (hovered && launcher.openOnHover && !panel.visible)
                launcher.open()
        }
    }

    TapHandler {
        onTapped: launcher.toggle()
    }

    Process {
        id: applyTheme

        onFailed: console.warn("Changing the scheme failed:", error)
    }

    // The theme's actions matching what follows ":", as rows like Quick Launch's
    ListModel {
        id: actions
    }

    function listActions() {
        const query = field.text.slice(1).trim().toLowerCase()
        const all = ThemeSettings.schemes.map(s => ({ title: qsTr("%1 scheme").arg(s.name),
                description: s.id === ThemeSettings.scheme ? qsTr("Current colour scheme") : qsTr("Colours from the wallpaper"),
                iconText: "palette", scheme: s.id, mode: ThemeSettings.schemeMode }))
            .concat([
                { title: qsTr("Dark mode"), description: ThemeSettings.schemeMode === "dark" ? qsTr("Current mode") : "",
                    iconText: "dark_mode", scheme: ThemeSettings.scheme, mode: "dark" },
                { title: qsTr("Light mode"), description: ThemeSettings.schemeMode === "light" ? qsTr("Current mode") : "",
                    iconText: "light_mode", scheme: ThemeSettings.scheme, mode: "light" }
            ])
        actions.clear()
        for (const action of all.filter(a => a.title.toLowerCase().includes(query)))
            actions.append({ title: action.title, description: action.description, icon: "", iconText: action.iconText,
                separator: false, loading: false, path: "", scheme: action.scheme, mode: action.mode })
    }

    // The app bar's favourites and open apps, with Start's apps for picking one to pin
    AppList {
        id: apps

        screenName: launcher.bar?.screenName ?? ""
    }

    // The apps matching the search that aren't pinned yet, as rows like Quick Launch's
    ListModel {
        id: picks
    }

    function listApps() {
        const query = field.text.trim().toLowerCase()
        picks.clear()
        for (const app of apps.launchpad.apps.filter(a => a.name.toLowerCase().includes(query)
                && !apps.isFavorite(a.id)).slice(0, maxResults))
            picks.append({ title: app.name, description: "", icon: apps.appIcon(app), iconText: "", separator: false,
                loading: false, appId: app.id })
    }

    function startAdding() {
        editing = ""
        adding = true
        field.text = ""
        listApps()
        list.currentIndex = 0
        field.forceActiveFocus()
    }

    function stopAdding() {
        adding = false
        field.text = ""
        list.currentIndex = 0
        if (!showSearch) {
            body.forceActiveFocus()
        } else {
            search.search("")
            field.forceActiveFocus()
        }
    }

    function run(index: int) {
        if (adding) {
            const pick = picks.get(index)
            if (pick)
                apps.pin(pick.appId)
            stopAdding()
            return
        }
        if (!actionMode) {
            search.execute(index)
            return
        }
        const action = actions.get(index)
        if (!action)
            return
        ThemeSettings.set("scheme", action.scheme)
        ThemeSettings.set("schemeMode", action.mode)
        applyTheme.command = ["powershell.exe", "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass",
            "-File", themeScript, "-Scheme", action.scheme, "-Mode", action.mode]
        applyTheme.run()
        close()
    }

    function toggle() {
        if (panel.visible && !exit.running)
            close()
        else
            open()
    }

    function open() {
        exit.stop()
        panel.framesUntilHidden = 0
        adding = false
        editing = ""
        field.text = ""
        if (showSearch)
            search.search("")
        list.currentIndex = 0
        panel.place()
        panel.show()
        panel.raise()
        search.activate(panel)
        if (showSearch)
            field.forceActiveFocus()
        else
            body.forceActiveFocus()
        enter.restart()
    }

    function close() {
        if (!panel.visible || exit.running)
            return
        enter.stop()
        exit.restart()
    }

    function select(step: int) {
        let row = list.currentIndex
        for (let i = 0; i < list.count; i++) {
            row = Math.max(0, Math.min(list.count - 1, row + step))
            if (!(list.itemAtIndex(row) as ResultRow)?.separator)
                break
        }
        list.currentIndex = row
    }

    component ResultRow: Rectangle {
        id: row

        required property int index
        required property string title
        required property string description
        required property string icon
        required property string iconText
        required property bool separator
        required property bool loading

        width: ListView.view.width
        height: separator ? 14 : launcher.rowHeight
        // The selected result is a pill in a raised surface with a short accent bar, as in Caelestia
        radius: height / 2
        color: !separator && ListView.isCurrentItem ? launcher.selectedColor
            : rowHover.hovered && !separator ? launcher.hoverColor : "transparent"

        Behavior on color {
            ColorAnimation { duration: 120 }
        }

        Rectangle {
            visible: !row.separator && row.ListView.isCurrentItem
            anchors.left: parent.left
            anchors.leftMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            width: 4
            height: parent.height * 0.45
            radius: 2
            color: launcher.accentColor
        }

        // The app's icon, or a glyph: an emoji from Quick Launch, a Material Symbols name for the theme's actions
        Item {
            id: iconBox

            visible: !row.separator && (row.icon !== "" || row.iconText !== "")
            anchors.left: parent.left
            anchors.leftMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            width: launcher.iconSize
            height: launcher.iconSize

            Image {
                anchors.fill: parent
                visible: row.icon !== ""
                source: row.icon
                sourceSize: Qt.size(launcher.iconSize * 2, launcher.iconSize * 2)
                fillMode: Image.PreserveAspectFit
                asynchronous: true
            }

            Text {
                anchors.centerIn: parent
                visible: row.icon === ""
                text: row.iconText
                color: launcher.accentColor
                font.family: launcher.actionMode ? launcher.iconFont.family : launcher.resultFont.family
                font.pixelSize: launcher.iconSize * 0.75
            }
        }

        Rectangle {
            visible: row.separator
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            height: 1
            color: launcher.dividerColor
        }

        Column {
            visible: !row.separator
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: iconBox.visible ? iconBox.right : parent.left
            anchors.right: parent.right
            anchors.leftMargin: iconBox.visible ? 12 : 18
            anchors.rightMargin: 16

            Text {
                width: parent.width
                text: row.loading ? qsTr("Searching…") : row.title
                elide: Text.ElideRight
                color: launcher.textColor
                font.family: launcher.resultFont.family
                font.pixelSize: launcher.resultFont.pixelSize
            }

            Text {
                width: parent.width
                visible: text !== "" && !row.loading
                text: row.description
                elide: Text.ElideMiddle
                color: launcher.secondaryColor
                font.family: launcher.descriptionFont.family
                font.pixelSize: launcher.descriptionFont.pixelSize
            }
        }

        HoverHandler {
            id: rowHover
        }

        TapHandler {
            enabled: !row.separator
            onTapped: {
                row.ListView.view.currentIndex = row.index
                launcher.run(row.index)
            }
        }
    }

    Hotkey {
        keys: launcher.hotkey
        screen: "cursor"
        onActivated: launcher.toggle()
    }

    QuickLaunchSearch {
        id: search

        maxResults: launcher.maxResults
        providers: launcher.providers
        onCloseRequested: launcher.close()
        onQueryRequested: text => {
            field.text = text
            search.search(text)
        }
    }

    PopupWindow {
        id: panel

        property real reveal: 0
        property real contentsShown: 0
        property int framesUntilHidden: 0
        // From the number of results, since a list with no height creates no rows to measure
        readonly property real listHeight: Math.min(list.count, launcher.visibleRows) * launcher.rowHeight
        readonly property real inset: launcher.showSearch ? launcher.padding : launcher.dockPadding
        readonly property real targetDepth: contents.implicitHeight + 2 * inset
        property real depth: targetDepth
        readonly property real shownDepth: Math.max(0, depth * reveal)
        // The favourites alone make a dock as wide as their row, the search the full width
        // The pin button shows at the end on hover, or always with no favourites
        readonly property bool addShown: apps.items.length === 0 || launcher.adding || dockHover.hovered
        readonly property int slots: apps.items.length + (addShown ? 1 : 0)
        readonly property int dividers: apps.items.filter(item => item.divider).length
        readonly property real targetLength: launcher.showSearch ? launcher.panelWidth
            : Math.min(launcher.panelWidth, slots * launcher.favoriteSize - dividers * (launcher.favoriteSize - launcher.dividerWidth)
                + (slots - 1) * favoritesRow.spacing + 2 * inset)
        property real length: targetLength
        readonly property real start: launcher.fillet + (launcher.panelWidth - length) / 2

        Behavior on depth {
            enabled: panel.visible
            NumberAnimation { duration: launcher.spatialDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: launcher.spatialCurve }
        }
        Behavior on length {
            enabled: panel.visible
            NumberAnimation { duration: launcher.spatialDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: launcher.spatialCurve }
        }

        // Centered on the screen, standing on the bar, tall enough for the deepest panel and its overshoot
        function place() {
            const origin = launcher.bar.mapToGlobal(0, 0)
            width = launcher.panelWidth + 2 * launcher.fillet
            height = Math.ceil((launcher.visibleRows * launcher.rowHeight + field.height + 12 + 2 * launcher.padding
                + (launcher.showFavorites ? 3 * (launcher.favoriteSize + 12) : 0)) * 1.15)
            x = Math.round(origin.x + (launcher.bar.width - width) / 2)
            y = Math.round(origin.y) - height + 1
        }

        function point(along: real, across: real): string {
            return `${along} ${height - across}`
        }

        function arc(radius: real, sweep: int, along: real, across: real): string {
            return `A ${radius} ${radius} 0 0 ${sweep} ${point(along, across)}`
        }

        // The panel with a curve into the bar at each end; a shallow panel is a rounded mound rising out of the bar
        function outline(): string {
            const d = shownDepth, s = start, l = length
            if (d <= 0 || l <= 0)
                return ""
            const f = launcher.fillet
            const c = Math.min(launcher.cornerRadius, l / 2)
            const reach = f + c
            const run = d >= reach ? reach : Math.sqrt(reach * reach - (reach - d) * (reach - d))
            const meetAlong = run * f / reach
            const meetAcross = f + (d - c - f) * f / reach
            const first = s + c, last = s + l - c
            const path = [`M ${point(first - run, 0)}`]
            if (d >= reach)
                path.push(arc(f, 0, s, f), `L ${point(s, d - c)}`)
            else
                path.push(arc(f, 0, first - run + meetAlong, meetAcross))
            path.push(arc(c, 1, first, d), `L ${point(last, d)}`)
            if (d >= reach)
                path.push(arc(c, 1, s + l, d - c), `L ${point(s + l, f)}`)
            else
                path.push(arc(c, 1, last + run - meetAlong, meetAcross))
            path.push(arc(f, 0, last + run, 0), "Z")
            return path.join(" ")
        }

        function finishHiding() {
            hide()
            reveal = 0
            contentsShown = 0
            launcher.adding = false
            launcher.editing = ""
            search.deactivate()
        }

        onActiveChanged: {
            if (!active && visible && !iconPicker.visible)
                launcher.close()
        }
        onAfterAnimating: {
            if (framesUntilHidden === 0)
                return
            if (--framesUntilHidden === 0)
                finishHiding()
            else
                update()
        }

        transientParent: null
        flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.NoDropShadowWindowHint
        color: "transparent"
        title: "Frame Launcher"

        ParallelAnimation {
            id: enter

            NumberAnimation { target: panel; property: "reveal"; to: 1; duration: launcher.spatialDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: launcher.spatialCurve }
            NumberAnimation { target: panel; property: "contentsShown"; to: 1; duration: launcher.fadeDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.2, 0, 0, 1, 1, 1] }
        }

        ParallelAnimation {
            id: exit

            NumberAnimation { target: panel; property: "reveal"; to: 0; duration: launcher.spatialDuration * 0.7; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.3, 0, 0.8, 0.15, 1, 1] }
            NumberAnimation { target: panel; property: "contentsShown"; to: 0; duration: launcher.fadeDuration * 0.7; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.3, 0, 0.8, 0.15, 1, 1] }
            onFinished: {
                panel.framesUntilHidden = 2
                panel.update()
            }
        }

        // A press beside the panel closes it
        MouseArea {
            anchors.fill: parent
            onPressed: mouse => {
                if (!body.contains(mapToItem(body, mouse.x, mouse.y)))
                    launcher.close()
            }
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: launcher.panelColor
                strokeWidth: -1

                PathSvg {
                    path: panel.outline()
                }
            }
        }

        // The panel's body; the contents sit at its top, so they rise out of the bar with it
        Item {
            id: body

            x: panel.start
            y: panel.height - height
            width: panel.length
            height: panel.shownDepth
            clip: true
            Keys.onEscapePressed: launcher.close()

            HoverHandler {
                id: dockHover
            }

            Column {
                id: contents

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: panel.inset
                spacing: 12
                opacity: panel.contentsShown

                Flow {
                    id: favoritesRow

                    // The dock's final width, so the row doesn't wrap for a moment while the dock grows or shrinks
                    width: launcher.showSearch ? parent.width : panel.targetLength - 2 * panel.inset
                    visible: launcher.showFavorites
                    spacing: 4

                    // shortcut: a drop reads x only, so a row wrapped by the panel width orders by x; upgrade if docks get that long
                    Repeater {
                        id: favoriteRepeater

                        model: launcher.showFavorites && launcher.iconsReady ? apps.items : []

                        delegate: Rectangle {
                            id: favorite

                            required property var modelData
                            required property int index
                            readonly property bool divider: modelData.divider
                            readonly property bool pinned: modelData.favorite !== null
                            // Steps aside by the dragged one's width when it would drop on its other side
                            readonly property real shift: {
                                if (launcher.dragId === "" || launcher.dragId === modelData.key || !pinned)
                                    return 0
                                const from = apps.items.findIndex(item => item.key === launcher.dragId)
                                const others = index < from ? index : index - 1
                                const to = others < launcher.dragPlace ? others : others + 1
                                return to > index ? launcher.dragShift : to < index ? -launcher.dragShift : 0
                            }

                            width: divider ? launcher.dividerWidth : launcher.favoriteSize
                            height: launcher.favoriteSize
                            radius: divider ? 4 : 10
                            color: launcher.editing === modelData.key ? launcher.selectedColor
                                : favoriteHover.hovered ? launcher.hoverColor : "transparent"
                            scale: favoriteTap.pressed ? 0.88 : 1
                            z: favoriteDrag.active ? 1 : 0
                            transform: Translate {
                                x: favoriteDrag.active ? favoriteDrag.activeTranslation.x : favorite.shift

                                Behavior on x {
                                    enabled: launcher.reordering && !favoriteDrag.active
                                    NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
                                }
                            }
                            Accessible.role: Accessible.Button
                            Accessible.name: divider ? qsTr("Divider") : modelData.name
                            ToolTip.visible: favoriteHover.hovered && launcher.editing === "" && !divider
                            ToolTip.text: divider ? "" : pinned
                                ? qsTr("%1\nDrag to move, right-click to change the icon, add a divider or unpin").arg(modelData.name)
                                : qsTr("%1\nRight-click to pin it").arg(modelData.name)
                            ToolTip.delay: 500

                            Behavior on color {
                                ColorAnimation { duration: 120 }
                            }
                            Behavior on scale {
                                NumberAnimation { duration: 140; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.2, 0, 0, 1, 1, 1] }
                            }

                            // A chosen picture, or the app's own icon when there is none or it can't be read
                            Rectangle {
                                visible: favorite.divider
                                anchors.centerIn: parent
                                width: 2
                                height: parent.height * 0.6
                                radius: 1
                                color: launcher.textColor
                                opacity: 0.3
                            }

                            Image {
                                visible: !favorite.divider
                                anchors.centerIn: parent
                                width: launcher.favoriteIconSize
                                height: launcher.favoriteIconSize
                                sourceSize: Qt.size(launcher.favoriteIconSize * 2, launcher.favoriteIconSize * 2)
                                fillMode: Image.PreserveAspectFit
                                asynchronous: true
                                source: favorite.modelData.icon
                                onStatusChanged: {
                                    if (status === Image.Error && favorite.modelData.app)
                                        source = apps.appIcon(favorite.modelData.app)
                                }
                            }

                            // Under an app with windows, longer for the one in front
                            Rectangle {
                                readonly property bool front: favorite.modelData.windows.some(window => window.active)

                                visible: favorite.modelData.windows.length > 0
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 1
                                width: front ? 12 : 4
                                height: 3
                                radius: 1.5
                                color: front ? launcher.accentColor : launcher.secondaryColor

                                Behavior on width {
                                    NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
                                }
                            }

                            HoverHandler {
                                id: favoriteHover

                                cursorShape: favorite.divider ? Qt.ArrowCursor : Qt.PointingHandCursor
                            }
                            TapHandler {
                                id: favoriteTap

                                enabled: !favorite.divider
                                onTapped: {
                                    apps.activate(favorite.modelData)
                                    launcher.close()
                                }
                            }
                            // Dropped among the others by where its middle lands
                            DragHandler {
                                id: favoriteDrag

                                enabled: favorite.pinned
                                target: null
                                yAxis.enabled: false
                                onActiveChanged: {
                                    if (active) {
                                        launcher.editing = ""
                                        launcher.dragShift = favorite.width + favoritesRow.spacing
                                        launcher.dragPlace = favorite.index
                                        launcher.dragId = favorite.modelData.key
                                        launcher.reordering = true
                                        return
                                    }
                                    const place = launcher.dragPlace
                                    // Off first, so the others don't slide back before the new order lays them out
                                    launcher.reordering = false
                                    launcher.dragId = ""
                                    if (place !== favorite.index)
                                        apps.place(favorite.modelData.key, place)
                                }
                                // Others' places without their step aside, so the drop doesn't chase them
                                onActiveTranslationChanged: {
                                    if (!active)
                                        return
                                    const middle = favorite.x + favorite.width / 2 + activeTranslation.x
                                    let place = 0
                                    for (let i = 0; i < favoriteRepeater.count; i++) {
                                        const other = favoriteRepeater.itemAt(i)
                                        if (other && other !== favorite && other.pinned && other.x + other.width / 2 < middle)
                                            place++
                                    }
                                    launcher.dragPlace = place
                                }
                            }
                            TapHandler {
                                acceptedButtons: Qt.RightButton
                                onTapped: launcher.editing = launcher.editing === favorite.modelData.key ? "" : favorite.modelData.key
                            }
                        }
                    }

                    // Pins an app, or stops picking one
                    GlyphButton {
                        visible: panel.addShown
                        width: launcher.favoriteSize
                        height: launcher.favoriteSize
                        glyph: launcher.adding ? "close" : "add"
                        label: launcher.adding ? qsTr("Stop pinning") : qsTr("Pin an app")
                        onClicked: launcher.adding ? launcher.stopAdding() : launcher.startAdding()
                    }
                }

                // The right-clicked app's actions
                Row {
                    id: actionsRow

                    readonly property var item: apps.items.find(item => item.key === launcher.editing)
                    readonly property bool pinned: (item?.favorite ?? null) !== null
                    readonly property bool divider: item?.divider ?? false

                    visible: item !== undefined
                    spacing: 4

                    GlyphButton {
                        visible: actionsRow.pinned && !actionsRow.divider
                        glyph: "image"
                        label: qsTr("Change the icon")
                        onClicked: {
                            iconPicker.appId = launcher.editing
                            iconPicker.open()
                        }
                    }
                    GlyphButton {
                        visible: (actionsRow.item?.favorite?.icon ?? "") !== ""
                        glyph: "restart_alt"
                        label: qsTr("Use the app's icon")
                        onClicked: apps.setIcon(launcher.editing, "")
                    }
                    GlyphButton {
                        visible: actionsRow.pinned && !actionsRow.divider
                        glyph: "more_vert"
                        label: qsTr("Add a divider after it")
                        onClicked: {
                            apps.addDivider(launcher.editing)
                            launcher.editing = ""
                        }
                    }
                    // An open app pins as a favourite when it's one of Start's, otherwise to YASB's own list
                    GlyphButton {
                        readonly property bool yasbPinned: actionsRow.item?.task?.pinned ?? false

                        visible: actionsRow.pinned || yasbPinned || !!actionsRow.item?.app
                            || !(actionsRow.item?.task?.id ?? "window:").startsWith("window:")
                        glyph: actionsRow.pinned || yasbPinned ? "keep_off" : "keep"
                        label: actionsRow.divider ? qsTr("Remove") : actionsRow.pinned || yasbPinned ? qsTr("Unpin") : qsTr("Pin")
                        onClicked: {
                            const item = actionsRow.item
                            launcher.editing = ""
                            if (actionsRow.pinned)
                                apps.unpin(item.key)
                            else if (yasbPinned)
                                apps.tasks.unpin(item.task.id)
                            else if (item.app)
                                apps.pin(item.app.id)
                            else
                                apps.tasks.pin(item.task.id)
                        }
                    }
                }

                TextField {
                    id: field

                    width: parent.width
                    visible: launcher.showSearch
                    placeholderText: launcher.adding ? qsTr("Pick an app to pin") : launcher.placeholder
                    placeholderTextColor: launcher.placeholderColor
                    color: launcher.textColor
                    font: launcher.queryFont
                    leftPadding: 44
                    background: Item {
                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            text: launcher.adding ? "keep" : launcher.actionMode ? "palette" : "search"
                            color: launcher.accentColor
                            font.family: launcher.iconFont.family
                            font.pixelSize: 24
                        }
                    }
                    // The text itself: actionMode's binding may not have caught up yet
                    onTextEdited: {
                        if (launcher.adding)
                            launcher.listApps()
                        else if (text.startsWith(":"))
                            launcher.listActions()
                        else
                            search.search(text)
                        list.currentIndex = 0
                    }
                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Down || event.key === Qt.Key_Up)
                            launcher.select(event.key === Qt.Key_Down ? 1 : -1)
                        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                            launcher.run(list.currentIndex)
                        else if (event.key === Qt.Key_Escape && launcher.adding)
                            launcher.stopAdding()
                        else if (event.key === Qt.Key_Escape)
                            launcher.close()
                        else
                            return
                        event.accepted = true
                    }
                }

                ListView {
                    id: list

                    width: parent.width
                    height: panel.listHeight
                    visible: launcher.showSearch && count > 0
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: launcher.adding ? picks : launcher.actionMode ? actions : search.results
                    delegate: ResultRow {}
                    // Shows while the list scrolls or the pointer is on it
                    ScrollBar.vertical: ScrollBar {}
                }
            }
        }

        FileDialog {
            id: iconPicker

            property string appId

            title: qsTr("An icon for the favourite")
            nameFilters: [qsTr("Images (*.png *.jpg *.jpeg *.svg *.ico *.webp *.bmp)")]
            onAccepted: {
                apps.setIcon(appId, selectedFile.toString())
                panel.requestActivate()
            }
            onRejected: panel.requestActivate()
        }
    }

    component GlyphButton: Rectangle {
        id: glyphButton

        property string glyph
        property string label
        signal clicked

        implicitWidth: 34
        implicitHeight: 34
        radius: 12
        color: glyphHover.hovered && enabled ? launcher.hoverColor : "transparent"
        opacity: enabled ? 1 : 0.35
        Accessible.role: Accessible.Button
        Accessible.name: label
        ToolTip.visible: glyphHover.hovered
        ToolTip.text: label
        ToolTip.delay: 500

        Text {
            anchors.centerIn: parent
            text: glyphButton.glyph
            color: launcher.accentColor
            font.family: launcher.iconFont.family
            font.pixelSize: 20
        }

        HoverHandler {
            id: glyphHover

            cursorShape: Qt.PointingHandCursor
        }
        TapHandler {
            onTapped: glyphButton.clicked()
        }
    }
}
