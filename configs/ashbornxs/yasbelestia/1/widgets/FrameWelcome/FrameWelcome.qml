pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Themes

// The welcome guide: on the first start it shows what the theme needs and whether it's installed, picks the colours
// and the settings (kept by ThemeSettings), lists the keys and offers the extras; after an update it shows what changed since the version last seen. The
// version is the one in manifest.json, the notes are in changelog.json, and the version seen is kept in
// %LOCALAPPDATA%\YASB\yasbelestia.json. It shows on the main screen only; the bar menu opens it again.
Item {
    id: welcome

    required property BarBase bar
    readonly property Theme theme: bar.theme

    property int panelWidth: 640
    property int panelHeight: 560
    property color panelColor: bar.color
    property color cardColor: theme.colors.card
    property color textColor: theme.colors.text
    property color secondaryColor: theme.colors.textSecondary
    property color tertiaryColor: theme.colors.textTertiary
    property color accentColor: theme.colors.accent
    property color textOnAccentColor: theme.colors.textOnAccent
    property color hoverColor: theme.colors.hover
    property color goodColor: theme.colors.success
    property color badColor: theme.colors.critical
    property string fontFamily: theme.popup.font.family
    property string iconFamily: theme.popup.iconFont.family

    readonly property bool primary: Qt.application.screens.length > 0 && Qt.application.screens[0].name === bar.screenName
    readonly property string stateFile: "%LOCALAPPDATA%/YASB/yasbelestia.json"
    readonly property var manifest: parse(FileStore.read(Qt.resolvedUrl("../../manifest.json")), {})
    readonly property int version: manifest.version ?? 0
    readonly property var changelog: parse(FileStore.read(Qt.resolvedUrl("../../changelog.json")), [])
    readonly property string themeScript: decodeURIComponent(Qt.resolvedUrl("../../matugen/apply.ps1").toString().replace("file:///", ""))
    readonly property string cpuTempScript: decodeURIComponent(Qt.resolvedUrl("../FrameDashboard/cpu-temp.ps1").toString().replace("file:///", ""))

    // "guide" or "changes"
    property string mode: "guide"
    property int page: 0
    // Notes newer than this version show in "changes"; 0 shows them all
    property int changesSince: 0
    property var checks: ({})
    property string scheme: "scheme-smart"
    property string schemeMode: "dark"

    readonly property var pages: ["welcome", "check", "colours", "settings", "keys", "extras"]
    readonly property var notes: changelog.filter(entry => entry.version > changesSince)
    readonly property var fonts: Qt.fontFamilies()
    readonly property var requirements: [
        { name: "Rubik", detail: qsTr("The theme's font"), ok: fonts.includes("Rubik"), needed: true,
          fix: "https://fonts.google.com/specimen/Rubik" },
        { name: "Material Symbols Rounded", detail: qsTr("The icons"), ok: fonts.includes("Material Symbols Rounded"),
          needed: true, fix: "https://fonts.google.com/icons" },
        { name: "komorebi", detail: qsTr("Tiling and the workspaces"), ok: checks.komorebi, needed: true,
          fix: "winget install LGUG2Z.komorebi" },
        { name: "whkd", detail: qsTr("komorebi's keys"), ok: checks.whkd, needed: true, fix: "winget install LGUG2Z.whkd" },
        { name: "matugen", detail: qsTr("Colours from the wallpaper"), ok: checks.matugen, needed: true,
          fix: "cargo install matugen" }
    ]
    readonly property var schemes: [
        { id: "scheme-smart", name: qsTr("Smart") },
        { id: "scheme-tonal-spot", name: qsTr("Tonal") },
        { id: "scheme-vibrant", name: qsTr("Vibrant") },
        { id: "scheme-expressive", name: qsTr("Expressive") },
        { id: "scheme-fidelity", name: qsTr("Fidelity") },
        { id: "scheme-monochrome", name: qsTr("Mono") }
    ]
    readonly property var keys: [
        { key: qsTr("Top edge, middle"), action: qsTr("Dashboard: overview, media, performance, weather") },
        { key: qsTr("Top edge, right end"), action: qsTr("Notes and tasks") },
        { key: qsTr("Right edge, middle"), action: qsTr("Volume and brightness") },
        { key: qsTr("Right edge, bottom"), action: qsTr("Utilities: toggles, notifications, colours, Pomodoro") },
        { key: "Alt+Space", action: qsTr("Launcher, also a click on the bottom edge's middle") },
        { key: "Alt+B", action: qsTr("Wallpapers, on the screen under the pointer") },
        { key: "Alt+Shift+U", action: qsTr("Session menu") },
        { key: qsTr("Right-click a bar"), action: qsTr("Bar menu, with this guide") }
    ]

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

    // "guide", "changes", or "settings" for the guide on its settings page
    function open(newMode: string) {
        mode = newMode === "changes" ? "changes" : "guide"
        page = newMode === "settings" ? pages.indexOf("settings") : 0
        check.run()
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
        FileStore.write(stateFile, JSON.stringify({ seenVersion: version }))
        guide.hide()
    }

    function copy(text: string) {
        clipboard.text = text
        clipboard.selectAll()
        clipboard.copy()
    }

    Component.onDestruction: guide.hide()

    // Opened once the bars are in place
    Timer {
        interval: 2500
        running: welcome.primary
        onTriggered: {
            const seen = welcome.parse(FileStore.read(welcome.stateFile), {}).seenVersion ?? 0
            if (seen === 0) {
                welcome.open("guide")
            } else if (seen < welcome.version) {
                welcome.changesSince = seen
                welcome.open("changes")
            }
        }
    }

    Connections {
        target: Welcome
        enabled: welcome.primary

        function onOpenRequested(page: string) {
            welcome.changesSince = 0
            welcome.open(page)
        }
    }

    Process {
        id: check

        command: ["powershell.exe", "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-File",
            decodeURIComponent(Qt.resolvedUrl("setup-check.ps1").toString().replace("file:///", ""))]
        format: "json"
        onFinished: welcome.checks = data ?? {}
    }

    Process {
        id: applyTheme

        onFailed: console.warn("Changing the scheme failed:", error)
    }

    // Asks for administrator rights itself, then the check runs again
    Process {
        id: installCpuTemp

        command: ["powershell.exe", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", welcome.cpuTempScript, "-Install"]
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
            font.pixelSize: 22
            font.weight: 700
        }
        Label {
            Layout.fillWidth: true
            visible: text !== ""
            text: parent.subtitle
            color: welcome.secondaryColor
        }
    }

    // A setting of ThemeSettings: its name and a pill for each value
    component Choice: RowLayout {
        id: choice

        property string title
        property string key
        property var options: []

        Layout.fillWidth: true
        spacing: 12

        Label {
            Layout.preferredWidth: 120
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
                    filled: ThemeSettings[choice.key] === modelData.id
                    onClicked: ThemeSettings.set(choice.key, modelData.id)
                }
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

            NumberAnimation {
                id: fadeIn

                target: card
                property: "opacity"
                from: 0
                to: 1
                duration: 260
                easing.type: Easing.OutCubic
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

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 32
                spacing: 20

                StackLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    currentIndex: welcome.mode === "changes" ? welcome.pages.length : welcome.page

                    // Welcome
                    ColumnLayout {
                        spacing: 16

                        Item {
                            Layout.fillHeight: true
                        }
                        Glyph {
                            text: "waving_hand"
                            color: welcome.accentColor
                            font.pixelSize: 44
                        }
                        Heading {
                            title: qsTr("Welcome to yasbelestia")
                            subtitle: qsTr("A frame around your screens, with panels that grow out of it and colours taken from your wallpaper. This short guide checks what the theme needs and shows where everything is.")
                        }
                        Label {
                            Layout.fillWidth: true
                            text: qsTr("Version %1").arg(welcome.version)
                            color: welcome.tertiaryColor
                            font.pixelSize: 12
                        }
                        Item {
                            Layout.fillHeight: true
                        }
                    }

                    // What the theme needs
                    ColumnLayout {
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

                                Layout.fillWidth: true
                                spacing: 12

                                Glyph {
                                    text: requirement.modelData.ok ? "check_circle"
                                        : requirement.modelData.needed ? "error" : "radio_button_unchecked"
                                    color: requirement.modelData.ok ? welcome.goodColor
                                        : requirement.modelData.needed ? welcome.badColor : welcome.tertiaryColor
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
                                // How to get it: a command to copy or a page to open
                                Pill {
                                    visible: !requirement.modelData.ok && requirement.modelData.fix !== ""
                                    readonly property bool link: requirement.modelData.fix.startsWith("http")
                                    implicitHeight: 30
                                    glyph: link ? "open_in_new" : "content_copy"
                                    label: link ? qsTr("Open") : requirement.modelData.fix
                                    onClicked: link ? Qt.openUrlExternally(requirement.modelData.fix)
                                        : welcome.copy(requirement.modelData.fix)
                                }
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

                    // Colours
                    ColumnLayout {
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
                                    "Bypass", "-File", welcome.themeScript, "-Scheme", welcome.scheme, "-Mode", welcome.schemeMode]
                                applyTheme.run()
                            }
                        }
                    }

                    // Settings
                    ColumnLayout {
                        spacing: 12

                        Heading {
                            title: qsTr("Settings")
                            subtitle: qsTr("Saved for every bar, and kept across updates of the theme.")
                        }

                        // The weather's place, found by name and saved by YASB's weather service
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12

                            Label {
                                Layout.preferredWidth: 120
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
                            Layout.leftMargin: 132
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

                        Item {
                            Layout.fillHeight: true
                        }
                    }

                    // Where things are
                    ColumnLayout {
                        spacing: 10

                        Heading {
                            title: qsTr("Where things are")
                            subtitle: qsTr("Most panels open by resting the pointer on an edge of the frame.")
                        }
                        Repeater {
                            model: welcome.keys

                            RowLayout {
                                id: keyRow

                                required property var modelData

                                Layout.fillWidth: true
                                spacing: 14

                                Rectangle {
                                    Layout.preferredWidth: 150
                                    implicitHeight: 28
                                    radius: 8
                                    color: welcome.cardColor

                                    Label {
                                        anchors.centerIn: parent
                                        text: keyRow.modelData.key
                                        font.pixelSize: 12
                                        font.weight: 600
                                        wrapMode: Text.NoWrap
                                    }
                                }
                                Label {
                                    Layout.fillWidth: true
                                    text: keyRow.modelData.action
                                    color: welcome.secondaryColor
                                }
                            }
                        }
                        Item {
                            Layout.fillHeight: true
                        }
                    }

                    // Extras
                    ColumnLayout {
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

                    // What changed
                    ColumnLayout {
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

                                width: index === welcome.page ? 20 : 8
                                height: 8
                                radius: 4
                                color: index === welcome.page ? welcome.accentColor : welcome.tertiaryColor

                                Behavior on width {
                                    NumberAnimation { duration: 200 }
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
