pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Shapes
import Yasb
import Yasb.Bar
import Yasb.Themes

// The welcome guide: on the first start it shows what the theme needs
// and whether it's installed, picks the colours and the settings (kept by ThemeSettings and config.yaml), shows where
// everything is and offers the extras; after an update it shows what changed since the version last seen. Each page
// has a picture on the left: a small screen with the frame whose panels grow out of it, and the real panel beside it.
// The version is the one in manifest.json, the notes are in changelog.json, and what was seen is kept in
// %LOCALAPPDATA%\YASB\yasbelestia.json. It shows on the main screen only; the bar menu opens it again.
Item {
    id: welcome

    required property BarBase bar
    readonly property Theme theme: bar.theme

    property int panelWidth: 880
    property int panelHeight: 600
    property color panelColor: bar.color
    property color cardColor: theme.colors.card
    property color textColor: theme.colors.text
    property color secondaryColor: theme.colors.textSecondary
    property color tertiaryColor: theme.colors.textTertiary
    property color accentColor: theme.colors.accent
    property color textOnAccentColor: theme.colors.textOnAccent
    property color hoverColor: theme.colors.hover
    property color goodColor: theme.colors.success
    property color warnColor: theme.colors.warning
    property color badColor: theme.colors.critical
    readonly property string fontFamily: theme.popup.font.family
    readonly property string iconFamily: theme.popup.iconFont.family

    readonly property bool primary: Qt.application.screens.length > 0 && Qt.application.screens[0].name === bar.screenName
    readonly property string stateFile: "%LOCALAPPDATA%/YASB/yasbelestia.json"
    readonly property var manifest: parse(FileStore.read(Qt.resolvedUrl("../../manifest.json")), {})
    readonly property int version: manifest.version ?? 0
    readonly property var changelog: parse(FileStore.read(Qt.resolvedUrl("../../changelog.json")), [])
    readonly property string configFile: localPath(Qt.resolvedUrl("../../config.yaml"))

    // "guide" or "changes"
    property string mode: "guide"
    property int page: 0
    readonly property int current: mode === "changes" ? pages.length : page
    // Notes newer than this version show in "changes"; 0 shows them all
    property int changesSince: 0
    property var checks: ({})
    property bool taskbarAutoHide: false
    // What yasbelestia.json holds: seenVersion and resume, the page to open after YASB restarted
    property var saved: ({})
    property string scheme: "scheme-smart"
    property string schemeMode: "dark"
    property string configText: ""
    // The row of "Where things are" the pictures show
    property int keyIndex: 0

    readonly property var pages: ["welcome", "check", "colours", "settings", "keys", "extras"]
    readonly property var pageNames: [qsTr("Welcome"), qsTr("What it needs"), qsTr("Colours"), qsTr("Settings"),
        qsTr("Where things are"), qsTr("Extras")]
    readonly property var notes: changelog.filter(entry => entry.version > changesSince)
    readonly property var requirements: [
        { name: "komorebi", detail: qsTr("Tiling and the workspaces"), ok: checks.komorebi, needed: true,
          fix: "winget install LGUG2Z.komorebi" },
        { name: "whkd", detail: qsTr("komorebi's keys"), ok: checks.whkd, needed: true, fix: "winget install LGUG2Z.whkd" },
        { name: "matugen", detail: qsTr("Colours from the wallpaper"), ok: checks.matugen, needed: true,
          fix: "cargo install matugen" }
    ]
    readonly property int readyCount: requirements.filter(item => item.ok).length
    readonly property var schemes: [
        { id: "scheme-smart", name: qsTr("Smart") },
        { id: "scheme-tonal-spot", name: qsTr("Tonal") },
        { id: "scheme-vibrant", name: qsTr("Vibrant") },
        { id: "scheme-expressive", name: qsTr("Expressive") },
        { id: "scheme-fidelity", name: qsTr("Fidelity") },
        { id: "scheme-monochrome", name: qsTr("Mono") }
    ]
    // zone: where the panel grows out of the frame in the picture; image: a picture of it in images/
    readonly property var keys: [
        { key: qsTr("Top edge, middle"), action: qsTr("Dashboard: overview, media, performance, weather"),
          zone: "top", image: "dashboard", hotkey: false },
        { key: qsTr("Top edge, right end"), action: qsTr("Notes and tasks"), zone: "topRight", image: "notes",
          hotkey: false },
        { key: qsTr("Right edge, middle"), action: qsTr("Volume and brightness"), zone: "right", image: "osd",
          hotkey: false },
        { key: qsTr("Right edge, bottom"), action: qsTr("Utilities: toggles, notifications, colours, Pomodoro"),
          zone: "rightBottom", image: "utilities", hotkey: false },
        { key: "Alt+Space", action: qsTr("Launcher, also a click on the bottom edge's middle"), zone: "bottom",
          image: "launcher", hotkey: true },
        { key: "Alt+B", action: qsTr("Wallpapers, on the screen under the pointer"), zone: "top", image: "wallpapers",
          hotkey: true },
        { key: "Alt+Shift+U", action: qsTr("Session menu"), zone: "right", image: "session", hotkey: true },
        { key: qsTr("Right-click a bar"), action: qsTr("Bar menu, with this guide"), zone: "left", image: "menu",
          hotkey: false }
    ]
    readonly property bool allScreens: /screens:\s*\n\s*- "\*"/.test(configText)
    readonly property bool updateCheck: !/^update_check:\s*false/m.test(configText)

    // The bar hides widgets with no size; the guide is a window of its own
    implicitWidth: 0
    implicitHeight: 0

    function parse(text: string, fallback: var): var {
        try {
            return JSON.parse(text)
        } catch (e) {
            return fallback
        }
    }

    function localPath(url: url): string {
        return decodeURIComponent(url.toString().replace("file:///", ""))
    }

    function saveState(changes: var) {
        saved = Object.assign({}, saved, changes)
        FileStore.write(stateFile, JSON.stringify(saved))
    }

    // Changes config.yaml, which YASB reloads at once
    function editConfig(pattern: var, replacement: string) {
        const next = configText.replace(pattern, replacement)
        if (next !== configText && FileStore.write(configFile, next))
            configText = next
    }

    // "guide", "changes", or a page of the guide such as "settings"
    function open(newMode: string) {
        mode = newMode === "changes" ? "changes" : "guide"
        page = Math.max(0, pages.indexOf(newMode))
        configText = FileStore.read(configFile).replace(/\r\n/g, "\n")
        check.run()
        runTaskbar("")
        const [savedScheme, savedMode] = FileStore.read(Qt.resolvedUrl("../../matugen/scheme.txt")).trim().split(/\s+/)
        if (savedScheme && savedMode) {
            scheme = savedScheme
            schemeMode = savedMode
        }
        const screen = Qt.application.screens[0]
        guide.x = screen.virtualX + (screen.width - guide.width) / 2
        guide.y = screen.virtualY + (screen.height - guide.height) / 2
        guide.show()
        guide.raise()
        guide.requestActivate()
        fadeIn.restart()
    }

    // Seen once closed, however it's closed, so it doesn't come back until the next version
    function close() {
        saveState({ seenVersion: version, resume: "" })
        guide.hide()
    }

    // "on" or "off" changes it; "" only reads whether the taskbar hides itself
    function runTaskbar(autoHide: string) {
        taskbar.command = ["powershell.exe", "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-File",
            localPath(Qt.resolvedUrl("taskbar.ps1")), ...(autoHide ? ["-AutoHide", autoHide] : [])]
        taskbar.run()
    }

    function copy(text: string) {
        clipboard.text = text
        clipboard.selectAll()
        clipboard.copy()
    }

    // YASB restarting (config.yaml changed) brings the guide back on the same page
    Component.onDestruction: {
        if (guide.visible)
            saveState({ resume: mode === "changes" ? "changes" : pages[page] })
        guide.hide()
    }

    // On the first start and after each update the fonts go in first, then the guide or the notes open
    function start() {
        const seen = saved.seenVersion ?? 0
        if (saved.resume) {
            changesSince = saved.resume === "changes" ? seen : 0
            open(saved.resume)
            saveState({ resume: "" })
        } else if (seen === 0) {
            open("guide")
        } else if (seen < version) {
            changesSince = seen
            open("changes")
        }
    }

    // Missing fonts go in at once, with the bars empty and a notice up; the guide opens after
    Component.onCompleted: {
        const families = Qt.fontFamilies()
        if (primary && !(families.includes("Rubik") && families.includes("Material Symbols Rounded"))) {
            saved = parse(FileStore.read(stateFile), {})
            Welcome.installingFonts = true
            installFonts.run()
        }
    }

    // Opened once the bars are in place
    Timer {
        interval: 2500
        running: welcome.primary && !Welcome.installingFonts && !Welcome.fontsInstalled
        onTriggered: {
            welcome.saved = welcome.parse(FileStore.read(welcome.stateFile), {})
            if ((welcome.saved.seenVersion ?? 0) < welcome.version)
                installFonts.run()
            else
                welcome.start()
        }
    }

    Connections {
        target: Welcome
        enabled: welcome.primary

        function onOpenRequested(page: string) {
            welcome.saved = welcome.parse(FileStore.read(welcome.stateFile), {})
            welcome.changesSince = 0
            welcome.open(page)
        }
    }

    // The pictures move only while the guide shows
    Timer {
        interval: 2600
        repeat: true
        running: guide.visible && welcome.mode === "guide" && welcome.page === welcome.pages.indexOf("keys")
            && !keysHover.hovered
        onTriggered: welcome.keyIndex = (welcome.keyIndex + 1) % welcome.keys.length
    }

    Process {
        id: check

        command: ["powershell.exe", "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-File",
            welcome.localPath(Qt.resolvedUrl("setup-check.ps1"))]
        format: "json"
        onFinished: welcome.checks = data ?? {}
    }

    Process {
        id: applyTheme

        onFailed: console.warn("Changing the scheme failed:", error)
    }

    Process {
        id: taskbar

        format: "json"
        onFinished: welcome.taskbarAutoHide = data === true
    }

    // The fonts in Windows for this user, no administrator rights; this YASB then loads them from there (Welcome.qml)
    Process {
        id: installFonts

        command: ["powershell.exe", "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-File",
            welcome.localPath(Qt.resolvedUrl("install-fonts.ps1"))]
        format: "json"
        onFinished: {
            if (data > 0)
                Welcome.fontsInstalled = true
            Welcome.installingFonts = false
            if (guide.visible)
                check.run()
            else
                welcome.start()
        }
        onFailed: {
            Welcome.installingFonts = false
            if (!guide.visible)
                welcome.start()
        }
    }


    // Asks for administrator rights itself, then the check runs again
    Process {
        id: installCpuTemp

        command: ["powershell.exe", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File",
            welcome.localPath(Qt.resolvedUrl("../FrameDashboard/cpu-temp.ps1")), "-Install"]
        onFinished: check.run()
    }

    TextEdit {
        id: clipboard
        visible: false
    }

    component Label: Text {
        color: welcome.textColor
        font.family: welcome.fontFamily
        font.pixelSize: 13
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
    }

    component Glyph: Text {
        color: welcome.secondaryColor
        font.family: welcome.iconFamily
        font.pixelSize: 20
    }

    // A pill button; filled for the main action
    component Pill: Rectangle {
        id: pill

        property string label
        property string glyph
        property bool filled: false
        signal clicked

        implicitWidth: pillRow.implicitWidth + 28
        implicitHeight: 36
        radius: height / 2
        color: filled ? welcome.accentColor : pillHover.hovered ? welcome.hoverColor : welcome.cardColor
        opacity: enabled ? 1 : 0.5
        scale: pillTap.pressed ? 0.95 : 1

        Behavior on color {
            ColorAnimation { duration: 160 }
        }
        Behavior on scale {
            NumberAnimation { duration: 120 }
        }

        Row {
            id: pillRow

            anchors.centerIn: parent
            spacing: 6

            Glyph {
                visible: pill.glyph !== ""
                anchors.verticalCenter: parent.verticalCenter
                text: pill.glyph
                color: pill.filled ? welcome.textOnAccentColor : welcome.textColor
                font.pixelSize: 16
            }
            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: pill.label
                color: pill.filled ? welcome.textOnAccentColor : welcome.textColor
                font.weight: 600
                wrapMode: Text.NoWrap
            }
        }

        HoverHandler {
            id: pillHover
            cursorShape: Qt.PointingHandCursor
        }
        TapHandler {
            id: pillTap
            onTapped: pill.clicked()
        }
    }

    component Heading: ColumnLayout {
        property string title
        property string subtitle

        Layout.fillWidth: true
        spacing: 4

        Label {
            Layout.fillWidth: true
            text: parent.title
            font.pixelSize: 24
            font.weight: 700
        }
        Label {
            Layout.fillWidth: true
            visible: text !== ""
            text: parent.subtitle
            color: welcome.secondaryColor
        }
    }

    // A setting: its name and a pill for each value. With key, the value is ThemeSettings' and is saved there
    component Choice: RowLayout {
        id: choice

        property string title
        property string key
        property var options: []
        property var value: key !== "" ? ThemeSettings[key] : undefined
        signal picked(var id)

        Layout.fillWidth: true
        spacing: 12

        Label {
            Layout.preferredWidth: 96
            text: choice.title
            font.weight: 600
        }
        Flow {
            Layout.fillWidth: true
            spacing: 6

            Repeater {
                model: choice.options

                Pill {
                    required property var modelData

                    implicitHeight: 30
                    label: modelData.name
                    filled: choice.value === modelData.id
                    onClicked: {
                        if (choice.key !== "")
                            ThemeSettings.set(choice.key, modelData.id)
                        choice.picked(modelData.id)
                    }
                }
            }
        }
    }

    // A small hint under a setting
    component Hint: Label {
        Layout.fillWidth: true
        Layout.leftMargin: 108
        Layout.topMargin: -4
        color: welcome.secondaryColor
        font.pixelSize: 11
    }

    // One page, or its picture: slides and fades in when it's the current one
    component Page: Item {
        id: pageItem

        required property int index
        readonly property bool active: welcome.current === index

        opacity: active ? 1 : 0
        visible: opacity > 0
        enabled: active
        transform: Translate {
            x: pageItem.active ? 0 : pageItem.index < welcome.current ? -28 : 28

            Behavior on x {
                NumberAnimation { duration: 340; easing.type: Easing.OutCubic }
            }
        }

        Behavior on opacity {
            NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
        }
    }

    // Fades a row in after the ones above it when its page shows
    component Reveal: SequentialAnimation {
        id: reveal

        required property Item item
        property int order: 0

        PropertyAction {
            target: reveal.item
            property: "opacity"
            value: 0
        }
        PauseAnimation {
            duration: 80 + reveal.order * 60
        }
        NumberAnimation {
            target: reveal.item
            property: "opacity"
            to: 1
            duration: 300
            easing.type: Easing.OutCubic
        }
    }

    // A big icon that floats up and down
    component FloatingGlyph: Glyph {
        id: floating

        property bool moving: false
        property real drift: 0

        color: welcome.accentColor
        font.pixelSize: 96
        transform: Translate {
            y: floating.drift
        }

        SequentialAnimation on drift {
            running: floating.moving
            loops: Animation.Infinite

            NumberAnimation { from: -6; to: 6; duration: 1600; easing.type: Easing.InOutSine }
            NumberAnimation { from: 6; to: -6; duration: 1600; easing.type: Easing.InOutSine }
        }
    }

    // A screen with the frame around it, a panel growing out of the frame where zone says and the pointer resting
    // there; a hotkey shows as a key in the middle instead of the pointer
    component MiniScreen: Rectangle {
        id: mini

        property string zone: "top"
        property string hotkey: ""
        property real grow: 0
        readonly property real edge: 6
        readonly property real side: 18
        // [x, y, width, height] of the panel, as parts of the screen, and the way it grows
        readonly property var panels: ({
            top: [0.28, 0, 0.44, 0.42, "down"],
            topRight: [0.7, 0, 0.27, 0.52, "down"],
            right: [0.86, 0.3, 0.14, 0.4, "left"],
            rightBottom: [0.68, 0.4, 0.32, 0.6, "left"],
            bottom: [0.3, 0.52, 0.4, 0.48, "up"],
            center: [0.32, 0.3, 0.36, 0.4, "fade"],
            left: [0, 0.4, 0.28, 0.26, "right"]
        })
        // Where the pointer rests for each zone
        readonly property var pointers: ({
            top: [0.5, 0.02], topRight: [0.9, 0.02], right: [0.985, 0.5], rightBottom: [0.985, 0.88],
            bottom: [0.5, 0.98], center: [0.5, 0.5], left: [0.03, 0.55]
        })
        readonly property var area: panels[zone] ?? panels.top
        readonly property var point: pointers[zone] ?? pointers.top

        implicitHeight: width * 10 / 16
        radius: 14
        color: welcome.panelColor
        border.width: 1
        border.color: Qt.alpha(welcome.textColor, 0.08)
        onZoneChanged: growAnimation.restart()
        onHotkeyChanged: growAnimation.restart()
        Component.onCompleted: growAnimation.restart()

        NumberAnimation {
            id: growAnimation

            target: mini
            property: "grow"
            from: 0
            to: 1
            duration: 560
            easing.type: Easing.OutBack
            easing.overshoot: 1.1
        }

        // The wallpaper inside the frame
        Rectangle {
            x: mini.side
            y: mini.edge
            width: mini.width - mini.side - mini.edge
            height: mini.height - 2 * mini.edge
            radius: 10
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.alpha(welcome.accentColor, 0.35) }
                GradientStop { position: 1; color: Qt.alpha(welcome.accentColor, 0.08) }
            }
        }

        // The name in the middle, over the panels growing behind it
        Label {
            z: 1
            x: mini.side + (mini.width - mini.side - mini.edge - width) / 2
            anchors.verticalCenter: parent.verticalCenter
            text: "yasbelestia"
            font.pixelSize: mini.width * 0.085
            font.weight: 700
            wrapMode: Text.NoWrap
        }

        // Workspaces and the clock on the left bar
        Column {
            x: (mini.side - 6) / 2
            y: 12
            spacing: 4

            Repeater {
                model: 4

                Rectangle {
                    required property int index

                    width: 6
                    height: index === 1 ? 14 : 6
                    radius: 3
                    color: index === 1 ? welcome.accentColor : welcome.tertiaryColor
                }
            }
        }
        Rectangle {
            x: (mini.side - 8) / 2
            y: mini.height - 22
            width: 8
            height: 12
            radius: 3
            color: welcome.tertiaryColor
        }

        // The panel, the colour of the frame so it seems to grow out of it, with cards on it
        Rectangle {
            id: panel

            readonly property real fullX: mini.area[0] * mini.width
            readonly property real fullY: mini.area[1] * mini.height
            readonly property real fullWidth: mini.area[2] * mini.width
            readonly property real fullHeight: mini.area[3] * mini.height
            readonly property string way: mini.area[4]
            readonly property real p: Math.max(0, mini.grow)

            x: way === "left" ? fullX + fullWidth * (1 - Math.min(1, p)) : fullX
            y: way === "up" ? fullY + fullHeight * (1 - Math.min(1, p)) : fullY
            width: way === "left" || way === "right" ? fullWidth * p : fullWidth
            height: way === "up" || way === "down" ? fullHeight * p : fullHeight
            opacity: way === "fade" ? Math.min(1, p) : 1
            radius: 10
            color: welcome.panelColor
            clip: true

            Column {
                x: 10 + (panel.way === "right" ? mini.side - 4 : 0)
                y: 10 + (panel.way === "down" ? mini.edge : 0)
                width: panel.fullWidth - 20 - (panel.way === "right" ? mini.side : 0)
                    - (panel.way === "left" ? mini.edge : 0)
                spacing: 5
                opacity: Math.min(1, panel.p)

                Repeater {
                    model: 3

                    Rectangle {
                        required property int index

                        width: parent.width * (index === 0 ? 1 : index === 1 ? 0.75 : 0.5)
                        height: Math.max(4, panel.fullHeight * 0.14)
                        radius: height / 2
                        color: index === 0 ? Qt.alpha(welcome.accentColor, 0.7) : welcome.cardColor
                    }
                }
            }
        }

        // The pointer
        Rectangle {
            visible: mini.hotkey === ""
            x: mini.point[0] * mini.width - width / 2
            y: mini.point[1] * mini.height - height / 2
            width: 12
            height: 12
            radius: 6
            color: welcome.textColor
            border.width: 2
            border.color: welcome.accentColor

            Behavior on x {
                NumberAnimation { duration: 420; easing.type: Easing.OutCubic }
            }
            Behavior on y {
                NumberAnimation { duration: 420; easing.type: Easing.OutCubic }
            }
        }

        // The hotkey
        Rectangle {
            visible: mini.hotkey !== ""
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.horizontalCenterOffset: mini.side / 2
            y: mini.zone === "bottom" ? mini.height * 0.3 - height / 2 : mini.height * 0.7 - height / 2
            width: hotkeyLabel.implicitWidth + 20
            height: 28
            radius: 8
            color: welcome.textColor
            scale: Math.min(1, Math.max(0, mini.grow))

            Label {
                id: hotkeyLabel

                anchors.centerIn: parent
                text: mini.hotkey
                color: welcome.panelColor
                font.pixelSize: 12
                font.weight: 700
                wrapMode: Text.NoWrap
            }
        }
    }

    // The weather service, only while the guide shows
    Loader {
        id: forecast

        active: guide.visible
        sourceComponent: WeatherForecast {
            locationId: "weather"
        }
    }

    // Up while the fonts install; the system font shows it, as the theme's aren't there yet
    Window {
        id: fontsNotice

        readonly property var screen: Qt.application.screens[0]

        visible: welcome.primary && Welcome.installingFonts === true
        width: 420
        height: 96
        x: screen.virtualX + (screen.width - width) / 2
        y: screen.virtualY + (screen.height - height) / 2
        flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.NoDropShadowWindowHint
        color: "transparent"
        title: "yasbelestia"

        Rectangle {
            anchors.fill: parent
            radius: 24
            color: welcome.panelColor
            border.width: 1
            border.color: welcome.theme.colors.border

            Column {
                anchors.centerIn: parent
                spacing: 4

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: qsTr("Setting up yasbelestia")
                    color: welcome.textColor
                    font.pixelSize: 16
                    font.weight: 600
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: qsTr("Installing its fonts…")
                    color: welcome.secondaryColor
                    font.pixelSize: 12
                }
            }
        }
    }

    Window {
        id: guide

        width: welcome.panelWidth
        height: welcome.panelHeight
        flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.NoDropShadowWindowHint
        color: "transparent"
        title: "yasbelestia"

        Rectangle {
            id: card

            anchors.fill: parent
            radius: 28
            color: welcome.panelColor
            border.width: 1
            border.color: welcome.theme.colors.border
            focus: true
            Keys.onEscapePressed: welcome.close()
            Keys.onRightPressed: if (welcome.mode === "guide" && welcome.page < welcome.pages.length - 1) welcome.page++
            Keys.onLeftPressed: if (welcome.mode === "guide" && welcome.page > 0) welcome.page--

            ParallelAnimation {
                id: fadeIn

                NumberAnimation {
                    target: card
                    property: "opacity"
                    from: 0
                    to: 1
                    duration: 300
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: card
                    property: "scale"
                    from: 0.96
                    to: 1
                    duration: 380
                    easing.type: Easing.OutBack
                }
            }

            Glyph {
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 18
                z: 1
                text: "close"
                color: closeHover.hovered ? welcome.textColor : welcome.secondaryColor

                HoverHandler {
                    id: closeHover
                    cursorShape: Qt.PointingHandCursor
                }
                TapHandler {
                    onTapped: welcome.close()
                }
            }

            RowLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 0

                // The pictures
                Rectangle {
                    Layout.preferredWidth: 340
                    Layout.fillHeight: true
                    radius: 20
                    color: welcome.cardColor
                    clip: true

                    // Welcome: the frame, its panels growing out in turn
                    Page {
                        id: welcomePicture

                        index: 0
                        anchors.fill: parent

                        property int step: 0
                        readonly property var zones: ["top", "rightBottom", "bottom", "topRight", "right"]

                        Timer {
                            interval: 1700
                            repeat: true
                            running: guide.visible && welcomePicture.active
                            onTriggered: welcomePicture.step = (welcomePicture.step + 1) % welcomePicture.zones.length
                        }

                        MiniScreen {
                            anchors.centerIn: parent
                            width: parent.width - 48
                            zone: welcomePicture.zones[welcomePicture.step]
                        }
                    }

                    // What it needs: how much of it is ready, in a ring
                    Page {
                        index: 1
                        anchors.fill: parent

                        Shape {
                            id: ring

                            property real progress: welcome.readyCount / welcome.requirements.length

                            anchors.centerIn: parent
                            width: 180
                            height: 180
                            preferredRendererType: Shape.CurveRenderer

                            Behavior on progress {
                                NumberAnimation { duration: 700; easing.type: Easing.OutCubic }
                            }

                            ShapePath {
                                fillColor: "transparent"
                                strokeColor: Qt.alpha(welcome.textColor, 0.08)
                                strokeWidth: 12
                                capStyle: ShapePath.RoundCap

                                PathAngleArc {
                                    centerX: 90
                                    centerY: 90
                                    radiusX: 80
                                    radiusY: 80
                                    startAngle: -90
                                    sweepAngle: 360
                                }
                            }
                            ShapePath {
                                fillColor: "transparent"
                                strokeColor: ring.progress >= 1 ? welcome.goodColor : welcome.accentColor
                                strokeWidth: 12
                                capStyle: ShapePath.RoundCap

                                PathAngleArc {
                                    centerX: 90
                                    centerY: 90
                                    radiusX: 80
                                    radiusY: 80
                                    startAngle: -90
                                    sweepAngle: 360 * Math.max(0.001, ring.progress)
                                }
                            }
                        }
                        Column {
                            anchors.centerIn: ring

                            Label {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: welcome.readyCount + "/" + welcome.requirements.length
                                font.pixelSize: 36
                                font.weight: 700
                            }
                            Label {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: check.running ? qsTr("Checking…")
                                    : welcome.readyCount === welcome.requirements.length ? qsTr("All set") : qsTr("Ready")
                                color: welcome.secondaryColor
                            }
                        }
                    }

                    // Colours: the theme's own, which change as soon as a scheme is applied
                    Page {
                        id: coloursPicture

                        index: 2
                        anchors.fill: parent

                        Grid {
                            anchors.centerIn: parent
                            columns: 3
                            spacing: 16

                            Repeater {
                                model: [welcome.accentColor, welcome.textColor, welcome.secondaryColor,
                                    welcome.panelColor, welcome.goodColor, welcome.warnColor, welcome.badColor,
                                    welcome.hoverColor, welcome.textOnAccentColor]

                                Rectangle {
                                    id: swatch

                                    required property color modelData
                                    required property int index

                                    width: 56
                                    height: 56
                                    radius: 28
                                    color: modelData
                                    border.width: 1
                                    border.color: Qt.alpha(welcome.textColor, 0.12)

                                    Behavior on color {
                                        ColorAnimation { duration: 600 }
                                    }

                                    SequentialAnimation {
                                        running: coloursPicture.active
                                        PropertyAction { target: swatch; property: "scale"; value: 0 }
                                        PauseAnimation { duration: 60 + swatch.index * 45 }
                                        NumberAnimation {
                                            target: swatch
                                            property: "scale"
                                            to: 1
                                            duration: 360
                                            easing.type: Easing.OutBack
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Settings: what they look like with the choices made
                    Page {
                        id: settingsPicture

                        index: 3
                        anchors.fill: parent

                        property date now: new Date()

                        Timer {
                            interval: 1000
                            repeat: true
                            running: guide.visible && settingsPicture.active
                            onTriggered: settingsPicture.now = new Date()
                        }

                        Column {
                            anchors.centerIn: parent
                            spacing: 18

                            Label {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: Qt.formatTime(settingsPicture.now, ThemeSettings.use24Hour ? "HH:mm" : "h:mm AP")
                                font.pixelSize: 56
                                font.weight: 700
                            }
                            Repeater {
                                model: [
                                    { glyph: "partly_cloudy_day", text: ThemeSettings.units === "imperial" ? "72°F · 8 mph" : "22°C · 13 km/h" },
                                    { glyph: "videocam", text: ThemeSettings.recorder === "obs" ? "OBS Studio" : qsTr("NVIDIA app") },
                                    { glyph: "monitor", text: welcome.allScreens ? qsTr("Every screen") : qsTr("Main screen") },
                                    { glyph: "update", text: welcome.updateCheck ? qsTr("Looks for updates") : qsTr("No update check") }
                                ]

                                Row {
                                    required property var modelData

                                    spacing: 10

                                    Glyph {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: parent.modelData.glyph
                                        color: welcome.accentColor
                                    }
                                    Label {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: parent.modelData.text
                                        wrapMode: Text.NoWrap
                                    }
                                }
                            }
                        }
                    }

                    // Where things are: the frame with that panel, and a picture of the panel
                    Page {
                        index: 4
                        anchors.fill: parent

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 24
                            spacing: 16

                            MiniScreen {
                                Layout.fillWidth: true
                                zone: welcome.keys[welcome.keyIndex].zone
                                hotkey: welcome.keys[welcome.keyIndex].hotkey ? welcome.keys[welcome.keyIndex].key : ""
                            }
                            Item {
                                Layout.fillWidth: true
                                Layout.fillHeight: true

                                Image {
                                    id: panelImage

                                    anchors.fill: parent
                                    visible: source.toString() !== ""
                                    source: welcome.keys[welcome.keyIndex].image !== ""
                                        ? Qt.resolvedUrl("images/" + welcome.keys[welcome.keyIndex].image + ".png") : ""
                                    fillMode: Image.PreserveAspectFit
                                    asynchronous: true
                                    smooth: true
                                    mipmap: true
                                    onSourceChanged: imageFade.restart()

                                    NumberAnimation {
                                        id: imageFade

                                        target: panelImage
                                        property: "opacity"
                                        from: 0
                                        to: 1
                                        duration: 400
                                        easing.type: Easing.OutCubic
                                    }
                                }
                                Glyph {
                                    anchors.centerIn: parent
                                    visible: !panelImage.visible
                                    text: welcome.keys[welcome.keyIndex].zone === "left" ? "menu" : "power_settings_new"
                                    color: welcome.accentColor
                                    font.pixelSize: 64
                                }
                            }
                        }
                    }

                    // Extras
                    Page {
                        id: extrasPicture

                        index: 5
                        anchors.fill: parent

                        FloatingGlyph {
                            anchors.centerIn: parent
                            moving: guide.visible && extrasPicture.active
                            text: "thermostat"
                        }
                    }

                    // What changed
                    Page {
                        id: changesPicture

                        index: 6
                        anchors.fill: parent

                        FloatingGlyph {
                            anchors.centerIn: parent
                            moving: guide.visible && changesPicture.active
                            text: "new_releases"
                        }
                        Label {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 40
                            text: qsTr("Version %1").arg(welcome.version)
                            color: welcome.secondaryColor
                            font.weight: 600
                        }
                    }
                }

                // The pages
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.margins: 24
                    Layout.leftMargin: 32
                    spacing: 16

                    Label {
                        visible: welcome.mode === "guide"
                        text: qsTr("Step %1 of %2 · %3").arg(welcome.page + 1).arg(welcome.pages.length)
                            .arg(welcome.pageNames[welcome.page])
                        color: welcome.accentColor
                        font.pixelSize: 12
                        font.weight: 600
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        // Welcome
                        Page {
                            index: 0
                            anchors.fill: parent

                            ColumnLayout {
                                anchors.fill: parent
                                spacing: 16

                                Item {
                                    Layout.fillHeight: true
                                }
                                Glyph {
                                    id: wave

                                    text: "waving_hand"
                                    color: welcome.accentColor
                                    font.pixelSize: 48
                                    transformOrigin: Item.BottomRight

                                    SequentialAnimation on rotation {
                                        running: guide.visible && welcome.current === 0
                                        loops: Animation.Infinite

                                        NumberAnimation { to: 14; duration: 180; easing.type: Easing.InOutSine }
                                        NumberAnimation { to: -8; duration: 180; easing.type: Easing.InOutSine }
                                        NumberAnimation { to: 14; duration: 180; easing.type: Easing.InOutSine }
                                        NumberAnimation { to: 0; duration: 180; easing.type: Easing.InOutSine }
                                        PauseAnimation { duration: 2200 }
                                    }
                                }
                                Heading {
                                    title: qsTr("Welcome to yasbelestia")
                                    subtitle: qsTr("A frame around your screen, with panels that grow out of it and colours taken from your wallpaper. This short guide checks what the theme needs, sets it up and shows where everything is.")
                                }
                                Label {
                                    Layout.fillWidth: true
                                    text: qsTr("Version %1 · ← and → move between the pages").arg(welcome.version)
                                    color: welcome.tertiaryColor
                                    font.pixelSize: 12
                                }
                                Item {
                                    Layout.fillHeight: true
                                }
                            }
                        }

                        // What the theme needs
                        Page {
                            id: checkPage

                            index: 1
                            anchors.fill: parent

                            ColumnLayout {
                                anchors.fill: parent
                                spacing: 12

                                Heading {
                                    title: qsTr("What it needs")
                                    subtitle: check.running ? qsTr("Checking…") : qsTr("Install what's missing, then check again.")
                                }

                                Repeater {
                                    model: welcome.requirements

                                    RowLayout {
                                        id: requirement

                                        required property var modelData
                                        required property int index

                                        Layout.fillWidth: true
                                        spacing: 12

                                        Reveal {
                                            item: requirement
                                            order: requirement.index
                                            running: checkPage.active
                                        }

                                        Glyph {
                                            text: requirement.modelData.ok ? "check_circle" : "error"
                                            color: requirement.modelData.ok ? welcome.goodColor : welcome.badColor
                                        }
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 0

                                            Label {
                                                text: requirement.modelData.name
                                                font.weight: 600
                                            }
                                            Label {
                                                Layout.fillWidth: true
                                                text: requirement.modelData.detail
                                                color: welcome.secondaryColor
                                                font.pixelSize: 11
                                            }
                                        }
                                        // How to get it: a command to copy
                                        Pill {
                                            visible: !requirement.modelData.ok
                                            implicitHeight: 30
                                            glyph: "content_copy"
                                            label: requirement.modelData.fix
                                            onClicked: welcome.copy(requirement.modelData.fix)
                                        }
                                    }
                                }

                                // Installed on its own, so it isn't counted in the ring; the button tries again
                                RowLayout {
                                    id: fontsRow

                                    Layout.fillWidth: true
                                    Layout.topMargin: 8
                                    spacing: 12

                                    Reveal {
                                        item: fontsRow
                                        order: welcome.requirements.length
                                        running: checkPage.active
                                    }

                                    Glyph {
                                        text: welcome.checks.fonts ? "check_circle" : "error"
                                        color: welcome.checks.fonts ? welcome.goodColor : welcome.badColor
                                    }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 0

                                        Label {
                                            text: qsTr("Fonts in Windows")
                                            font.weight: 600
                                        }
                                        Label {
                                            Layout.fillWidth: true
                                            text: qsTr("Rubik and Material Symbols, downloaded from Google and installed on the first start for your user, without administrator rights.")
                                            color: welcome.secondaryColor
                                            font.pixelSize: 11
                                        }
                                    }
                                    Pill {
                                        implicitHeight: 30
                                        enabled: !welcome.checks.fonts && !installFonts.running
                                        glyph: welcome.checks.fonts ? "check" : "download"
                                        label: welcome.checks.fonts ? qsTr("Installed") : installFonts.running ? qsTr("Installing…")
                                            : qsTr("Install")
                                        onClicked: installFonts.run()
                                    }
                                }

                                Item {
                                    Layout.fillHeight: true
                                }
                                Pill {
                                    glyph: "refresh"
                                    label: qsTr("Check again")
                                    enabled: !check.running
                                    onClicked: check.run()
                                }
                            }
                        }

                        // Colours
                        Page {
                            index: 2
                            anchors.fill: parent

                            ColumnLayout {
                                anchors.fill: parent
                                spacing: 16

                                Heading {
                                    title: qsTr("Colours")
                                    subtitle: qsTr("The colours come from your wallpaper and follow it when it changes. Pick how they are drawn; the utilities panel and the launcher's : actions change them later.")
                                }
                                Flow {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Repeater {
                                        model: welcome.schemes

                                        Pill {
                                            required property var modelData

                                            label: modelData.name
                                            filled: welcome.scheme === modelData.id
                                            onClicked: welcome.scheme = modelData.id
                                        }
                                    }
                                }
                                Row {
                                    spacing: 8

                                    Pill {
                                        glyph: "dark_mode"
                                        label: qsTr("Dark")
                                        filled: welcome.schemeMode === "dark"
                                        onClicked: welcome.schemeMode = "dark"
                                    }
                                    Pill {
                                        glyph: "light_mode"
                                        label: qsTr("Light")
                                        filled: welcome.schemeMode === "light"
                                        onClicked: welcome.schemeMode = "light"
                                    }
                                }
                                Item {
                                    Layout.fillHeight: true
                                }
                                Pill {
                                    glyph: applyTheme.running ? "hourglass_top" : "palette"
                                    label: applyTheme.running ? qsTr("Applying…") : qsTr("Apply")
                                    enabled: !applyTheme.running && welcome.checks.matugen === true
                                    onClicked: {
                                        applyTheme.command = ["powershell.exe", "-NoProfile", "-NonInteractive", "-ExecutionPolicy",
                                            "Bypass", "-File", welcome.localPath(Qt.resolvedUrl("../../matugen/apply.ps1")),
                                            "-Scheme", welcome.scheme, "-Mode", welcome.schemeMode]
                                        applyTheme.run()
                                    }
                                }
                            }
                        }

                        // Settings
                        Page {
                            index: 3
                            anchors.fill: parent

                            Flickable {
                                anchors.fill: parent
                                contentHeight: settingsColumn.implicitHeight
                                boundsBehavior: Flickable.StopAtBounds
                                clip: true

                                ColumnLayout {
                                    id: settingsColumn

                                    width: parent.width
                                    spacing: 12

                                    Heading {
                                        title: qsTr("Settings")
                                        subtitle: qsTr("Kept across updates of the theme.")
                                    }

                                    // The weather's place, found by name and saved by YASB's weather service
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 12

                                        Label {
                                            Layout.preferredWidth: 96
                                            Layout.alignment: Qt.AlignTop
                                            Layout.topMargin: 8
                                            text: qsTr("Weather")
                                            font.weight: 600
                                        }
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 6

                                            TextField {
                                                id: placeField

                                                // The saved place as it shows in the field: its name and region
                                                readonly property string saved: forecast.item?.hasLocation
                                                    ? forecast.item.location.name + ", " + forecast.item.location.region : ""
                                                // The field shows the saved place until the user types
                                                property bool typing: false

                                                Layout.fillWidth: true
                                                // Fluent reads these from a style config that isn't there once the background is replaced
                                                leftPadding: 14
                                                rightPadding: 14
                                                topPadding: 8
                                                bottomPadding: 8
                                                topInset: 0
                                                bottomInset: 0
                                                leftInset: 0
                                                rightInset: 0
                                                placeholderText: qsTr("Search a place, such as New York")
                                                placeholderTextColor: welcome.secondaryColor
                                                color: welcome.textColor
                                                font.family: welcome.fontFamily
                                                font.pixelSize: 13
                                                background: Rectangle {
                                                    radius: height / 2
                                                    color: welcome.cardColor
                                                }
                                                // Searches as the user types (the service waits for a pause)
                                                onTextEdited: {
                                                    typing = true
                                                    forecast.item?.search(text)
                                                }
                                                onSavedChanged: {
                                                    if (!typing)
                                                        text = saved
                                                }
                                                // Leaving it half typed puts the saved place back
                                                onActiveFocusChanged: {
                                                    if (!activeFocus) {
                                                        typing = false
                                                        text = saved
                                                    }
                                                }
                                                Component.onCompleted: text = saved
                                            }

                                            ListView {
                                                Layout.fillWidth: true
                                                implicitHeight: Math.min(contentHeight, 96)
                                                visible: placeField.typing && placeField.text.length >= 2
                                                clip: true
                                                model: forecast.item?.searchResults ?? []

                                                delegate: Rectangle {
                                                    id: result

                                                    required property var modelData

                                                    width: ListView.view.width
                                                    implicitHeight: 32
                                                    radius: 8
                                                    color: resultHover.hovered ? welcome.hoverColor : "transparent"

                                                    Label {
                                                        anchors.left: parent.left
                                                        anchors.right: parent.right
                                                        anchors.leftMargin: 12
                                                        anchors.verticalCenter: parent.verticalCenter
                                                        text: result.modelData.name + " · " + result.modelData.region
                                                        wrapMode: Text.NoWrap
                                                        elide: Text.ElideRight
                                                    }
                                                    HoverHandler {
                                                        id: resultHover
                                                        cursorShape: Qt.PointingHandCursor
                                                    }
                                                    TapHandler {
                                                        onTapped: {
                                                            forecast.item.setLocation(result.modelData)
                                                            placeField.typing = false
                                                            placeField.text = placeField.saved
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    Choice {
                                        title: qsTr("Units")
                                        key: "units"
                                        options: [{ id: "metric", name: qsTr("Metric · °C, km/h") }, { id: "imperial", name: qsTr("Imperial · °F, mph") }]
                                    }
                                    Choice {
                                        title: qsTr("Clock")
                                        key: "clock"
                                        options: [{ id: "auto", name: qsTr("As Windows") }, { id: "24h", name: "24h" }, { id: "12h", name: "12h" }]
                                    }
                                    Choice {
                                        title: qsTr("Recorder")
                                        key: "recorder"
                                        options: [{ id: "nvidia", name: qsTr("NVIDIA · Alt+F9") }, { id: "obs", name: "OBS Studio" }]
                                    }
                                    // OBS is driven through its WebSocket server, which has to be turned on in OBS
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        Layout.leftMargin: 108
                                        Layout.topMargin: -6
                                        visible: ThemeSettings.recorder === "obs"
                                        spacing: 6

                                        Label {
                                            Layout.fillWidth: true
                                            text: qsTr("Turn on OBS's WebSocket server in Tools > WebSocket Server Settings, and give its password here when authentication is on.")
                                            color: welcome.secondaryColor
                                            font.pixelSize: 11
                                        }
                                        TextField {
                                            Layout.fillWidth: true
                                            // Fluent reads these from a style config that isn't there once the background is replaced
                                            leftPadding: 14
                                            rightPadding: 14
                                            topPadding: 6
                                            bottomPadding: 6
                                            topInset: 0
                                            bottomInset: 0
                                            leftInset: 0
                                            rightInset: 0
                                            text: ThemeSettings.obsPassword
                                            echoMode: TextInput.Password
                                            placeholderText: qsTr("WebSocket password, empty without one")
                                            placeholderTextColor: welcome.secondaryColor
                                            color: welcome.textColor
                                            font.family: welcome.fontFamily
                                            font.pixelSize: 12
                                            background: Rectangle {
                                                radius: height / 2
                                                color: welcome.cardColor
                                            }
                                            onEditingFinished: ThemeSettings.set("obsPassword", text)
                                        }
                                    }
                                    Choice {
                                        title: qsTr("Wallpapers")
                                        key: "wallpaperSource"
                                        options: [{ id: "auto", name: qsTr("Automatic") }, { id: "folders", name: qsTr("Pictures") }]
                                            .concat(welcome.checks.wallpaperEngine ? [{ id: "wallpaperengine", name: "Wallpaper Engine" }] : [])
                                    }
                                    // These change config.yaml; YASB reloads it and the guide comes back here
                                    Choice {
                                        title: qsTr("Screens")
                                        value: welcome.allScreens ? "all" : "primary"
                                        options: [{ id: "primary", name: qsTr("Main screen") }, { id: "all", name: qsTr("Every screen") }]
                                        onPicked: id => welcome.editConfig(/(screens:\s*\n\s*- )(?:"\*"|primary)/g,
                                            "$1" + (id === "all" ? "\"*\"" : "primary"))
                                    }
                                    Choice {
                                        title: qsTr("Updates")
                                        value: welcome.updateCheck
                                        options: [{ id: true, name: qsTr("Check on start") }, { id: false, name: qsTr("Off") }]
                                        onPicked: id => welcome.editConfig(/^update_check:\s*(true|false)/m, "update_check: " + id)
                                    }
                                    Hint {
                                        text: qsTr("YASB tells you when a new version of itself is out. The theme updates with: yasbc addons update ashbornxs.yasbelestia")
                                    }
                                    // The frame takes the taskbar's place
                                    Choice {
                                        title: qsTr("Taskbar")
                                        value: welcome.taskbarAutoHide
                                        options: [{ id: true, name: qsTr("Hide automatically") }, { id: false, name: qsTr("Always show") }]
                                        onPicked: id => welcome.runTaskbar(id ? "on" : "off")
                                    }
                                    Hint {
                                        text: qsTr("Recommended: the frame takes the taskbar's place, so a taskbar always shown sits over its bottom edge, splits the screen in two and hides the launcher's corner. Windows' own setting, under Personalization > Taskbar.")
                                    }
                                }
                            }
                        }

                        // Where things are
                        Page {
                            id: keysPage

                            index: 4
                            anchors.fill: parent

                            ColumnLayout {
                                anchors.fill: parent
                                spacing: 6

                                Heading {
                                    Layout.bottomMargin: 6
                                    title: qsTr("Where things are")
                                    subtitle: qsTr("Most panels open by resting the pointer on an edge of the frame. Point at a row to see it.")
                                }
                                Repeater {
                                    model: welcome.keys

                                    Rectangle {
                                        id: keyRow

                                        required property var modelData
                                        required property int index
                                        readonly property bool shown: welcome.keyIndex === index

                                        Layout.fillWidth: true
                                        implicitHeight: keyContent.implicitHeight + 10
                                        radius: 12
                                        color: shown ? Qt.alpha(welcome.accentColor, 0.14) : "transparent"

                                        Behavior on color {
                                            ColorAnimation { duration: 200 }
                                        }

                                        Reveal {
                                            item: keyRow
                                            order: keyRow.index
                                            running: keysPage.active
                                        }

                                        HoverHandler {
                                            onHoveredChanged: if (hovered) welcome.keyIndex = keyRow.index
                                        }

                                        RowLayout {
                                            id: keyContent

                                            anchors.fill: parent
                                            anchors.margins: 5
                                            spacing: 12

                                            Rectangle {
                                                Layout.preferredWidth: 140
                                                implicitHeight: 26
                                                radius: 8
                                                color: keyRow.shown ? welcome.accentColor : welcome.cardColor

                                                Behavior on color {
                                                    ColorAnimation { duration: 200 }
                                                }

                                                Label {
                                                    anchors.centerIn: parent
                                                    text: keyRow.modelData.key
                                                    color: keyRow.shown ? welcome.textOnAccentColor : welcome.textColor
                                                    font.pixelSize: 12
                                                    font.weight: 600
                                                    wrapMode: Text.NoWrap
                                                }
                                            }
                                            Label {
                                                Layout.fillWidth: true
                                                text: keyRow.modelData.action
                                                color: keyRow.shown ? welcome.textColor : welcome.secondaryColor
                                                font.pixelSize: 12
                                            }
                                        }
                                    }
                                }
                                Item {
                                    Layout.fillHeight: true
                                }
                            }

                            // Pauses the pictures while the pointer is on the list
                            HoverHandler {
                                id: keysHover
                            }
                        }

                        // Extras
                        Page {
                            index: 5
                            anchors.fill: parent

                            ColumnLayout {
                                anchors.fill: parent
                                spacing: 16

                                Heading {
                                    title: qsTr("Extras")
                                    subtitle: qsTr("Each is optional and can be set up later.")
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 12

                                    Glyph {
                                        text: "thermostat"
                                        color: welcome.accentColor
                                    }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 0

                                        Label {
                                            text: qsTr("CPU temperature on the dashboard")
                                            font.weight: 600
                                        }
                                        Label {
                                            Layout.fillWidth: true
                                            text: !welcome.checks.amd ? qsTr("Only on AMD Ryzen for now.")
                                                : !welcome.checks.pawnio ? qsTr("Needs PawnIO: winget install namazso.PawnIO")
                                                : qsTr("Runs a small task as administrator from startup, which reads the temperature through PawnIO.")
                                            color: welcome.secondaryColor
                                            font.pixelSize: 11
                                        }
                                    }
                                    Pill {
                                        visible: welcome.checks.amd === true
                                        enabled: welcome.checks.pawnio === true && !welcome.checks.cpuTemp && !installCpuTemp.running
                                        glyph: welcome.checks.cpuTemp ? "check" : "download"
                                        label: welcome.checks.cpuTemp ? qsTr("Installed") : qsTr("Install")
                                        onClicked: installCpuTemp.run()
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 12

                                    Glyph {
                                        text: "tune"
                                        color: welcome.accentColor
                                    }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 0

                                        Label {
                                            text: qsTr("Options")
                                            font.weight: 600
                                        }
                                        Label {
                                            Layout.fillWidth: true
                                            text: qsTr("The settings page opens again from the bar menu. Every other option is a property at the top of a widget's file in the widgets folder, such as the launcher's hotkey.")
                                            color: welcome.secondaryColor
                                            font.pixelSize: 11
                                        }
                                    }
                                }

                                Item {
                                    Layout.fillHeight: true
                                }
                            }
                        }

                        // What changed
                        Page {
                            index: 6
                            anchors.fill: parent

                            ColumnLayout {
                                anchors.fill: parent
                                spacing: 14

                                Heading {
                                    title: qsTr("What's new")
                                    subtitle: welcome.changesSince > 0 ? qsTr("Since version %1").arg(welcome.changesSince) : ""
                                }
                                ListView {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    clip: true
                                    spacing: 16
                                    model: welcome.notes

                                    delegate: ColumnLayout {
                                        id: entry

                                        required property var modelData

                                        width: ListView.view.width
                                        spacing: 6

                                        Label {
                                            text: qsTr("Version %1 · %2").arg(entry.modelData.version).arg(entry.modelData.date)
                                            color: welcome.accentColor
                                            font.weight: 700
                                        }
                                        Repeater {
                                            model: entry.modelData.changes

                                            RowLayout {
                                                id: change

                                                required property string modelData

                                                Layout.fillWidth: true
                                                spacing: 8

                                                Label {
                                                    Layout.alignment: Qt.AlignTop
                                                    text: "•"
                                                    color: welcome.accentColor
                                                }
                                                Label {
                                                    Layout.fillWidth: true
                                                    text: change.modelData
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // The page dots, and back and next
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Row {
                            visible: welcome.mode === "guide"
                            spacing: 6

                            Repeater {
                                model: welcome.pages.length

                                Rectangle {
                                    required property int index

                                    anchors.verticalCenter: parent.verticalCenter
                                    width: index === welcome.page ? 22 : 8
                                    height: 8
                                    radius: 4
                                    color: index === welcome.page ? welcome.accentColor
                                        : index < welcome.page ? Qt.alpha(welcome.accentColor, 0.45) : welcome.tertiaryColor

                                    Behavior on width {
                                        NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
                                    }
                                    Behavior on color {
                                        ColorAnimation { duration: 200 }
                                    }

                                    TapHandler {
                                        onTapped: welcome.page = parent.index
                                    }
                                    HoverHandler {
                                        cursorShape: Qt.PointingHandCursor
                                    }
                                }
                            }
                        }
                        Item {
                            Layout.fillWidth: true
                        }
                        Pill {
                            visible: welcome.mode === "guide" && welcome.page > 0
                            label: qsTr("Back")
                            onClicked: welcome.page--
                        }
                        Pill {
                            readonly property bool last: welcome.mode === "changes" || welcome.page === welcome.pages.length - 1
                            filled: true
                            glyph: last ? "check" : "arrow_forward"
                            label: last ? qsTr("Done") : qsTr("Next")
                            onClicked: last ? welcome.close() : welcome.page++
                        }
                    }
                }
            }
        }
    }
}
