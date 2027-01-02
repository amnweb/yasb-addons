pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "LiquidStrings.js" as Strings

// The bar's settings, in a window of their own in the middle of the screen. Every change applies at once, the bar
// keeps and saves them. The window stays open while other windows are used, so a change can be seen on the bar.
Item {
    id: root

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property var prefs: bar.prefs
    property string page: "general"
    readonly property string query: search.text.trim().toLocaleLowerCase(Qt.locale())
    readonly property var pages: [
        { name: "general", title: Strings.tr("General"), glyph: "\ue8b8" },
        { name: "appearance", title: Strings.tr("Appearance"), glyph: "\ue40a" },
        { name: "items", title: Strings.tr("Widgets"), glyph: "\ue1bd" },
        { name: "island", title: Strings.tr("Living capsule"), glyph: "\ue838" },
        { name: "clock", title: Strings.tr("Clock"), glyph: "\ue8b5" },
        { name: "notifications", title: Strings.tr("Notifications"), glyph: "\ue7f4" }
    ]
    readonly property bool found: query === "" || sections.children.some(section => section.matches === true)

    function itemTitle(name: string): string {
        switch (name) {
        case "Cpu": return Strings.tr("CPU usage")
        case "Memory": return Strings.tr("Memory usage")
        case "ActiveWindow": return Strings.tr("Active window")
        case "Clock": return Strings.tr("Clock")
        case "Media": return Strings.tr("Now playing")
        case "Weather": return Strings.tr("Weather")
        case "Focus": return Strings.tr("Focus timer")
        case "Notes": return Strings.tr("Quick note")
        case "Systray": return Strings.tr("Systray")
        case "Wallpapers": return Strings.tr("Wallpapers")
        case "Brightness": return Strings.tr("Brightness")
        case "Volume": return Strings.tr("Volume")
        case "Notifications": return Strings.tr("Notifications")
        case "ControlCenter": return Strings.tr("Control Center")
        case "PowerMenu": return Strings.tr("Power menu")
        default: return name
        }
    }

    function show(name: string) {
        search.clear()
        page = name
        view.contentY = 0
    }

    // From the bell the window opens on the bell's own settings
    function openAt(item: Item, bell: bool) {
        const wanted = bell ? "notifications" : "general"
        if (panel.visible && !panel.closing) {
            if (page === wanted)
                panel.close()
            else
                show(wanted)
            return
        }
        show(wanted)
        reset.armed = false
        panel.x = Math.round(Screen.virtualX + (Screen.width - panel.width) / 2)
        // desktopAvailableHeight is the height of all screens together
        panel.y = Math.round(Screen.virtualY + (Math.min(Screen.height, Screen.desktopAvailableHeight) - panel.height) / 2)
        panel.open()
    }

    Component.onDestruction: panel.hide()

    // The countries with known holidays, asked when their setting is looked at
    readonly property var countries: countryReader.data ?? { here: "", countries: [] }
    function countryName(code: string): string { return countries.countries.find(one => one.code === code)?.name ?? "" }
    Process {
        id: countryReader
        command: [Environment.value("SystemRoot") + "/System32/WindowsPowerShell/v1.0/powershell.exe", "-NoLogo", "-NoProfile", "-NonInteractive",
            "-WindowStyle", "Hidden", "-ExecutionPolicy", "Bypass", "-File", decodeURIComponent(String(Qt.resolvedUrl("../Clock/countries.ps1")).replace("file:///", ""))]
        shell: false
        interval: 0
        timeout: 20000
        format: "json"
        encoding: "utf-8"
    }

    component Section: ColumnLayout {
        id: section
        property string page
        property string title
        default property alias rows: card.data
        readonly property bool matches: Array.from(card.children).some(row => row.matches === true)
        Layout.fillWidth: true
        visible: root.query !== "" ? matches : page === root.page
        spacing: 7
        Label {
            visible: text !== ""
            text: section.title
            color: root.theme.colors.textSecondary
            font.pixelSize: 12
            font.weight: Font.DemiBold
            Accessible.role: Accessible.Heading
        }
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: card.implicitHeight
            radius: 14
            color: root.theme.colors.card
            border.color: root.theme.colors.cardBorder
            ColumnLayout {
                id: card
                width: parent.width
                spacing: 0
            }
        }
    }

    // A name on the left, its control on the right
    component SettingRow: Item {
        id: row
        property string text
        property string detail
        default property alias controls: controls.data
        readonly property bool matches: root.query === "" || `${text} ${detail}`.toLocaleLowerCase(Qt.locale()).includes(root.query)
        Layout.fillWidth: true
        implicitHeight: Math.max(50, names.implicitHeight + 18, controls.implicitHeight + 18)
        visible: matches
        opacity: enabled ? 1 : 0.45
        Rectangle {
            visible: row.y > 0
            x: 14
            width: parent.width - 28
            height: 1
            color: root.theme.colors.divider
        }
        ColumnLayout {
            id: names
            anchors.left: parent.left
            anchors.leftMargin: 14
            anchors.right: controls.left
            anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1
            Label { Layout.fillWidth: true; text: row.text; textFormat: Text.PlainText; wrapMode: Text.WordWrap; color: root.theme.colors.text }
            Label { Layout.fillWidth: true; visible: text !== ""; text: row.detail; wrapMode: Text.WordWrap; color: root.theme.colors.textSecondary; font.pixelSize: 11 }
        }
        RowLayout {
            id: controls
            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
        }
    }

    component SwitchRow: SettingRow {
        id: switchRow
        property bool on
        signal chosen(bool on)
        Switch {
            // Only as wide as what is seen of it, so its edge is that of the lines and buttons
            leftPadding: 0; rightPadding: 0
            Layout.preferredWidth: indicator.width
            focusPolicy: Qt.StrongFocus
            checked: switchRow.on
            Accessible.name: switchRow.text
            onToggled: { switchRow.chosen(checked); checked = Qt.binding(() => switchRow.on) }
        }
    }

    component SliderRow: SettingRow {
        id: sliderRow
        property string valueText
        property real from
        property real to
        property real step
        property real amount
        signal moved(real value)
        GlassSlider {
            systemReducedMotion: root.bar.reducedMotion
            accent: root.theme.colors.accent
            darkSurface: root.theme.dark
            Layout.preferredWidth: 190
            Layout.preferredHeight: 32
            focusPolicy: Qt.StrongFocus
            from: sliderRow.from; to: sliderRow.to; stepSize: sliderRow.step
            snapMode: Slider.SnapAlways
            value: sliderRow.amount
            Accessible.name: sliderRow.text
            onMoved: sliderRow.moved(value)
        }
        Label {
            Layout.preferredWidth: 42
            horizontalAlignment: Text.AlignRight
            text: sliderRow.valueText
            color: root.theme.colors.textSecondary
        }
    }

    component ChoiceRow: SettingRow {
        id: choiceRow
        // [value, name] each
        property var choices: []
        property var value
        signal chosen(var value)
        Repeater {
            model: choiceRow.choices
            GlassAction {
                required property var modelData
                systemReducedMotion: root.bar.reducedMotion
                implicitWidth: Math.max(82, implicitContentWidth + 24)
                implicitHeight: 32
                text: modelData[1]
                checked: choiceRow.value === modelData[0]
                selectedFill: Qt.alpha("#ffffff", 0.30 - 0.07*root.bar.lightLift)
                Accessible.role: Accessible.RadioButton
                onClicked: choiceRow.chosen(modelData[0])
            }
        }
    }

    component ActionRow: SettingRow {
        id: actionRow
        property string action
        signal clicked()
        GlassAction {
            systemReducedMotion: root.bar.reducedMotion
            implicitWidth: Math.max(96, implicitContentWidth + 26)
            implicitHeight: 32
            text: actionRow.action
            Accessible.name: `${actionRow.text}, ${text}`
            onClicked: actionRow.clicked()
        }
    }

    component Swatch: AbstractButton {
        id: swatch
        property color tone
        property bool chosen
        property real opticalCornerRadius: width / 2
        implicitWidth: 26
        implicitHeight: 26
        hoverEnabled: true
        Accessible.role: Accessible.RadioButton
        Accessible.checked: chosen
        background: Rectangle {
            radius: width / 2
            color: "transparent"
            border.width: swatch.chosen || swatch.visualFocus ? 2 : 0
            border.color: Qt.alpha("#ffffff", swatch.chosen ? 0.92 : 0.5)
        }
        contentItem: Item {
            Rectangle {
                anchors.centerIn: parent
                width: 18; height: 18
                radius: 9
                color: swatch.tone
                border.width: 1
                border.color: Qt.alpha("#ffffff", 0.28)
            }
        }
    }

    BackdropPopup {
        id: panel
        property real reveal: 0
        title: Strings.tr("Bar settings")
        width: Math.min(780, root.Screen.width - 32)
        height: Math.min(560, root.Screen.height - (root.bar.vertical ? 0 : root.bar.height) - 32, root.Screen.desktopAvailableHeight - (root.bar.vertical ? 0 : root.bar.height) - 32)
        pinned: true
        anchor: root
        theme: root.theme
        font.family: root.theme.popup.font.family
        font.pixelSize: 13
        backdropItem: surface
        enter: Move { target: panel; name: "reveal"; to: 1; duration: root.bar.reducedMotion ? 0 : 210; curve: Easing.OutCubic }
        exit: Move { target: panel; name: "reveal"; to: 0; duration: root.bar.reducedMotion ? 0 : 130; curve: Easing.InCubic }
        onVisibleChanged: if (!visible) reveal = 0

        Rectangle {
            id: surface
            anchors.fill: parent
            radius: root.theme.popup.radius
            // More text than a panel of the bar has, so its glass is darker than theirs
            color: Qt.alpha(root.theme.popup.background, root.bar.denser(0.40))
            border.width: 1
            border.color: root.theme.popup.border
            opacity: panel.reveal
            scale: root.bar.reducedMotion ? 1 : 0.96 + panel.reveal * 0.04
            PopupLight { systemReducedMotion: root.bar.reducedMotion; carrying: arranger.dragged !== "" }

            // The window moves by any place that holds no control
            MouseArea {
                property point grabbed
                anchors.fill: parent
                onPressed: mouse => {
                    forceActiveFocus()
                    const at = mapToGlobal(mouse.x, mouse.y)
                    grabbed = Qt.point(at.x - panel.x, at.y - panel.y)
                }
                onPositionChanged: mouse => {
                    const at = mapToGlobal(mouse.x, mouse.y)
                    panel.x = Math.round(at.x - grabbed.x)
                    panel.y = Math.round(at.y - grabbed.y)
                }
            }

            Rectangle {
                id: rail
                x: 1; y: 1
                width: 206
                height: parent.height - 2
                topLeftRadius: surface.radius - 1
                bottomLeftRadius: surface.radius - 1
                color: Qt.alpha("#ffffff", 0.05)

                Rectangle {
                    anchors.right: parent.right
                    width: 1
                    height: parent.height
                    color: root.theme.colors.divider
                }

                ColumnLayout {
                    x: 12; y: 14
                    width: parent.width - 25
                    height: parent.height - 26
                    spacing: 3

                    TextField {
                        id: search
                        property bool opticalHover: true
                        property real opticalCornerRadius: 12
                        Layout.fillWidth: true
                        Layout.bottomMargin: 8
                        implicitHeight: 36
                        leftPadding: 34
                        rightPadding: 10
                        maximumLength: 60
                        verticalAlignment: TextInput.AlignVCenter
                        placeholderText: Strings.tr("Search")
                        placeholderTextColor: root.theme.colors.textSecondary
                        color: root.theme.colors.text
                        Accessible.name: placeholderText
                        onTextChanged: view.contentY = 0
                        background: Rectangle {
                            radius: 12
                            color: Qt.alpha("#ffffff", 0.065)
                            border.width: search.activeFocus ? 1.5 : 1
                            border.color: Qt.alpha("#ffffff", search.activeFocus ? 0.35 : 0.115)
                            Symbol {
                                x: 10
                                anchors.verticalCenter: parent.verticalCenter
                                text: "\ue8b6"
                                size: 17
                                color: root.theme.colors.textSecondary
                            }
                        }
                    }

                    Repeater {
                        model: root.pages
                        GlassAction {
                            id: tab
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: 36
                            systemReducedMotion: root.bar.reducedMotion
                            quiet: true
                            opticalKind: "settings-tab"
                            opticalCornerRadius: 12
                            text: modelData.title
                            checked: root.query === "" && root.page === modelData.name
                            Accessible.role: Accessible.PageTab
                            onClicked: root.show(modelData.name)
                            contentItem: Row {
                                leftPadding: 4
                                spacing: 12
                                Symbol {
                                    width: 18
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: tab.modelData.glyph
                                    size: 18
                                    color: root.theme.colors.text
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: tab.text
                                    font: tab.font
                                    color: root.theme.colors.text
                                }
                            }
                        }
                    }
                    Item { Layout.fillHeight: true }
                    Label {
                        Layout.leftMargin: 14
                        text: "LiquidYASB"
                        color: root.theme.colors.textTertiary
                        font.pixelSize: 11
                    }
                }
            }

            Label {
                id: heading
                // Over the cards' edge, on the middle of the button beside it
                x: rail.width + 24
                y: Math.round(closeButton.y + (closeButton.height-height)/2)
                text: root.query !== "" ? Strings.tr("Search results") : root.pages.find(page => page.name === root.page).title
                color: root.theme.colors.text
                font.pixelSize: 20
                font.weight: Font.DemiBold
                Accessible.role: Accessible.Heading
            }
            SymbolButton {
                id: closeButton
                anchors.right: parent.right
                // Over the right edge of the cards
                anchors.rightMargin: 24
                y: 14
                systemReducedMotion: root.bar.reducedMotion
                textColor: root.theme.colors.text
                glyph: "\ue5cd"
                tip: Strings.tr("Close")
                onClicked: panel.close()
            }

            Flickable {
                id: view
                x: rail.width + 24
                y: 64
                width: parent.width - x - 8
                height: parent.height - y - 8
                contentWidth: width
                contentHeight: sections.implicitHeight + 16
                clip: true
                interactive: contentHeight > height
                flickableDirection: Flickable.VerticalFlick
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar { policy: view.interactive ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff }

                // The control that has the keyboard stays in view
                Connections {
                    target: view.Window.window
                    function onActiveFocusItemChanged() {
                        const item = view.Window.window?.activeFocusItem
                        let node = item
                        while (node && node !== view.contentItem) node = node.parent
                        if (!node || !view.interactive) return
                        const y = item.mapToItem(view.contentItem, 0, 0).y
                        if (y < view.contentY) view.contentY = Math.max(0, y - 10)
                        else if (y + item.height > view.contentY + view.height)
                            view.contentY = Math.min(view.contentHeight - view.height, y + item.height - view.height + 10)
                    }
                }

                ColumnLayout {
                    id: sections
                    width: view.width - 16
                    spacing: 16

                    Label {
                        Layout.fillWidth: true
                        Layout.topMargin: 60
                        visible: !root.found
                        horizontalAlignment: Text.AlignHCenter
                        text: Strings.tr("No setting found")
                        color: root.theme.colors.textSecondary
                    }

                    Section {
                        page: "general"
                        title: Strings.tr("Behavior")
                        SwitchRow {
                            text: Strings.tr("Hide the bar automatically")
                            detail: Strings.tr("Hides the bar until the pointer is at the edge. Stays as you leave it when YASB restarts.")
                            on: root.bar.context.autoHide
                            onChosen: on => root.bar.setAutoHide(on)
                        }
                        SwitchRow {
                            text: Strings.tr("Reduce animations")
                            on: root.prefs.reduceMotion
                            onChosen: on => root.bar.setPref("reduceMotion", on)
                        }
                    }
                    Section {
                        page: "general"
                        title: Strings.tr("Arrangement")
                        ActionRow {
                            text: Strings.tr("Start with a ready arrangement")
                            detail: Strings.tr("Plain, music or gauges. It takes the place of your widgets and controls.")
                            action: Strings.tr("Choose…")
                            onClicked: { panel.close(); root.bar.menu("Welcome")?.openNow(false) }
                        }
                    }
                    Section {
                        page: "general"
                        title: "YASB"
                        ActionRow {
                            text: Strings.tr("Config folder")
                            action: Strings.tr("Open")
                            onClicked: Qt.openUrlExternally("file:///" + FileStore.resolve("config.yaml").replace(/\\/g, "/").replace(/\/[^\/]*$/, ""))
                        }
                        ActionRow {
                            text: Strings.tr("Restart YASB")
                            action: Strings.tr("Restart")
                            onClicked: root.bar.context.reload()
                        }
                        ActionRow {
                            id: reset
                            // Asks once more before the settings go
                            property bool armed: false
                            text: Strings.tr("Restore the default settings")
                            action: armed ? Strings.tr("Reset everything?") : Strings.tr("Reset")
                            onClicked: {
                                if (armed) root.bar.resetPrefs()
                                armed = !armed
                            }
                            Timer { interval: 4000; running: reset.armed; onTriggered: reset.armed = false }
                        }
                    }

                    Section {
                        id: islandSection
                        page: "island"
                        title: Strings.tr("What the middle of the bar tells")
                        function turn(group: string, on: bool) {
                            root.bar.setPref("tells", on ? [...root.prefs.tells, group] : root.prefs.tells.filter(name => name !== group))
                        }
                        SwitchRow { text: Strings.tr("Microphone"); detail: Strings.tr("When it is turned on or off"); on: root.prefs.tells.includes("microphone"); onChosen: on => islandSection.turn("microphone", on) }
                        SwitchRow { text: Strings.tr("Focus, timers and alarms"); detail: Strings.tr("With their buttons. Off shows them in a window of their own."); on: root.prefs.tells.includes("timers"); onChosen: on => islandSection.turn("timers", on) }
                        SwitchRow { text: Strings.tr("Calendar"); detail: Strings.tr("What you wrote on a day, at its time"); on: root.prefs.tells.includes("calendar"); onChosen: on => islandSection.turn("calendar", on) }
                        SwitchRow { text: Strings.tr("Headphones and charging"); detail: Strings.tr("When a device connects or the charger is plugged in"); on: root.prefs.tells.includes("devices"); onChosen: on => islandSection.turn("devices", on) }
                        ActionRow {
                            text: Strings.tr("See how it looks")
                            action: Strings.tr("Show")
                            enabled: root.prefs.tells.length > 0
                            onClicked: root.bar.announce({ kind: "sample", group: root.prefs.tells[0], glyph: "\ue31d", ink: "#7fd6a8", title: Strings.tr("Microphone on"), seconds: 3 })
                        }
                    }
                    Section {
                        page: "items"
                        title: Strings.tr("Order on the bar")
                        BarArranger {
                            id: arranger
                            bar: root.bar
                            query: root.query
                            titleOf: root.itemTitle
                        }
                    }

                    Section {
                        page: "items"
                        title: Strings.tr("Wallpapers")
                        ActionRow {
                            text: Strings.tr("Wallpaper folder")
                            detail: root.prefs.wallpaperFolder || Strings.tr("Pictures folder")
                            action: Strings.tr("Choose folder")
                            onClicked: root.bar.chooseWallpaperFolder(surface.Window.window)
                        }
                        ActionRow {
                            text: Strings.tr("Use default folder")
                            action: Strings.tr("Reset")
                            enabled: root.prefs.wallpaperFolder !== ""
                            onClicked: root.bar.setPref("wallpaperFolder", "")
                        }
                    }
                    Section {
                        page: "items"
                        title: Strings.tr("Now playing")
                        SwitchRow { text: Strings.tr("Track name beside it"); on: root.prefs.trackName; onChosen: on => root.bar.setPref("trackName", on) }
                        SwitchRow { text: Strings.tr("Cover wall"); detail: Strings.tr("The last nine covers behind the record. They are kept only on this computer"); on: root.prefs.coverWall; onChosen: on => root.bar.setPref("coverWall", on) }
                        ActionRow {
                            readonly property var media: root.bar.widgetItem("Media")
                            text: Strings.tr("Kept covers")
                            action: Strings.tr("Clear")
                            enabled: (media?.covers.length ?? 0) > 0
                            onClicked: media.clearCovers()
                        }
                    }

                    Section {
                        page: "appearance"
                        title: Strings.tr("Text")
                        ChoiceRow {
                            text: Strings.tr("Font")
                            choices: [["inter", "Inter"], ["windows", "Windows"]]
                            value: root.prefs.typeface
                            onChosen: value => root.bar.setPref("typeface", value)
                        }
                    }

                    Section {
                        page: "appearance"
                        title: Strings.tr("Glass")
                        SwitchRow {
                            text: Strings.tr("Darker on light backgrounds")
                            detail: Strings.tr("The glass gets only as dark as the text needs. Your own levels below stay for dark backgrounds")
                            on: root.prefs.shadeBright
                            onChosen: on => root.bar.setPref("shadeBright", on)
                        }
                        SwitchRow {
                            text: Strings.tr("Higher contrast")
                            detail: Strings.tr("Darken panels and the area behind text on bright backgrounds")
                            on: root.prefs.highContrast
                            onChosen: on => root.bar.setPref("highContrast", on)
                        }
                        SliderRow {
                            text: Strings.tr("Glass darkness")
                            valueText: Strings.tr("%1%").arg(Math.round(root.prefs.tint * 100))
                            from: 0; to: 0.8; step: 0.05
                            amount: root.prefs.tint
                            onMoved: value => root.bar.setPref("tint", Math.round(value * 100) / 100)
                        }
                        SliderRow {
                            text: Strings.tr("Darkness behind the text")
                            detail: Strings.tr("The capsules the widgets sit on")
                            valueText: Strings.tr("%1%").arg(Math.round(root.prefs.capsule * 100))
                            from: 0; to: 0.6; step: 0.05
                            amount: root.prefs.capsule
                            onMoved: value => root.bar.setPref("capsule", Math.round(value * 100) / 100)
                        }
                        SliderRow {
                            text: Strings.tr("Panel darkness")
                            detail: Strings.tr("Control Center, calendar, menus and this window")
                            valueText: Strings.tr("%1%").arg(Math.round(root.prefs.panelTint * 100))
                            from: 0.14; to: 0.89; step: 0.05
                            amount: root.prefs.panelTint
                            onMoved: value => root.bar.setPref("panelTint", Math.round(value * 100) / 100)
                        }
                        SwitchRow {
                            text: Strings.tr("See the window behind the bar")
                            detail: Strings.tr("Off shows the wallpaper through the glass")
                            on: root.prefs.liveGlass
                            onChosen: on => root.bar.setPref("liveGlass", on)
                        }
                    }
                    Section {
                        page: "appearance"
                        title: Strings.tr("Glass edges")
                        SwitchRow {
                            text: Strings.tr("Lit edges on panels")
                            detail: Strings.tr("A rim that catches the light, and rounder corners")
                            on: root.prefs.edgePanel
                            onChosen: on => root.bar.setPref("edgePanel", on)
                        }
                        SwitchRow {
                            text: Strings.tr("Sharper edge on the bar")
                            detail: Strings.tr("A darker edge and a brighter highlight")
                            on: root.prefs.edgeBar
                            onChosen: on => root.bar.setPref("edgeBar", on)
                        }
                        SwitchRow {
                            text: Strings.tr("Bend the wallpaper at panel edges")
                            detail: Strings.tr("A thin strip. Left out while a window is behind the panel")
                            on: root.prefs.edgeStrip
                            onChosen: on => root.bar.setPref("edgeStrip", on)
                        }
                    }
                    Section {
                        id: toneSection
                        page: "appearance"
                        title: Strings.tr("Color tint")
                        readonly property var tones: [["#5b8def", "Blue"], ["#8b6cf0", "Purple"], ["#e06aa8", "Pink"], ["#e5605c", "Red"], ["#ea9a4b", "Orange"], ["#4fb286", "Green"], ["#3fb3c4", "Turquoise"]]
                        readonly property bool on: root.prefs.toneStrength > 0
                        readonly property bool fromWallpaper: root.prefs.toneSource === "wallpaper"
                        readonly property bool custom: !fromWallpaper && !tones.some(entry => entry[0] === root.prefs.tone)
                        property bool picking: false
                        // A colour chosen while the tint is off turns it on
                        function choose(tone: string) {
                            root.bar.setPref("tone", tone)
                            root.bar.setPref("toneSource", "own")
                            if (!on) root.bar.setPref("toneStrength", 0.2)
                        }
                        SettingRow {
                            text: Strings.tr("Color")
                            detail: toneSection.on && toneSection.fromWallpaper && root.bar.wallpaperTone === "" ? Strings.tr("This wallpaper has no clear color, so there is no tint.") : ""
                            ColumnLayout {
                                spacing: 8
                                RowLayout {
                                    Layout.alignment: Qt.AlignRight
                                    spacing: 6
                                    GlassAction {
                                        systemReducedMotion: root.bar.reducedMotion
                                        implicitHeight: 28
                                        implicitWidth: Math.max(48, implicitContentWidth + 20)
                                        text: Strings.tr("None")
                                        checked: !toneSection.on
                                        selectedFill: Qt.alpha("#ffffff", 0.30)
                                        Accessible.role: Accessible.RadioButton
                                        onClicked: { toneSection.picking = false; root.bar.setPref("toneStrength", 0) }
                                    }
                                    GlassAction {
                                        systemReducedMotion: root.bar.reducedMotion
                                        implicitHeight: 28
                                        implicitWidth: Math.max(62, implicitContentWidth + 20)
                                        text: Strings.tr("Wallpaper")
                                        checked: toneSection.on && toneSection.fromWallpaper
                                        selectedFill: Qt.alpha("#ffffff", 0.30)
                                        Accessible.role: Accessible.RadioButton
                                        onClicked: {
                                            toneSection.picking = false
                                            root.bar.setPref("toneSource", "wallpaper")
                                            if (!toneSection.on) root.bar.setPref("toneStrength", 0.2)
                                        }
                                    }
                                    GlassAction {
                                        systemReducedMotion: root.bar.reducedMotion
                                        implicitHeight: 28
                                        implicitWidth: Math.max(62, implicitContentWidth + 20)
                                        text: Strings.tr("Custom")
                                        checked: toneSection.picking || toneSection.on && toneSection.custom
                                        selectedFill: Qt.alpha("#ffffff", 0.30)
                                        onClicked: toneSection.picking = !toneSection.picking
                                    }
                                }
                                RowLayout {
                                    Layout.alignment: Qt.AlignRight
                                    spacing: 6
                                    Repeater {
                                        model: toneSection.tones
                                        Swatch {
                                            required property var modelData
                                            tone: modelData[0]
                                            chosen: toneSection.on && !toneSection.fromWallpaper && root.prefs.tone === modelData[0]
                                            Accessible.name: Strings.tr(modelData[1])
                                            onClicked: toneSection.choose(modelData[0])
                                        }
                                    }
                                }
                            }
                        }
                        SettingRow {
                            id: picker
                            // Kept apart from the colour itself: a grey has no hue, and black has no saturation
                            property real hue: 0
                            property real strength: 0
                            property real light: 0
                            property bool own: false
                            text: Strings.tr("Custom color")
                            detail: Strings.tr("Drag in the field, or type its code")
                            visible: matches && toneSection.picking
                            onVisibleChanged: {
                                read()
                                if (visible) Qt.callLater(reveal)
                            }
                            // Opened at the lower end of the page it would lie out of view
                            function reveal() {
                                const end = mapToItem(view.contentItem, 0, height).y + 16
                                if (visible && root.query === "" && end > view.contentY + view.height)
                                    view.contentY = Math.max(0, Math.min(view.contentHeight, end) - view.height)
                            }
                            function read() {
                                const tone = Qt.color(root.prefs.tone)
                                if (tone.hsvHue >= 0) hue = tone.hsvHue
                                strength = tone.hsvSaturation
                                light = tone.hsvValue
                                code.text = root.prefs.tone
                            }
                            function write() {
                                own = true
                                toneSection.choose(Qt.hsva(hue, strength, light, 1).toString())
                                code.text = root.prefs.tone
                                own = false
                            }
                            Connections {
                                target: root
                                function onPrefsChanged() { if (!picker.own && picker.visible && code.text !== root.prefs.tone) picker.read() }
                            }
                            ColumnLayout {
                                spacing: 10
                                Rectangle {
                                    id: field
                                    implicitWidth: 250
                                    implicitHeight: 118
                                    radius: 10
                                    gradient: Gradient {
                                        orientation: Gradient.Horizontal
                                        GradientStop { position: 0; color: "#ffffff" }
                                        GradientStop { position: 1; color: Qt.hsva(picker.hue, 1, 1, 1) }
                                    }
                                    Rectangle {
                                        anchors.fill: parent
                                        radius: 10
                                        border.width: 1
                                        border.color: Qt.alpha("#ffffff", 0.22)
                                        gradient: Gradient {
                                            GradientStop { position: 0; color: "#00000000" }
                                            GradientStop { position: 1; color: "#ff000000" }
                                        }
                                    }
                                    Rectangle {
                                        x: picker.strength * field.width - width / 2
                                        y: (1 - picker.light) * field.height - height / 2
                                        width: 16; height: 16
                                        radius: 8
                                        color: root.prefs.tone
                                        border.width: 2
                                        border.color: "#ffffff"
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        preventStealing: true
                                        // This shape also keeps the panel's light off the colours
                                        cursorShape: Qt.SizeAllCursor
                                        function pick(mouse) {
                                            picker.strength = Math.max(0, Math.min(1, mouse.x / width))
                                            picker.light = 1 - Math.max(0, Math.min(1, mouse.y / height))
                                            picker.write()
                                        }
                                        onPressed: mouse => pick(mouse)
                                        onPositionChanged: mouse => pick(mouse)
                                    }
                                }
                                Rectangle {
                                    id: rainbow
                                    implicitWidth: 250
                                    implicitHeight: 14
                                    radius: 7
                                    border.width: 1
                                    border.color: Qt.alpha("#ffffff", 0.22)
                                    gradient: Gradient {
                                        orientation: Gradient.Horizontal
                                        GradientStop { position: 0; color: "#ff0000" }
                                        GradientStop { position: 0.167; color: "#ffff00" }
                                        GradientStop { position: 0.333; color: "#00ff00" }
                                        GradientStop { position: 0.5; color: "#00ffff" }
                                        GradientStop { position: 0.667; color: "#0000ff" }
                                        GradientStop { position: 0.833; color: "#ff00ff" }
                                        GradientStop { position: 1; color: "#ff0000" }
                                    }
                                    Rectangle {
                                        x: picker.hue * rainbow.width - width / 2
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 18; height: 18
                                        radius: 9
                                        color: Qt.hsva(picker.hue, 1, 1, 1)
                                        border.width: 2
                                        border.color: "#ffffff"
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        anchors.margins: -5
                                        preventStealing: true
                                        cursorShape: Qt.SizeAllCursor
                                        function pick(mouse) {
                                            picker.hue = Math.max(0, Math.min(0.999, (mouse.x - 5) / rainbow.width))
                                            picker.write()
                                        }
                                        onPressed: mouse => pick(mouse)
                                        onPositionChanged: mouse => pick(mouse)
                                    }
                                }
                                TextField {
                                    id: code
                                    property bool opticalHover: true
                                    property real opticalCornerRadius: 10
                                    Layout.preferredWidth: 104
                                    implicitHeight: 32
                                    leftPadding: 12
                                    rightPadding: 8
                                    maximumLength: 7
                                    verticalAlignment: TextInput.AlignVCenter
                                    color: root.theme.colors.text
                                    Accessible.name: picker.text
                                    onTextEdited: {
                                        const tone = (text.startsWith("#") ? text : "#" + text).toLowerCase()
                                        if (!/^#[0-9a-f]{6}$/.test(tone)) return
                                        picker.own = true
                                        toneSection.choose(tone)
                                        picker.own = false
                                        const shown = text
                                        picker.read()
                                        text = shown
                                    }
                                    onEditingFinished: text = root.prefs.tone
                                    background: Rectangle {
                                        radius: 10
                                        color: Qt.alpha("#ffffff", 0.065)
                                        border.width: code.activeFocus ? 1.5 : 1
                                        border.color: Qt.alpha("#ffffff", code.activeFocus ? 0.35 : 0.115)
                                    }
                                }
                            }
                        }
                        SliderRow {
                            enabled: toneSection.on
                            text: Strings.tr("Tint strength")
                            valueText: Strings.tr("%1%").arg(Math.round(root.prefs.toneStrength * 100))
                            // Zero would turn the tint off and this slider with it
                            from: 0.05; to: 0.5; step: 0.05
                            amount: root.prefs.toneStrength
                            onMoved: value => root.bar.setPref("toneStrength", Math.round(value * 100) / 100)
                        }
                        SwitchRow {
                            enabled: toneSection.on
                            text: Strings.tr("Tint the panels too")
                            detail: Strings.tr("Control Center, calendar, menus and this window")
                            on: root.prefs.tonePanels
                            onChosen: on => root.bar.setPref("tonePanels", on)
                        }
                    }
                    Section {
                        page: "appearance"
                        title: Strings.tr("Widgets")
                        SliderRow {
                            text: Strings.tr("Space between widgets")
                            valueText: Strings.tr("%1 px").arg(root.prefs.spacing)
                            from: 6; to: 22; step: 1
                            amount: root.prefs.spacing
                            onMoved: value => root.bar.setPref("spacing", Math.round(value))
                        }
                        SwitchRow {
                            text: Strings.tr("Light under the pointer")
                            on: root.prefs.hoverLight
                            onChosen: on => root.bar.setPref("hoverLight", on)
                        }
                    }

                    Section {
                        page: "items"
                        title: Strings.tr("Active window")
                        ChoiceRow {
                            text: Strings.tr("Shows")
                            detail: Strings.tr("The whole title also tells what is open in the app.")
                            choices: [["app", Strings.tr("App name")], ["title", Strings.tr("Whole title")], ["icon", Strings.tr("Icon only")]]
                            value: root.prefs.windowLabel
                            onChosen: value => root.bar.setPref("windowLabel", value)
                        }
                    }
                    Section {
                        page: "clock"
                        ChoiceRow {
                            text: Strings.tr("Size")
                            choices: [["small", Strings.tr("Small")], ["medium", Strings.tr("Medium")], ["large", Strings.tr("Large")]]
                            value: root.prefs.clockSize
                            onChosen: value => root.bar.setPref("clockSize", value)
                        }
                        ChoiceRow {
                            text: Strings.tr("Time format")
                            choices: [[false, Strings.tr("24-hour")], [true, Strings.tr("12-hour")]]
                            value: root.prefs.clock12
                            onChosen: value => root.bar.setPref("clock12", value)
                        }
                        SwitchRow {
                            text: Strings.tr("Show seconds")
                            on: root.prefs.clockSeconds
                            onChosen: on => root.bar.setPref("clockSeconds", on)
                        }
                        SwitchRow {
                            text: Strings.tr("Show the date")
                            on: root.prefs.clockDate
                            onChosen: on => root.bar.setPref("clockDate", on)
                        }
                        SwitchRow {
                            text: Strings.tr("Week numbers")
                            on: root.prefs.weekNumbers
                            onChosen: on => root.bar.setPref("weekNumbers", on)
                        }
                        SwitchRow {
                            text: Strings.tr("Public holidays in the calendar")
                            on: root.prefs.holidays
                            onChosen: on => root.bar.setPref("holidays", on)
                        }
                        ActionRow {
                            id: countryRow
                            readonly property string chosen: root.prefs.holidayCountry
                            readonly property string here: root.countryName(root.countries.here)
                            visible: matches && root.prefs.holidays
                            text: Strings.tr("Country of the holidays")
                            detail: chosen !== "auto" ? root.countryName(chosen) || chosen
                                : !countryReader.data ? Strings.tr("Automatic") : here ? Strings.tr("Automatic: %1").arg(here)
                                : Strings.tr("Automatic, but the country set in Windows is not known. No holidays are shown.")
                            action: countryList.open ? Strings.tr("Close") : Strings.tr("Choose…")
                            onClicked: countryList.open = !countryList.open
                            onVisibleChanged: if (visible && !countryReader.running) countryReader.run(); else if (!visible) countryList.open = false
                        }
                        ColumnLayout {
                            id: countryList
                            property bool open: false
                            readonly property string query: countrySearch.text.trim().toLocaleLowerCase(Qt.locale())
                            function choose(code) {
                                root.bar.setPref("holidayCountry", code)
                                open = false
                                countrySearch.clear()
                            }
                            visible: open && countryRow.visible
                            Layout.fillWidth: true
                            Layout.leftMargin: 14
                            Layout.rightMargin: 14
                            Layout.bottomMargin: 12
                            spacing: 6
                            onVisibleChanged: if (visible) countrySearch.forceActiveFocus()
                            // All of the list is in view once it has its room
                            Connections {
                                target: view
                                enabled: countryList.visible
                                function onContentHeightChanged() {
                                    view.contentY = Math.max(0, Math.min(view.contentHeight - view.height, countryRow.mapToItem(view.contentItem, 0, 0).y - 8))
                                }
                            }
                            TextField {
                                id: countrySearch
                                property bool opticalHover: true
                                property real opticalCornerRadius: 10
                                Layout.fillWidth: true
                                implicitHeight: 32
                                leftPadding: 12
                                rightPadding: 8
                                maximumLength: 40
                                verticalAlignment: TextInput.AlignVCenter
                                placeholderText: Strings.tr("Search")
                                placeholderTextColor: root.theme.colors.textSecondary
                                color: root.theme.colors.text
                                Accessible.name: placeholderText
                                background: Rectangle {
                                    radius: 10
                                    color: Qt.alpha("#ffffff", 0.065)
                                    border.width: countrySearch.activeFocus ? 1.5 : 1
                                    border.color: Qt.alpha("#ffffff", countrySearch.activeFocus ? 0.35 : 0.115)
                                }
                            }
                            ListView {
                                id: countryView
                                Layout.fillWidth: true
                                implicitHeight: 204
                                spacing: 4
                                clip: true
                                boundsBehavior: Flickable.StopAtBounds
                                ScrollBar.vertical: ScrollBar { policy: countryView.contentHeight > countryView.height ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff }
                                model: !countryList.visible ? [] : [{ code: "auto", name: Strings.tr("Automatic") }, ...root.countries.countries]
                                    .filter(one => one.name.toLocaleLowerCase(Qt.locale()).includes(countryList.query))
                                delegate: GlassAction {
                                    required property var modelData
                                    systemReducedMotion: root.bar.reducedMotion
                                    width: ListView.view.width - 12
                                    implicitHeight: 34
                                    text: modelData.name
                                    checked: countryRow.chosen === modelData.code
                                    selectedFill: Qt.alpha("#ffffff", 0.30 - 0.07*root.bar.lightLift)
                                    Accessible.role: Accessible.RadioButton
                                    onClicked: countryList.choose(modelData.code)
                                }
                            }
                        }
                    }

                    Section {
                        page: "notifications"
                        title: Strings.tr("Arriving notifications")
                        SwitchRow {
                            text: Strings.tr("Show the app's logo on the bell")
                            on: root.prefs.arrivals
                            onChosen: on => root.bar.setPref("arrivals", on)
                        }
                        ChoiceRow {
                            enabled: root.prefs.arrivals
                            text: Strings.tr("Animation")
                            choices: [["slide", Strings.tr("Slide up")], ["grow", Strings.tr("Grow")]]
                            value: root.prefs.arrivalStyle
                            onChosen: value => { root.bar.setPref("arrivalStyle", value); root.bar.arrivalPreview() }
                        }
                        SliderRow {
                            enabled: root.prefs.arrivals
                            text: Strings.tr("Logo size")
                            valueText: Strings.tr("%1 px").arg(root.prefs.arrivalSize)
                            from: 12; to: 22; step: 1
                            amount: root.prefs.arrivalSize
                            onMoved: value => { root.bar.setPref("arrivalSize", Math.round(value)); root.bar.arrivalPreview() }
                        }
                        SliderRow {
                            enabled: root.prefs.arrivals
                            text: Strings.tr("Time on screen")
                            valueText: Strings.tr("%1 s").arg(Number(root.prefs.arrivalSeconds).toLocaleString(Qt.locale(), "f", 1))
                            from: 1; to: 6; step: 0.2
                            amount: root.prefs.arrivalSeconds
                            onMoved: value => root.bar.setPref("arrivalSeconds", Math.round(value * 10) / 10)
                        }
                        ActionRow {
                            enabled: root.prefs.arrivals
                            text: Strings.tr("See it on the bell")
                            action: Strings.tr("Try it")
                            onClicked: root.bar.arrivalPreview()
                        }
                    }
                    Section {
                        page: "notifications"
                        title: "Windows"
                        ActionRow {
                            text: Strings.tr("Windows notification center")
                            action: Strings.tr("Open")
                            onClicked: root.bar.windowsNotificationsRequested()
                        }
                    }
                }
            }
        }
    }
}
