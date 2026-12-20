pragma ComponentBehavior: Bound

import QtQuick
import "../../themes" as Themes
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../../components"
import "../../themes/ColorSchemes"
import "../../layouts/scartoni.felidbar" as Addon

Item {
    id: quickLaunch

    component Provider: QtObject {
        property bool enabled
        property string prefix
        property int priority
        property var options
    }

    component PopupIcons: QtObject {
        property string search
    }

    component Settings: QtObject {
        required property Theme theme

        // Hotkey that opens the launcher, such as "alt+space"
        property string hotkey: ""
        // active, cursor or primary: which screen's widget opens on the hotkey
        property string hotkeyScreen: "active"
        // What each search provider does: on or off, the prefix typed before a space to use it ("*" for none),
        // its order among the others, and its own options. Apps, colour, file search and GitHub notifications are on;
        // turn another on with `settings.calculator.enabled: true`.
        property Provider apps: Provider {
            enabled: true
            prefix: "*"
            priority: 0
            options: ({ show_recent: true, max_recent: 10, show_description: true })
        }

        property Provider bookmarks: Provider {
            enabled: false
            prefix: "*"
            priority: 0
            options: ({ browser: "all", profile: "Default" })
        }

        property Provider calculator: Provider {
            enabled: false
            prefix: "="
            priority: 0
        }

        property Provider clipboardHistory: Provider {
            enabled: false
            prefix: "cb"
            priority: 0
            options: ({ max_items: 30, show_preview: true })
        }

        property Provider color: Provider {
            enabled: true
            prefix: "c:"
            priority: 0
        }

        property Provider binance: Provider {
            enabled: false
            prefix: "crypto"
            priority: 0
            options: ({ pairs: ["BTC/USDT"], round: 2, open_url: false, domain: "api-gcp.binance.com" })
        }

        property Provider currency: Provider {
            enabled: false
            prefix: "$"
            priority: 0
        }

        property Provider devTools: Provider {
            enabled: false
            prefix: "dev"
            priority: 0
        }

        property Provider emoji: Provider {
            enabled: false
            prefix: ":"
            priority: 0
        }

        property Provider fileSearch: Provider {
            enabled: true
            prefix: "/"
            priority: 0
            options: ({ backend: "disk", show_path: true, show_preview: false })
        }

        property Provider githubNotifications: Provider {
            enabled: true
            prefix: "gh"
            priority: 0
            options: ({ token: "env" })
        }

        property Provider hackerNews: Provider {
            enabled: false
            prefix: "hn"
            priority: 0
            options: ({ cache_ttl: 300, max_items: 30 })
        }

        property Provider ipInfo: Provider {
            enabled: false
            prefix: "ip"
            priority: 0
        }

        property Provider killProcess: Provider {
            enabled: false
            prefix: "!"
            priority: 0
        }

        property Provider portViewer: Provider {
            enabled: false
            prefix: "pv"
            priority: 0
            options: ({ tcp_listening_only: true, include_established: false })
        }

        property Provider windowsSettings: Provider {
            enabled: false
            prefix: "@"
            priority: 0
        }

        property Provider snippets: Provider {
            enabled: false
            prefix: ";"
            priority: 0
            options: ({ type_delay: 200 })
        }

        property Provider ssh: Provider {
            enabled: false
            prefix: "ssh"
            priority: 0
            options: ({ ssh_config_path: "" })
        }

        property Provider systemCommands: Provider {
            enabled: false
            prefix: ">"
            priority: 0
        }

        property Provider unitConverter: Provider {
            enabled: false
            prefix: "~"
            priority: 0
        }

        property Provider vscode: Provider {
            enabled: false
            prefix: "vsc"
            priority: 0
            options: ({ state_storage_path: "" })
        }

        property Provider webSearch: Provider {
            enabled: false
            prefix: "?"
            priority: 0
            options: ({ engine: "google", custom_engines: [], remove_engines: [] })
        }

        property Provider windowSwitcher: Provider {
            enabled: false
            prefix: "win"
            priority: 0
        }

        property Provider windowsTerminal: Provider {
            enabled: false
            prefix: "wt"
            priority: 0
        }

        property Provider worldClock: Provider {
            enabled: false
            prefix: "tz"
            priority: 0
        }

        property Provider wsl: Provider {
            enabled: false
            prefix: "wsl"
            priority: 0
            options: ({ show_online: true })
        }

        // The most results the launcher lists, and the most each provider looks for
        property int maxResults: 50
        // With nothing typed, list the providers that have a prefix instead of the apps
        property bool homePage: false
        property string placeholder: ColorSchemes.translate("launcher.searchApps")
        property bool rememberLastQuery: false
        property bool showIcons: true
        property int resultIconSize: 24
        // The popup shows only the search bar until something is typed or a prefix is picked
        property bool compactMode: false
        // One line per result: the title on the left and the description on the right, in at most half the row
        property bool compactText: false
        property int popupWidth: 720
        property int popupHeight: 480
        property string icon: "\ue5c3"
        property int iconSize: theme.bar.iconFont.pixelSize

        property color textColor: theme.colors.text
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        property color popupColor: theme.popup.background
        property color popupBorderColor: theme.popup.border
        property color popupTextColor: theme.colors.text
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color searchBackgroundColor: theme.colors.card
        property real popupRadius: theme.popup.radius
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 14
        property font popupSmallFont
        popupSmallFont.family: theme.popup.font.family
        popupSmallFont.pixelSize: 12
        // Bold text in the preview, the search field and its glyph, each group's heading in the results, and the
        // colour's code under the picker's lens
        property font popupStrongFont
        popupStrongFont.family: theme.popup.font.family
        popupStrongFont.pixelSize: 13
        popupStrongFont.weight: 600
        property font searchFont
        searchFont.family: theme.popup.font.family
        searchFont.pixelSize: 16
        property int searchIconSize: 18
        property font sectionFont
        sectionFont.family: theme.popup.font.family
        sectionFont.pixelSize: 12
        sectionFont.weight: 600
        property font colorCodeFont
        colorCodeFont.family: theme.popup.font.family
        colorCodeFont.pointSize: 9
        colorCodeFont.weight: 700
        readonly property PopupIcons popupIcons: PopupIcons {
            search: "\ue8b6"
        }
        property font popupIconFont
        popupIconFont.family: theme.popup.iconFont.family
        popupIconFont.weight: theme.popup.iconFont.weight
        popupIconFont.variableAxes: theme.popup.iconFont.variableAxes
        // Emoji shown in place of a result's icon
        property font emojiFont
        emojiFont.family: "Segoe UI Emoji"
        property int popupOpenDuration: theme.popup.openDuration
        property int popupCloseDuration: theme.popup.closeDuration
        // The right-click menu on a result: the theme's, unless set here
        property int menuWidth: 200
        property color menuColor: theme.menu.background
        property color menuBorderColor: theme.menu.border
        property color menuTextColor: theme.colors.text
        property real menuRadius: theme.menu.radius
        property font menuFont: theme.menu.font
        property int menuOpenDuration: theme.menu.openDuration
        // The icons in the text fields' right-click menu
        property int menuIconSize: 16
        property color popupDividerColor: theme.colors.divider
        property color popupHoverColor: theme.colors.hover
        property color popupSelectedColor: Qt.alpha(theme.colors.accent, 0.14)
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: quickLaunch.theme
        hotkey: ColorSchemes.savedShortcuts.launcher
        hotkeyScreen: ColorSchemes.savedShortcuts.panelScreen
        placeholder: ColorSchemes.translate("launcher.searchApps")
        maxResults: 30
        showIcons: true
        resultIconSize: 32
        popupWidth: 450
        popupHeight: 450
        popupRadius: 14
        textColor: theme.colors.accent
    }

    readonly property bool dark: theme.dark
    property string prefix: ""
    property bool previewShown: false
    readonly property bool collapsed: settings.compactMode && prefix === "" && field.text.trim() === ""
    readonly property string positionFile: Addon.Storage.file("QuickLaunch/popup-position.txt")

    readonly property bool showBarIcon: ColorSchemes.options.quickLaunchBarIcon
    implicitWidth: showBarIcon ? settings.iconSize : 0
    implicitHeight: showBarIcon ? settings.iconSize : 0

    function toggle() {
        if (popup.visible && !popup.closing)
            popup.close()
        else
            open()
    }

    function open() {
        if (positionFile !== "" && FileStore.exists(positionFile)) {
            const saved = FileStore.read(positionFile).trim()
            const fraction = Number(saved)
            if (saved !== "" && Number.isFinite(fraction) && fraction >= 0 && fraction <= 1)
                popup.verticalPosition = fraction
        }
        if (!settings.rememberLastQuery) {
            prefix = ""
            field.text = ""
        }
        popup.open()
        search.activate(popup.window)
        field.forceActiveFocus()
        field.selectAll()
        runSearch()
    }

    function showQuery(text: string) {
        if (!popup.visible || popup.closing)
            open()
        const typed = search.prefixes.find(p => text.startsWith(`${p.prefix} `))
        if (typed) {
            setPrefix(typed.prefix, text.slice(typed.prefix.length + 1))
        } else {
            prefix = ""
            field.text = text
            runSearch()
        }
    }

    function runSearch() {
        search.search(prefix ? `${prefix} ${field.text}` : field.text)
    }

    function setPrefix(value: string, text: string) {
        prefix = value
        field.text = text
        field.forceActiveFocus()
        runSearch()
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

    function showMenu(row: int, item: Item) {
        const actions = search.contextActions(row)
        if (!actions.length)
            return
        list.currentIndex = row
        resultMenu.row = row
        resultMenu.actions = actions
        resultMenu.popup(item)
    }

    // An item of the text fields' right-click menu, its icon in menuIconSize
    component FieldMenuItem: MenuItem {
        id: action
        required property string glyph
        readonly property color ink: enabled ? quickLaunch.settings.menuTextColor : quickLaunch.theme.colors.textDisabled

        contentItem: RowLayout {
            spacing: 8
            Text {
                text: action.glyph
                color: action.ink
                font.family: quickLaunch.settings.popupIconFont.family
                font.pixelSize: quickLaunch.settings.menuIconSize
                Accessible.ignored: true
            }
            Text {
                Layout.fillWidth: true
                text: action.text
                font: action.font
                color: action.ink
                elide: Text.ElideRight
            }
        }
    }

    Text {
        id: label

        visible: quickLaunch.showBarIcon && quickLaunch.width > 0
        anchors.horizontalCenter: quickLaunch.bar.vertical ? parent.horizontalCenter : undefined
        y: Math.round((parent.height - height) / 2)
        width: quickLaunch.settings.iconSize
        height: quickLaunch.settings.iconSize
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: quickLaunch.settings.icon
        color: launcherHover.color
        font.family: quickLaunch.settings.iconFont.family
        font.weight: quickLaunch.settings.iconFont.weight
        font.variableAxes: quickLaunch.settings.iconFont.variableAxes
        // The Apps drawing is inset within the glyph; scale it without widening the bar slot.
        font.pixelSize: text === "\ue5c3" ? Math.round(quickLaunch.settings.iconSize * 7 / 6)
            : quickLaunch.settings.iconSize

        BarIconHover {
            id: launcherHover
            theme: quickLaunch.theme
            baseColor: quickLaunch.settings.textColor
            hovered: launcherArea.containsMouse
        }
    }

    MouseArea {
        id: launcherArea

        anchors.fill: parent
        visible: label.visible
        hoverEnabled: true
        activeFocusOnTab: visible
        Accessible.role: Accessible.Button
        Accessible.name: ColorSchemes.translate("launcher.quickLaunch")
        Accessible.expanded: popup.visible
        Accessible.onPressAction: quickLaunch.toggle()
        cursorShape: Qt.PointingHandCursor
        onClicked: quickLaunch.toggle()
        Keys.onReturnPressed: quickLaunch.toggle()
        Keys.onEnterPressed: quickLaunch.toggle()
        Keys.onSpacePressed: quickLaunch.toggle()
    }

    BarInfoToolTip {
        bar: quickLaunch.bar
        anchorItem: label
        hoverRequested: launcherArea.visible && launcherArea.containsMouse && !launcherArea.pressed && !popup.visible
        text: ColorSchemes.translate("launcher.quickLaunch")
        tonalDetail: true
        detail: quickLaunch.settings.hotkey !== "" ? ColorSchemes.shortcutText(quickLaunch.settings.hotkey) : ""
    }

    Hotkey {
        keys: ColorSchemes.shortcutCapture ? "" : quickLaunch.settings.hotkey
        screen: quickLaunch.settings.hotkeyScreen
        onActivated: quickLaunch.toggle()
    }

    QuickLaunchSearch {
        id: search

        maxResults: quickLaunch.settings.maxResults
        homePage: quickLaunch.settings.homePage
        providers: ({
            apps: settingsOf(quickLaunch.settings.apps),
            bookmarks: settingsOf(quickLaunch.settings.bookmarks),
            calculator: settingsOf(quickLaunch.settings.calculator),
            clipboard_history: settingsOf(quickLaunch.settings.clipboardHistory),
            color: settingsOf(quickLaunch.settings.color),
            binance: settingsOf(quickLaunch.settings.binance),
            currency: settingsOf(quickLaunch.settings.currency),
            dev_tools: settingsOf(quickLaunch.settings.devTools),
            emoji: settingsOf(quickLaunch.settings.emoji),
            file_search: settingsOf(quickLaunch.settings.fileSearch),
            github_notifications: settingsOf(quickLaunch.settings.githubNotifications),
            hacker_news: settingsOf(quickLaunch.settings.hackerNews),
            ip_info: settingsOf(quickLaunch.settings.ipInfo),
            kill_process: settingsOf(quickLaunch.settings.killProcess),
            port_viewer: settingsOf(quickLaunch.settings.portViewer),
            settings: settingsOf(quickLaunch.settings.windowsSettings),
            snippets: settingsOf(quickLaunch.settings.snippets),
            ssh: settingsOf(quickLaunch.settings.ssh),
            system_commands: settingsOf(quickLaunch.settings.systemCommands),
            unit_converter: settingsOf(quickLaunch.settings.unitConverter),
            vscode: settingsOf(quickLaunch.settings.vscode),
            web_search: settingsOf(quickLaunch.settings.webSearch),
            window_switcher: settingsOf(quickLaunch.settings.windowSwitcher),
            windows_terminal: settingsOf(quickLaunch.settings.windowsTerminal),
            world_clock: settingsOf(quickLaunch.settings.worldClock),
            wsl: settingsOf(quickLaunch.settings.wsl)
        })

        function settingsOf(provider: Provider): var {
            return Object.assign({ enabled: provider.enabled, prefix: provider.prefix, priority: provider.priority },
                provider.options)
        }

        onCloseRequested: popup.close()
        onQueryRequested: text => quickLaunch.showQuery(text)
        onColorPickRequested: prefix => {
            popup.close()
            colorPicker.prefix = prefix
            colorPicker.start()
        }
    }

    ColorPicker {
        id: colorPicker

        property string prefix

        launcherSearch: search
        frameColor: quickLaunch.settings.popupBorderColor
        labelColor: quickLaunch.settings.popupColor
        textColor: quickLaunch.settings.popupTextColor
        font: quickLaunch.settings.colorCodeFont
        onPicked: color => quickLaunch.showQuery(prefix + color)
    }

    Component.onDestruction: popup.hide()

    BackdropPopup {
        id: popup

        property real reveal: 0
        property real verticalPosition: NaN
        readonly property int screenMargin: 8
        readonly property int screenHeight: Math.min(quickLaunch.Screen.height, quickLaunch.Screen.desktopAvailableHeight)
        readonly property int expandedHeight: Math.max(1, Math.min(quickLaunch.settings.popupHeight, screenHeight - 2 * screenMargin))
        readonly property int topLimit: quickLaunch.Screen.virtualY + screenMargin
        // Reserve the expanded height so showing results never shifts the search field.
        readonly property int verticalTravel: Math.max(0, screenHeight - expandedHeight - 2 * screenMargin)

        title: ColorSchemes.translate("launcher.quickLaunch")
        width: Math.max(1, Math.min(quickLaunch.settings.popupWidth, quickLaunch.Screen.width - 2 * screenMargin))
        // The search bar with its margins and the border
        height: quickLaunch.collapsed ? Math.min(expandedHeight, searchBar.implicitHeight + 2 * 12 + 2) : expandedHeight
        x: Math.round(quickLaunch.Screen.virtualX + (quickLaunch.Screen.width - width) / 2)
        y: topLimit + Math.round(Number.isFinite(verticalPosition) ? verticalPosition * verticalTravel
            : Math.max(0, Math.min(verticalTravel, (quickLaunch.Screen.height - expandedHeight) / 3 - screenMargin)))
        anchor: quickLaunch
        font: quickLaunch.settings.popupFont
        theme: quickLaunch.theme
        backdropItem: surface
        enter: NumberAnimation { target: popup; property: "reveal"; to: 1; duration: quickLaunch.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: popup; property: "reveal"; to: 0; duration: quickLaunch.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onVisibleChanged: {
            if (!visible) {
                reveal = 0
                search.deactivate()
            }
        }

        Rectangle {
            id: surface

            anchors.fill: parent
            radius: (quickLaunch.theme as Themes.FelidbarTheme)?.popupCornerRadius ?? quickLaunch.settings.popupRadius
            color: ColorSchemes.popupSurface(quickLaunch.settings.popupColor)
            border.width: (quickLaunch.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
            border.color: quickLaunch.settings.popupBorderColor
            opacity: popup.reveal
            scale: 0.92 + popup.reveal * 0.08

            Item {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                height: searchBar.Layout.topMargin
                z: 1

                PopupDragArea {
                    property bool positionChanged: false

                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.SizeVerCursor
                    onMoved: (dx, dy) => {
                        if (dy === 0 || popup.verticalTravel === 0)
                            return
                        const offset = popup.y - popup.topLimit
                        const next = Math.max(0, Math.min(popup.verticalTravel, offset + dy))
                        if (next !== offset) {
                            popup.verticalPosition = next / popup.verticalTravel
                            positionChanged = true
                        }
                    }
                    onReleased: savePosition()
                    onCanceled: savePosition()

                    function savePosition(): void {
                        if (!positionChanged)
                            return
                        positionChanged = false
                        if (quickLaunch.positionFile !== "")
                            FileStore.write(quickLaunch.positionFile, String(popup.verticalPosition))
                    }
                }
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 1
                spacing: 0

                RowLayout {
                    id: searchBar

                    Layout.fillWidth: true
                    Layout.margins: 12
                    spacing: 0

                    TextField {
                        id: field

                        // Qt's own text menu is replaced by fieldMenu, which the right button opens
                        ContextMenu.menu: null

                        // A right-click opens the menu at the mouse cursor, on press or release as Windows sets it
                        TapHandler {
                            acceptedButtons: Qt.RightButton
                            onPressedChanged: {
                                if (pressed === (Application.styleHints.contextMenuTrigger === Qt.ContextMenuTrigger.Press))
                                    fieldMenu.popup(field)
                            }
                        }

                        Layout.fillWidth: true
                        Layout.preferredHeight: 40
                        leftPadding: prefixChip.visible ? prefixChip.x + prefixChip.width + 6 : 12
                        rightPadding: 32
                        background: Rectangle {
                            radius: 10
                            color: quickLaunch.settings.searchBackgroundColor
                        }

                        Label {
                            id: prefixChip

                            // Its text starts where the prefix was typed, so it stays in place
                            x: 12 - leftPadding
                            anchors.verticalCenter: parent.verticalCenter
                            visible: quickLaunch.prefix !== ""
                            text: quickLaunch.prefix
                            font.pixelSize: field.font.pixelSize
                            leftPadding: 8
                            rightPadding: 8
                            topPadding: 3
                            bottomPadding: 3
                            background: Rectangle {
                                radius: 4
                                color: quickLaunch.settings.popupSelectedColor
                            }
                        }

                        Text {
                            anchors.right: parent.right
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            text: quickLaunch.settings.popupIcons.search
                            color: quickLaunch.theme.colors.accent
                            font.family: quickLaunch.settings.popupIconFont.family
                            font.weight: quickLaunch.settings.popupIconFont.weight
                            font.variableAxes: quickLaunch.settings.popupIconFont.variableAxes
                            font.pixelSize: quickLaunch.settings.searchIconSize
                        }

                         placeholderText: quickLaunch.prefix
                             ? search.prefixes.find(p => p.prefix === quickLaunch.prefix)?.placeholder ?? ""
                             : quickLaunch.settings.placeholder
                         Accessible.name: placeholderText || quickLaunch.settings.placeholder
                         font: quickLaunch.settings.searchFont
                        verticalAlignment: TextInput.AlignVCenter

                        onTextEdited: {
                            const typed = search.prefixes.find(p => text.startsWith(`${p.prefix} `))
                            if (!quickLaunch.prefix && typed)
                                quickLaunch.setPrefix(typed.prefix, text.slice(typed.prefix.length + 1))
                            else
                                quickLaunch.runSearch()
                        }

                        Keys.onPressed: event => {
                            if (event.key === Qt.Key_Down || event.key === Qt.Key_Up) {
                                quickLaunch.select(event.key === Qt.Key_Down ? 1 : -1)
                            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                search.execute(list.currentIndex)
                            } else if (event.key === Qt.Key_Right && search.prediction && cursorPosition === text.length) {
                                text = search.prediction
                                quickLaunch.runSearch()
                            } else if (event.key === Qt.Key_Backspace && quickLaunch.prefix && cursorPosition === 0
                                       && selectedText === "") {
                                quickLaunch.prefix = ""
                                quickLaunch.runSearch()
                            } else if (event.key === Qt.Key_P && event.modifiers === Qt.AltModifier) {
                                quickLaunch.previewShown = !quickLaunch.previewShown
                            } else {
                                return
                            }
                            event.accepted = true
                        }

                        Label {
                            x: field.leftPadding + field.contentWidth
                            anchors.verticalCenter: parent.verticalCenter
                            visible: search.prediction !== "" && field.cursorPosition === field.text.length
                            text: search.prediction.slice(field.text.length)
                            font: field.font
                            opacity: 0.4
                        }
                    }
                }

                LoadingLine {
                    Layout.fillWidth: true
                    visible: !quickLaunch.collapsed
                    running: search.loading
                    trackColor: quickLaunch.settings.popupDividerColor
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: !quickLaunch.collapsed
                    spacing: 0

                    ListView {
                        id: list

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.margins: 6
                        clip: true
                        model: search.results
                        boundsBehavior: Flickable.StopAtBounds
                        spacing: 2
                        highlightMoveDuration: 0
                        ScrollBar.vertical: ScrollBar {}

                        Connections {
                            target: search.results

                            function onModelReset() {
                                list.currentIndex = -1
                                Qt.callLater(quickLaunch.select, 1)
                            }
                        }

                        component ResultRow: Item {
                            id: row

                            required property int index
                            required property string title
                            required property string description
                            required property string icon
                            required property string iconText
                            required property bool separator
                            required property string path

                            width: ListView.view.width
                            height: separator ? 26 : Math.max(quickLaunch.settings.showIcons ? quickLaunch.settings.resultIconSize : 0, texts.implicitHeight) + 14

                            Rectangle {
                                anchors.fill: parent
                                radius: 9
                                visible: !row.separator
                                color: row.ListView.isCurrentItem ? quickLaunch.settings.popupSelectedColor
                                    : mouse.containsMouse ? quickLaunch.settings.popupHoverColor : "transparent"
                            }

                            Rectangle {
                                anchors.left: parent.left
                                anchors.leftMargin: 3
                                anchors.verticalCenter: parent.verticalCenter
                                width: 3
                                height: 18
                                radius: width / 2
                                color: quickLaunch.theme.colors.accent
                                visible: !row.separator && row.ListView.isCurrentItem
                            }

                            Label {
                                anchors.left: parent.left
                                anchors.leftMargin: 10
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 4
                                visible: row.separator
                                text: row.title
                                color: quickLaunch.settings.popupSecondaryTextColor
                                font: quickLaunch.settings.sectionFont
                            }

                            Item {
                                id: iconBox

                                x: 10
                                anchors.verticalCenter: parent.verticalCenter
                                width: quickLaunch.settings.resultIconSize
                                height: quickLaunch.settings.resultIconSize
                                visible: quickLaunch.settings.showIcons && !row.separator

                                Image {
                                    anchors.fill: parent
                                    visible: row.icon !== ""
                                    source: row.icon
                                    sourceSize: Qt.size(quickLaunch.settings.resultIconSize, quickLaunch.settings.resultIconSize)
                                    fillMode: Image.PreserveAspectFit
                                }

                                Text {
                                    anchors.centerIn: parent
                                    visible: row.icon === ""
                                    text: row.iconText
                                    font.family: quickLaunch.settings.emojiFont.family
                                    font.pixelSize: quickLaunch.settings.resultIconSize * 0.75
                                }
                            }

                            GridLayout {
                                id: texts

                                anchors.left: iconBox.visible ? iconBox.right : parent.left
                                anchors.leftMargin: iconBox.visible ? 12 : 10
                                anchors.right: parent.right
                                anchors.rightMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                visible: !row.separator
                                columns: quickLaunch.settings.compactText ? 2 : 1
                                columnSpacing: 12
                                rowSpacing: 2

                                Label {
                                    Layout.fillWidth: true
                                    text: row.title
                                    elide: Text.ElideRight
                                    textFormat: Text.PlainText
                                }

                                Label {
                                    Layout.fillWidth: !quickLaunch.settings.compactText
                                    Layout.preferredWidth: quickLaunch.settings.compactText ? Math.min(implicitWidth, texts.width / 2) : -1
                                    horizontalAlignment: quickLaunch.settings.compactText ? Text.AlignRight : Text.AlignLeft
                                    visible: row.description !== ""
                                    text: row.description
                                    elide: Text.ElideRight
                                    textFormat: Text.PlainText
                                    color: quickLaunch.settings.popupSecondaryTextColor
                                    font: quickLaunch.settings.popupSmallFont
                                }
                            }

                            MouseArea {
                                id: mouse

                                anchors.fill: parent
                                enabled: !row.separator
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                cursorShape: Qt.PointingHandCursor
                                drag.target: row.path ? dragItem : null

                                onClicked: event => {
                                    if (event.button === Qt.RightButton)
                                        quickLaunch.showMenu(row.index, row)
                                    else {
                                        list.currentIndex = row.index
                                        search.execute(row.index)
                                    }
                                }
                            }

                            Item {
                                id: dragItem

                                Drag.active: mouse.drag.active
                                Drag.dragType: Drag.Automatic
                                Drag.supportedActions: Qt.CopyAction | Qt.LinkAction
                                Drag.mimeData: ({ "text/uri-list": `file:///${row.path.replace(/\\/g, "/")}` })
                            }
                        }

                        delegate: ResultRow {}

                    }

                    Rectangle {
                        Layout.fillHeight: true
                        Layout.preferredWidth: 1
                        visible: preview.visible
                        color: quickLaunch.settings.popupDividerColor
                    }

                    Preview {
                        id: preview

                        Layout.fillHeight: true
                        Layout.preferredWidth: Math.round(quickLaunch.settings.popupWidth * 0.4)
                        textColor: quickLaunch.settings.popupSecondaryTextColor
                        font: quickLaunch.settings.popupSmallFont
                        strongFont: quickLaunch.settings.popupStrongFont
                        editMenu: fieldMenu
                        content: list.currentIndex >= 0 ? search.preview(list.currentIndex) : ({})
                        forced: quickLaunch.previewShown
                        onAction: (id, values) => search.previewAction(list.currentIndex, id, values)
                        onCancelled: search.cancelEdit()
                    }
                }
            }

            Column {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: 30
                spacing: 8
                visible: list.count === 0 && !search.loading && !quickLaunch.collapsed

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: quickLaunch.settings.popupIcons.search
                    color: quickLaunch.settings.popupSecondaryTextColor
                    font.family: quickLaunch.settings.popupIconFont.family
                    font.weight: quickLaunch.settings.popupIconFont.weight
                    font.variableAxes: quickLaunch.settings.popupIconFont.variableAxes
                    font.pixelSize: 48
                }

                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: field.text || quickLaunch.prefix ? ColorSchemes.translate("launcher.noResults") : ColorSchemes.translate("launcher.typeToSearch")
                    color: quickLaunch.settings.popupSecondaryTextColor
                }
            }

            FieldMenu {
                id: fieldMenu
                settings: quickLaunch.settings
                outlined: (quickLaunch.theme as Themes.FelidbarTheme)?.popupOutline ?? false
                outlineColor: quickLaunch.settings.menuBorderColor

                FieldMenuItem {
                    text: ColorSchemes.translate("common.undo")
                    glyph: "\ue166"
                    enabled: fieldMenu.editor?.canUndo ?? false
                    onTriggered: fieldMenu.editor.undo()
                }
                FieldMenuItem {
                    text: ColorSchemes.translate("common.redo")
                    glyph: "\ue15a"
                    enabled: fieldMenu.editor?.canRedo ?? false
                    onTriggered: fieldMenu.editor.redo()
                }
                MenuSeparator {}
                FieldMenuItem {
                    text: ColorSchemes.translate("common.cut")
                    glyph: "\ue14e"
                    enabled: fieldMenu.editable && fieldMenu.selected
                    onTriggered: fieldMenu.editor.cut()
                }
                FieldMenuItem {
                    text: ColorSchemes.translate("common.copy")
                    glyph: "\ue14d"
                    enabled: fieldMenu.selected
                    onTriggered: fieldMenu.editor.copy()
                }
                FieldMenuItem {
                    text: ColorSchemes.translate("common.paste")
                    glyph: "\ue14f"
                    enabled: fieldMenu.editable && (fieldMenu.editor?.canPaste ?? false)
                    onTriggered: fieldMenu.editor.paste()
                }
                FieldMenuItem {
                    text: ColorSchemes.translate("common.delete")
                    glyph: "\ue92e"
                    enabled: fieldMenu.editable && fieldMenu.selected
                    onTriggered: fieldMenu.editor.remove(fieldMenu.editor.selectionStart, fieldMenu.editor.selectionEnd)
                }
                MenuSeparator {}
                FieldMenuItem {
                    text: ColorSchemes.translate("common.selectAll")
                    glyph: "\ue162"
                    onTriggered: fieldMenu.editor.selectAll()
                }
            }

            Menu {
                id: resultMenu

                property int row: -1
                property var actions: []

                popupType: Popup.Item
                // Fades in when it opens, in place of the style's growing from a third of its height
                enter: Transition {
                    NumberAnimation { property: "opacity"; from: 0; to: 1; duration: quickLaunch.settings.menuOpenDuration; easing.type: Easing.OutCubic }
                }
                topInset: 0
                leftInset: 0
                rightInset: 0
                bottomInset: 0
                font: quickLaunch.settings.menuFont
                // Active and inactive only, so disabled controls keep the style's dimmed colours
                palette.active.text: quickLaunch.settings.menuTextColor
                palette.inactive.text: quickLaunch.settings.menuTextColor

                background: Rectangle {
                    implicitWidth: quickLaunch.settings.menuWidth
                    radius: quickLaunch.settings.menuRadius
                    color: quickLaunch.settings.menuColor
                    border.width: (quickLaunch.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
                    border.color: quickLaunch.settings.menuBorderColor
                }

                Instantiator {
                    model: resultMenu.actions

                    delegate: MenuItem {
                        required property var modelData

                        text: modelData.label
                        enabled: modelData.enabled
                        onTriggered: search.runContextAction(resultMenu.row, modelData.id)
                    }

                    onObjectAdded: (index, object) => resultMenu.insertItem(index, object)
                    onObjectRemoved: (index, object) => resultMenu.removeItem(object)
                }
            }
        }
    }
}
