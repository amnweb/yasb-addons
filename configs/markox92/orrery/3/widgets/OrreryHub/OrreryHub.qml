pragma ComponentBehavior: Bound

// Orrery hub: a small orrery at the head of the rail, whose planets turn while you point at it. A click opens the
// dashboard: you and your uptime, the time and the weather, rings for the CPU, memory, GPU and battery, what's playing,
// volume and brightness sliders, do not disturb and dark mode, power buttons, your notifications and your wallpapers.
// A badge on the orrery counts the notifications, and its planets turn when a new one comes in. The dashboard's
// readers run only while it is open. A right-click on the orrery opens Orrery's settings.
import QtQml.Models
import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes

Item {
    id: root

    component Icons: QtObject {
        property string cpu
        property string memory
        property string gpu
        property string battery
        property string volume
        property string muted
        property string brightness
        property string previous
        property string play
        property string pause
        property string next
        property string music
        property string settings
        property string bell
        property string doNotDisturb
        property string clearAll
        property string dismiss
        property string wallpaper
        property string shuffle
        property string refresh
        property string darkMode
        property string pin
        property string sun
        property string moon
        property string cloud
        property string lock
        property string sleep
        property string restart
        property string shutdown
    }

    component Settings: QtObject {
        required property Theme theme

        // Parts of the dashboard, top to bottom
        property bool showProfile: true
        property bool showNow: true
        property bool showWeather: true
        property bool showRings: true
        property bool showMedia: true
        property bool showSliders: true
        property bool showPower: true
        property bool showToggles: true
        property bool showNotifications: true
        property bool showWallpapers: true
        // The count of notifications on the orrery
        property bool showBadge: true
        // The transition played when a wallpaper is set: circle, circle_top, diamond, split, zoom, hyperspeed, sweep,
        // or "" for none
        property string wallpaperTransition: "circle"
        // Rings in the dashboard, in order: cpu, memory, gpu, battery, volume. gpu and battery show only when the PC
        // has one
        property list<string> rings: ["cpu", "memory", "gpu", "battery"]
        // The weather's place and units are chosen in Orrery's settings
        // 24-hour clock in the dashboard
        property bool use24h: true
        property string dateFormat: "dddd, d MMMM"
        // Power buttons, and those that ask for a second click before they run
        property list<string> powerActions: ["lock", "sleep", "restart", "shutdown"]
        property list<string> confirm: ["restart", "shutdown"]
        property int confirmTimeout: 3000
        // Keys that open the dashboard, such as "alt+shift+d"; "" for none
        property string hotkey: ""
        // Milliseconds between two readings while the dashboard is open
        property int updateInterval: 1500
        property int warnAt: 85
        // The logo on the bar
        property int logoSize: 38
        property color sunColor: theme.colors.accent
        property color orbitColor: theme.colors.textDisabled
        property color planetColor: theme.colors.text
        property color logoHoverColor: theme.colors.hover
        property color badgeColor: theme.colors.critical
        property color badgeQuietColor: theme.colors.textTertiary
        property color badgeTextColor: theme.colors.background
        property color badgeBorderColor: theme.colors.background
        // Seconds the outer planet takes to go round while the pointer is on the logo
        property real orbitSeconds: 6
        // Ring colours, the same as the Orrery gauges on the bar
        property color cpuColor: theme.colors.accent
        property color memoryColor: Qt.hsla((Math.max(0, theme.colors.accent.hslHue) + 0.62) % 1, 0.62,
            theme.colors.background.hslLightness < 0.5 ? 0.78 : 0.48, 1)
        property color gpuColor: theme.colors.success
        property color batteryColor: theme.colors.success
        property color volumeColor: Qt.hsla((Math.max(0, theme.colors.accent.hslHue) + 0.45) % 1, 0.58,
            theme.colors.background.hslLightness < 0.5 ? 0.72 : 0.42, 1)
        property color warnColor: theme.colors.critical
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        readonly property Icons icons: Icons {
            cpu: "\ueea1"
            memory: "\ueea0"
            gpu: "\ue7f4"
            battery: "\ue83f"
            volume: "\ue767"
            muted: "\ue74f"
            brightness: "\ue706"
            previous: "\uf8ac"
            play: "\uf5b0"
            pause: "\uf8ae"
            next: "\uf8ad"
            music: "\ue8d6"
            settings: "\ue713"
            bell: "\uea8f"
            doNotDisturb: "\ue7ed"
            clearAll: "\ue74d"
            dismiss: "\ue711"
            wallpaper: "\ue7aa"
            shuffle: "\ue8b1"
            refresh: "\ue72c"
            darkMode: "\ue793"
            pin: "\ue707"
            sun: "\ue706"
            moon: "\ue708"
            cloud: "\ue753"
            lock: "\ue72e"
            sleep: "\ue708"
            restart: "\ue777"
            shutdown: "\ue7e8"
        }
        // The dashboard: the theme's, unless set here
        // Widths of the dashboard's main column, and of the notifications and wallpapers beside it
        property int columnWidth: 372
        property int sideWidth: 340
        property color popupColor: theme.popup.background
        property color popupBorderColor: theme.popup.border
        property color popupTextColor: theme.colors.text
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color popupTertiaryTextColor: theme.colors.textTertiary
        property color popupCardColor: theme.colors.card
        property color popupCardBorderColor: theme.colors.cardBorder
        property color popupHoverColor: theme.colors.hover
        property color popupControlColor: theme.colors.control
        property color popupAccentColor: theme.colors.accent
        property color popupOnAccentColor: theme.colors.textOnAccent
        property color popupDangerColor: theme.colors.critical
        property real popupRadius: theme.popup.radius
        property real cardRadius: 12
        property real popupGap: theme.popup.gap
        property int popupOpenDuration: theme.popup.openDuration
        property int popupCloseDuration: theme.popup.closeDuration
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 13
        property font popupGreetingFont
        popupGreetingFont.family: theme.popup.font.family
        popupGreetingFont.pixelSize: 18
        popupGreetingFont.weight: 600
        property font popupTimeFont
        popupTimeFont.family: theme.popup.font.family
        popupTimeFont.pixelSize: 50
        popupTimeFont.weight: 250
        property font popupTitleFont
        popupTitleFont.family: theme.popup.font.family
        popupTitleFont.pixelSize: 14
        popupTitleFont.weight: 600
        property font popupIconFont
        popupIconFont.family: theme.popup.iconFont.family
        popupIconFont.weight: theme.popup.iconFont.weight
        popupIconFont.variableAxes: theme.popup.iconFont.variableAxes
    }

    // A slider with a thick, rounded track, filled to the handle
    component FatSlider: Slider {
        id: fat

        property color fillColor: "white"
        property color trackColor: Qt.alpha(fillColor, 0.2)
        property color handleColor: "white"

        from: 0
        to: 100
        stepSize: 1
        leftPadding: 0
        rightPadding: 0
        topPadding: 0
        bottomPadding: 0
        implicitHeight: 22

        background: Rectangle {
            x: fat.leftPadding
            y: fat.topPadding + (fat.availableHeight - height) / 2
            width: fat.availableWidth
            height: 8
            radius: 4
            color: fat.trackColor

            Rectangle {
                width: Math.max(height, fat.visualPosition * parent.width)
                height: parent.height
                radius: 4
                color: fat.fillColor
            }
        }

        handle: Rectangle {
            x: fat.leftPadding + fat.visualPosition * (fat.availableWidth - width)
            y: fat.topPadding + (fat.availableHeight - height) / 2
            width: fat.pressed ? 18 : 16
            height: width
            radius: width / 2
            color: fat.handleColor
            border.width: 3
            border.color: fat.fillColor

            Behavior on width {
                NumberAnimation { duration: 100 }
            }
        }
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: root.theme
    }
    readonly property string edge: bar.edge
    readonly property bool turning: logoArea.containsMouse || popup.visible || pulsing
    // True for a moment after a new notification comes in
    property bool pulsing: false
    // How far the outer planet has gone round, in degrees. It only moves while turning, so the planets carry on from
    // where they stopped
    property real phase: 0

    FrameAnimation {
        running: root.turning
        // Wraps where both planets are back at their start, so the angle never grows without end
        onTriggered: root.phase = (root.phase + frameTime * 360 / root.settings.orbitSeconds) % 7200
    }
    // Set once a GPU has been read, so later dashboards show its ring at once instead of after the first reading
    property bool gpuSeen: false

    // The power action waiting for its second click
    property string armed: ""

    readonly property var powerLabels: ({
        lock: qsTr("Lock"),
        signout: qsTr("Sign out"),
        sleep: qsTr("Sleep"),
        hibernate: qsTr("Hibernate"),
        restart: qsTr("Restart"),
        shutdown: qsTr("Shut down")
    })

    function placePopup() {
        const start = mapToGlobal(0, 0)
        const barStart = bar.mapToGlobal(0, 0)
        const gap = settings.popupGap
        let px, py
        if (bar.vertical) {
            // Beside the rail, lined up with its top
            px = edge === "left" ? barStart.x + bar.width + gap : barStart.x - popup.width - gap
            py = barStart.y
        } else {
            px = start.x + (width - popup.width) / 2
            py = edge === "top" ? barStart.y + bar.height + gap : barStart.y - popup.height - gap
        }
        const screen = root.Screen
        px = Math.max(screen.virtualX + 8, Math.min(px, screen.virtualX + screen.width - popup.width - 8))
        py = Math.max(screen.virtualY + 8, Math.min(py, screen.virtualY + screen.desktopAvailableHeight - popup.height - 8))
        popup.x = Math.round(px)
        popup.y = Math.round(py)
    }

    function togglePopup() {
        if (popup.visible) {
            popup.close()
            return
        }
        armed = ""
        dashboard.active = true
        placePopup()
        popup.open()
    }

    function triggerPower(action: string, session: PowerSession) {
        if (settings.confirm.indexOf(action) >= 0 && armed !== action) {
            armed = action
            disarm.restart()
            return
        }
        armed = ""
        popup.close()
        session.run(action)
    }

    function greeting(): string {
        const h = new Date().getHours()
        if (h < 5)
            return qsTr("Good night")
        if (h < 12)
            return qsTr("Good morning")
        if (h < 18)
            return qsTr("Good afternoon")
        return qsTr("Good evening")
    }

    function uptimeText(seconds: int): string {
        const d = Math.floor(seconds / 86400)
        const h = Math.floor(seconds % 86400 / 3600)
        const m = Math.floor(seconds % 3600 / 60)
        if (d > 0)
            return qsTr("up %1d %2h").arg(d).arg(h)
        if (h > 0)
            return qsTr("up %1h %2m").arg(h).arg(m)
        return qsTr("up %1m").arg(m)
    }

    function clockText(seconds: real): string {
        const s = Math.max(0, Math.floor(seconds))
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0")
    }

    function timeAgo(ms: real, now: date): string {
        const minutes = Math.max(0, Math.floor((now.getTime() - ms) / 60000))
        if (minutes < 1)
            return qsTr("now")
        if (minutes < 60)
            return qsTr("%1m").arg(minutes)
        const hours = Math.floor(minutes / 60)
        if (hours < 24)
            return qsTr("%1h").arg(hours)
        return qsTr("%1d").arg(Math.floor(hours / 24))
    }

    function weatherGlyph(condition: string): string {
        if (condition.startsWith("sunny"))
            return settings.icons.sun
        if (condition === "clearNight")
            return settings.icons.moon
        return settings.icons.cloud
    }

    implicitWidth: settings.logoSize
    implicitHeight: settings.logoSize
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: qsTr("Dashboard")
    Accessible.onPressAction: togglePopup()
    Keys.onReturnPressed: togglePopup()
    Keys.onSpacePressed: togglePopup()

    Component.onDestruction: {
        popup.hide()
        settingsPanel.hide()
    }

    // Orrery's settings window, in the middle of the bar's screen
    function openSettings() {
        popup.close()
        if (settingsPanel.visible)
            return
        const screen = root.Screen
        settingsPanel.x = Math.round(screen.virtualX + (screen.width - settingsPanel.width) / 2)
        settingsPanel.y = Math.round(screen.virtualY + Math.max(24, (screen.desktopAvailableHeight - settingsPanel.height) / 2))
        settingsPanel.open()
    }

    OrrerySettingsPanel {
        id: settingsPanel

        bar: root.bar
        theme: root.theme
        anchor: root
        font: root.settings.popupFont
    }

    // Shared with every NotificationCenter, and updated by Windows, so it costs nothing while nothing changes
    NotificationCenter {
        id: notificationCenter

        property int lastCount: 0

        onCountChanged: {
            // Not for the count Windows first reports at start
            if (startup.running || count <= lastCount) {
                lastCount = count
                return
            }
            lastCount = count
            root.pulsing = true
            pulse.restart()
            badgePop.restart()
        }
    }

    Timer {
        id: startup

        running: true
        interval: 4000
    }

    Timer {
        id: pulse

        interval: 2400
        onTriggered: root.pulsing = false
    }

    Timer {
        id: disarm

        interval: root.settings.confirmTimeout
        onTriggered: root.armed = ""
    }

    Hotkey {
        keys: root.settings.hotkey
        onActivated: root.togglePopup()
    }

    Connections {
        target: root.Window.window
        function onVisibleChanged() {
            if (!root.Window.window?.visible)
                popup.hide()
        }
        function onXChanged() { if (popup.visible) root.placePopup() }
        function onYChanged() { if (popup.visible) root.placePopup() }
    }

    Connections {
        target: popup
        function onHeightChanged() { if (popup.visible) root.placePopup() }
    }

    // The orrery
    Item {
        id: logo

        anchors.centerIn: parent
        width: root.settings.logoSize
        height: root.settings.logoSize

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: root.turning ? root.settings.logoHoverColor : "transparent"

            Behavior on color {
                ColorAnimation { duration: 160 }
            }
        }

        // Orbits
        Repeater {
            model: [0.5, 0.82]

            delegate: Rectangle {
                required property real modelData

                anchors.centerIn: parent
                width: Math.round(logo.width * modelData / 2) * 2
                height: width
                radius: width / 2
                color: "transparent"
                border.width: 1
                border.color: root.settings.orbitColor
            }
        }

        // The sun
        Rectangle {
            anchors.centerIn: parent
            width: Math.round(logo.width * 0.2)
            height: width
            radius: width / 2
            color: root.settings.sunColor
        }

        // Planets, each on an arm that turns round the centre
        Repeater {
            model: [
                { orbit: 0.5, size: 0.11, start: 140, speed: 0.55 },
                { orbit: 0.82, size: 0.15, start: 20, speed: 1 }
            ]

            delegate: Item {
                id: arm

                required property var modelData

                anchors.fill: parent
                rotation: modelData.start + root.phase * modelData.speed

                Rectangle {
                    x: (logo.width - width) / 2
                    y: logo.height * (1 - arm.modelData.orbit) / 2 - height / 2
                    width: Math.max(3, Math.round(logo.width * arm.modelData.size))
                    height: width
                    radius: width / 2
                    color: arm.modelData.speed === 1 ? root.settings.planetColor : root.settings.sunColor
                }

            }
        }
    }


    // How many notifications wait, on the orrery's shoulder. Dimmed while do not disturb is on
    Rectangle {
        id: badge

        visible: root.settings.showBadge && notificationCenter.count > 0
        x: logo.x + logo.width - width + 3
        y: logo.y - 3
        width: Math.max(17, badgeLabel.implicitWidth + 9)
        height: 17
        radius: 8.5
        color: notificationCenter.doNotDisturb ? root.settings.badgeQuietColor : root.settings.badgeColor
        border.width: 2
        border.color: root.settings.badgeBorderColor

        Text {
            id: badgeLabel

            anchors.centerIn: parent
            text: notificationCenter.count > 9 ? "9+" : notificationCenter.count
            textFormat: Text.PlainText
            color: root.settings.badgeTextColor
            font.family: root.theme.bar.font.family
            font.pixelSize: 9
            font.weight: 700
        }

        SequentialAnimation {
            id: badgePop

            NumberAnimation { target: badge; property: "scale"; to: 1.35; duration: 140; easing.type: Easing.OutCubic }
            NumberAnimation { target: badge; property: "scale"; to: 1; duration: 260; easing.type: Easing.OutBack }
        }
    }

    MouseArea {
        id: logoArea

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        // A right-click opens the settings
        onClicked: mouse => mouse.button === Qt.RightButton ? root.openSettings() : root.togglePopup()
    }

    BackdropPopup {
        id: popup

        property real reveal: 0

        title: qsTr("Dashboard")
        width: dashboard.implicitWidth + 32
        height: dashboard.implicitHeight + 32
        anchor: root
        font: root.settings.popupFont
        theme: root.theme
        backdropItem: surface
        enter: NumberAnimation { target: popup; property: "reveal"; to: 1; duration: root.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: popup; property: "reveal"; to: 0; duration: root.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onVisibleChanged: {
            if (!visible) {
                reveal = 0
                root.armed = ""
                dashboard.active = false
            }
        }

        Rectangle {
            id: surface

            anchors.fill: parent
            radius: root.settings.popupRadius
            color: root.settings.popupColor
            border.width: 1
            border.color: root.settings.popupBorderColor
            opacity: popup.reveal
            transform: Translate {
                x: root.edge === "left" ? -16 * (1 - popup.reveal) : root.edge === "right" ? 16 * (1 - popup.reveal) : 0
                y: root.edge === "top" ? -16 * (1 - popup.reveal) : root.edge === "bottom" ? 16 * (1 - popup.reveal) : 0
            }

            Loader {
                id: dashboard

                x: 16
                y: 16
                width: parent.width - 32
                active: false
                sourceComponent: dashboardComponent
            }
        }
    }

    Component {
        id: dashboardComponent

        RowLayout {
            id: dash

            spacing: 16

            property date now: new Date()
            // Where the wallpaper of the bar's screen is in the list
            property int currentWallpaper: -1

            Timer {
                running: true
                repeat: true
                interval: 1000
                onTriggered: dash.now = new Date()
            }

            PowerSession {
                id: session

                Component.onCompleted: refresh()
            }

            User {
                id: user
            }

            CpuMonitor {
                id: cpu

                updateInterval: root.settings.updateInterval
            }

            MemoryMonitor {
                id: memory

                updateInterval: root.settings.updateInterval
            }

            // Made only while the rings list gpu: all GPU monitors share one reader, which keeps running once started
            property GpuMonitor gpu: null
            readonly property var gpuData: gpu ? gpu.data : ({ utilization: 0 })

            Instantiator {
                active: root.settings.rings.indexOf("gpu") >= 0

                delegate: GpuMonitor {
                    updateInterval: Math.max(2000, root.settings.updateInterval)
                    onAvailableChanged: {
                        if (available)
                            root.gpuSeen = true
                    }
                }

                onObjectAdded: (index, object) => dash.gpu = object as GpuMonitor
                onObjectRemoved: dash.gpu = null
            }

            BatteryMonitor {
                id: battery

                updateInterval: 5000
            }

            AudioOutput {
                id: audio
            }

            DisplayBrightness {
                id: brightness

                window: root.Window.window
            }

            NowPlaying {
                id: media
            }

            WeatherForecast {
                id: weather

                locationId: OrreryStore.weatherLocationId
                units: OrreryStore.weatherUnits
                forecastDays: 1
                hideDecimal: true
            }

            NotificationCenter {
                id: notifications
            }

            WindowsTheme {
                id: windowsTheme
            }

            WallpaperLibrary {
                id: wallpapers

                folders: OrreryStore.wallpaperFolders
                transition: root.settings.wallpaperTransition
                Component.onCompleted: {
                    if (root.settings.showWallpapers)
                        refresh()
                }
                onCurrentChanged: dash.currentWallpaper = currentIndex(root.bar.screenName)
                onImagesChanged: {
                    dash.currentWallpaper = currentIndex(root.bar.screenName)
                    if (dash.currentWallpaper >= 0)
                        wallpaperList.positionViewAtIndex(dash.currentWallpaper, ListView.Center)
                }
            }

            // The main column
            ColumnLayout {
                Layout.preferredWidth: root.settings.columnWidth
                Layout.maximumWidth: root.settings.columnWidth
                Layout.alignment: Qt.AlignTop
                spacing: 10

                // You
                RowLayout {
                    visible: root.settings.showProfile
                    Layout.fillWidth: true
                    Layout.bottomMargin: 2
                    spacing: 14

                    Item {
                        implicitWidth: 52
                        implicitHeight: 52

                        Image {
                            id: avatar

                            anchors.fill: parent
                            source: user.picture
                            sourceSize.width: 104
                            sourceSize.height: 104
                            fillMode: Image.PreserveAspectCrop
                            visible: false
                        }

                        Item {
                            id: avatarMask

                            anchors.fill: parent
                            layer.enabled: true
                            visible: false

                            Rectangle {
                                anchors.fill: parent
                                radius: width / 2
                            }
                        }

                        MultiEffect {
                            anchors.fill: parent
                            source: avatar
                            maskEnabled: true
                            maskSource: avatarMask
                            maskThresholdMin: 0.5
                            maskSpreadAtMin: 1.0
                            visible: avatar.status === Image.Ready
                        }

                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: -3
                            radius: width / 2
                            color: "transparent"
                            border.width: 2
                            border.color: root.settings.popupAccentColor
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        Text {
                            Layout.fillWidth: true
                            text: root.greeting() + ","
                            textFormat: Text.PlainText
                            color: root.settings.popupTertiaryTextColor
                            font.family: root.settings.popupFont.family
                            font.pixelSize: 12
                        }

                        Text {
                            Layout.fillWidth: true
                            text: user.name
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            color: root.settings.popupTextColor
                            font: root.settings.popupGreetingFont
                        }
                    }

                    Rectangle {
                        visible: session.uptime > 0
                        implicitWidth: uptimeLabel.implicitWidth + 18
                        implicitHeight: 24
                        radius: 12
                        color: root.settings.popupControlColor

                        Text {
                            id: uptimeLabel

                            anchors.centerIn: parent
                            text: root.uptimeText(session.uptime)
                            textFormat: Text.PlainText
                            color: root.settings.popupSecondaryTextColor
                            font.family: root.settings.popupFont.family
                            font.pixelSize: 11
                            font.weight: 600
                        }
                    }

                    // Opens Orrery's settings
                    Rectangle {
                        implicitWidth: 30
                        implicitHeight: 30
                        radius: 15
                        color: gearArea.containsMouse ? root.settings.popupHoverColor : "transparent"
                        Accessible.role: Accessible.Button
                        Accessible.name: qsTr("Orrery settings")
                        Accessible.onPressAction: root.openSettings()

                        Text {
                            anchors.centerIn: parent
                            text: root.settings.icons.settings
                            textFormat: Text.PlainText
                            color: root.settings.popupSecondaryTextColor
                            font.family: root.settings.popupIconFont.family
                            font.weight: root.settings.popupIconFont.weight
                            font.variableAxes: root.settings.popupIconFont.variableAxes
                            font.pixelSize: 14
                        }

                        MouseArea {
                            id: gearArea

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.openSettings()
                        }
                    }
                }

                // The time and the weather
                Rectangle {
                    visible: root.settings.showNow
                    Layout.fillWidth: true
                    implicitHeight: nowRow.implicitHeight + 28
                    radius: root.settings.cardRadius
                    color: root.settings.popupCardColor
                    border.width: 1
                    border.color: root.settings.popupCardBorderColor

                    RowLayout {
                        id: nowRow

                        anchors.verticalCenter: parent.verticalCenter
                        x: 18
                        width: parent.width - 36
                        spacing: 12

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: -4

                            Row {
                                Text {
                                    text: Qt.formatDateTime(dash.now, root.settings.use24h ? "HH" : "h")
                                    textFormat: Text.PlainText
                                    color: root.settings.popupTextColor
                                    font: root.settings.popupTimeFont
                                }

                                Text {
                                    text: ":"
                                    textFormat: Text.PlainText
                                    color: root.settings.popupAccentColor
                                    font: root.settings.popupTimeFont
                                    opacity: dash.now.getSeconds() % 2 === 0 ? 1 : 0.35

                                    Behavior on opacity {
                                        NumberAnimation { duration: 300 }
                                    }
                                }

                                Text {
                                    text: Qt.formatDateTime(dash.now, "mm")
                                    textFormat: Text.PlainText
                                    color: root.settings.popupTextColor
                                    font: root.settings.popupTimeFont
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                text: Qt.formatDateTime(dash.now, root.settings.dateFormat)
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                color: root.settings.popupSecondaryTextColor
                                font: root.settings.popupFont
                            }
                        }

                        // No weather place yet: a way to choose one
                        Rectangle {
                            visible: root.settings.showWeather && !weather.hasLocation
                            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                            implicitWidth: setPlaceRow.implicitWidth + 24
                            implicitHeight: 32
                            radius: 16
                            color: setPlaceArea.containsMouse ? root.settings.popupHoverColor : root.settings.popupControlColor
                            Accessible.role: Accessible.Button
                            Accessible.name: qsTr("Choose a place for the weather")

                            Row {
                                id: setPlaceRow

                                anchors.centerIn: parent
                                spacing: 6

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: root.settings.icons.pin
                                    textFormat: Text.PlainText
                                    color: root.settings.popupAccentColor
                                    font.family: root.settings.popupIconFont.family
                                    font.pixelSize: 12
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: qsTr("Set weather place")
                                    textFormat: Text.PlainText
                                    color: root.settings.popupSecondaryTextColor
                                    font.family: root.settings.popupFont.family
                                    font.pixelSize: 12
                                }
                            }

                            MouseArea {
                                id: setPlaceArea

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.openSettings()
                            }
                        }

                        ColumnLayout {
                            visible: root.settings.showWeather && weather.hasLocation && weather.ready
                            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                            spacing: 2

                            RowLayout {
                                Layout.alignment: Qt.AlignRight
                                spacing: 8

                                Text {
                                    text: root.weatherGlyph(weather.condition)
                                    textFormat: Text.PlainText
                                    color: root.settings.popupAccentColor
                                    font.family: root.settings.popupIconFont.family
                                    font.weight: root.settings.popupIconFont.weight
                                    font.variableAxes: root.settings.popupIconFont.variableAxes
                                    font.pixelSize: 22
                                }

                                Text {
                                    text: weather.values.temp
                                    textFormat: Text.PlainText
                                    color: root.settings.popupTextColor
                                    font.family: root.settings.popupFont.family
                                    font.pixelSize: 24
                                    font.weight: 400
                                }
                            }

                            Text {
                                Layout.alignment: Qt.AlignRight
                                Layout.maximumWidth: 150
                                text: weather.values.condition_text
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                color: root.settings.popupSecondaryTextColor
                                font.family: root.settings.popupFont.family
                                font.pixelSize: 12
                            }

                            Text {
                                Layout.alignment: Qt.AlignRight
                                Layout.maximumWidth: 150
                                text: weather.values.max_temp + " / " + weather.values.min_temp + "  ·  " + weather.values.location
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                color: root.settings.popupTertiaryTextColor
                                font.family: root.settings.popupFont.family
                                font.pixelSize: 11
                            }
                        }
                    }
                }

                // Rings
                Rectangle {
                    visible: root.settings.showRings
                    Layout.fillWidth: true
                    implicitHeight: 118
                    radius: root.settings.cardRadius
                    color: root.settings.popupCardColor
                    border.width: 1
                    border.color: root.settings.popupCardBorderColor

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 0

                        Repeater {
                            model: root.settings.rings

                            delegate: ColumnLayout {
                                id: gauge

                                required property string modelData
                                readonly property real percent: modelData === "cpu" ? cpu.data.percent.total
                                    : modelData === "memory" ? memory.data.virtual.percent
                                    : modelData === "gpu" ? dash.gpuData.utilization
                                    : modelData === "battery" ? battery.data.percent
                                    : modelData === "volume" ? (audio.muted ? 0 : audio.volume) : 0
                                readonly property bool warn: modelData === "battery" ? !battery.data.charging && percent < 20
                                    : modelData !== "volume" && percent >= root.settings.warnAt

                                visible: modelData === "gpu" ? (dash.gpu?.available ?? false) || root.gpuSeen
                                    : modelData === "battery" ? battery.available
                                    : modelData === "volume" ? audio.available : true
                                // An equal share of the row for each ring shown, whatever its label's width
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                spacing: 6

                                OrreryRing {
                                    Layout.alignment: Qt.AlignHCenter
                                    implicitWidth: 64
                                    implicitHeight: 64
                                    thickness: 6
                                    value: gauge.percent / 100
                                    color: gauge.warn ? root.settings.warnColor
                                        : gauge.modelData === "cpu" ? root.settings.cpuColor
                                        : gauge.modelData === "memory" ? root.settings.memoryColor
                                        : gauge.modelData === "gpu" ? root.settings.gpuColor
                                        : gauge.modelData === "battery" ? root.settings.batteryColor
                                        : root.settings.volumeColor

                                    Text {
                                        anchors.centerIn: parent
                                        text: Math.round(gauge.percent) + "%"
                                        textFormat: Text.PlainText
                                        color: root.settings.popupTextColor
                                        font.family: root.settings.popupFont.family
                                        font.pixelSize: 14
                                        font.weight: 600
                                    }
                                }

                                // Filling the width lets the column fill its share of the row, so the ring centres in it
                                Text {
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                    text: gauge.modelData === "cpu" ? qsTr("CPU")
                                        : gauge.modelData === "memory" ? qsTr("Memory")
                                        : gauge.modelData === "gpu" ? qsTr("GPU")
                                        : gauge.modelData === "battery" ? qsTr("Battery")
                                        : qsTr("Volume")
                                    textFormat: Text.PlainText
                                    color: root.settings.popupTertiaryTextColor
                                    font.family: root.settings.popupFont.family
                                    font.pixelSize: 11
                                    font.weight: 600
                                    font.letterSpacing: 0.4
                                }
                            }
                        }
                    }
                }

                // What's playing
                Rectangle {
                    visible: root.settings.showMedia && media.available
                    Layout.fillWidth: true
                    implicitHeight: 100
                    radius: root.settings.cardRadius
                    color: root.settings.popupCardColor
                    border.width: 1
                    border.color: root.settings.popupCardBorderColor

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 14

                        Rectangle {
                            implicitWidth: 76
                            implicitHeight: 76
                            radius: 10
                            color: root.settings.popupControlColor

                            Text {
                                anchors.centerIn: parent
                                visible: cover.status !== Image.Ready
                                text: root.settings.icons.music
                                textFormat: Text.PlainText
                                color: root.settings.popupTertiaryTextColor
                                font.family: root.settings.popupIconFont.family
                                font.pixelSize: 26
                            }

                            Image {
                                id: cover

                                anchors.fill: parent
                                source: media.thumbnail
                                sourceSize.width: 152
                                sourceSize.height: 152
                                fillMode: Image.PreserveAspectCrop
                                visible: false
                            }

                            Item {
                                id: coverMask

                                anchors.fill: parent
                                layer.enabled: true
                                visible: false

                                Rectangle {
                                    anchors.fill: parent
                                    radius: 10
                                }
                            }

                            MultiEffect {
                                anchors.fill: parent
                                source: cover
                                maskEnabled: true
                                maskSource: coverMask
                                maskThresholdMin: 0.5
                                maskSpreadAtMin: 1.0
                                visible: cover.status === Image.Ready
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            spacing: 2

                            Text {
                                Layout.fillWidth: true
                                text: media.title || media.appName
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                color: root.settings.popupTextColor
                                font: root.settings.popupTitleFont
                            }

                            Text {
                                Layout.fillWidth: true
                                text: media.artist || media.appName
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                color: root.settings.popupSecondaryTextColor
                                font.family: root.settings.popupFont.family
                                font.pixelSize: 12
                            }

                            Item {
                                Layout.fillHeight: true
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 4

                                Repeater {
                                    model: ["previous", "playPause", "next"]

                                    delegate: Rectangle {
                                        id: control

                                        required property string modelData
                                        readonly property bool main: modelData === "playPause"
                                        readonly property bool enabledNow: modelData === "previous" ? media.canPrevious
                                            : modelData === "next" ? media.canNext : media.canPlayPause

                                        implicitWidth: main ? 34 : 28
                                        implicitHeight: main ? 34 : 28
                                        radius: width / 2
                                        color: main ? root.settings.popupAccentColor
                                            : controlArea.containsMouse ? root.settings.popupHoverColor : "transparent"
                                        opacity: enabledNow ? 1 : 0.4
                                        Accessible.role: Accessible.Button
                                        Accessible.name: modelData === "previous" ? qsTr("Previous")
                                            : modelData === "next" ? qsTr("Next") : media.playing ? qsTr("Pause") : qsTr("Play")

                                        Text {
                                            anchors.centerIn: parent
                                            text: control.modelData === "previous" ? root.settings.icons.previous
                                                : control.modelData === "next" ? root.settings.icons.next
                                                : media.playing ? root.settings.icons.pause : root.settings.icons.play
                                            textFormat: Text.PlainText
                                            color: control.main ? root.settings.popupOnAccentColor : root.settings.popupTextColor
                                            font.family: root.settings.popupIconFont.family
                                            font.weight: root.settings.popupIconFont.weight
                                            font.variableAxes: root.settings.popupIconFont.variableAxes
                                            font.pixelSize: control.main ? 14 : 12
                                        }

                                        MouseArea {
                                            id: controlArea

                                            anchors.fill: parent
                                            hoverEnabled: true
                                            enabled: control.enabledNow
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                if (control.modelData === "previous")
                                                    media.previous()
                                                else if (control.modelData === "next")
                                                    media.next()
                                                else
                                                    media.playPause()
                                            }
                                        }
                                    }
                                }

                                Item {
                                    Layout.fillWidth: true
                                }

                                Text {
                                    visible: media.duration > 0
                                    text: root.clockText(media.position) + " / " + root.clockText(media.duration)
                                    textFormat: Text.PlainText
                                    color: root.settings.popupTertiaryTextColor
                                    font.family: root.settings.popupFont.family
                                    font.pixelSize: 11
                                    font.features: { "tnum": 1 }
                                }
                            }

                            // Progress
                            Rectangle {
                                visible: media.duration > 0
                                Layout.fillWidth: true
                                Layout.topMargin: 4
                                implicitHeight: 3
                                radius: 1.5
                                color: Qt.alpha(root.settings.popupTextColor, 0.12)

                                Rectangle {
                                    width: parent.width * Math.min(1, media.position / Math.max(1, media.duration))
                                    height: parent.height
                                    radius: 1.5
                                    color: root.settings.popupAccentColor

                                    Behavior on width {
                                        NumberAnimation { duration: 900 }
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    anchors.topMargin: -6
                                    anchors.bottomMargin: -6
                                    enabled: media.canSeek
                                    cursorShape: media.canSeek ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: mouse => media.seek(media.duration * mouse.x / width)
                                }
                            }
                        }
                    }
                }

                // Volume and brightness
                Rectangle {
                    visible: root.settings.showSliders && (audio.available || brightness.available)
                    Layout.fillWidth: true
                    implicitHeight: sliders.implicitHeight + 24
                    radius: root.settings.cardRadius
                    color: root.settings.popupCardColor
                    border.width: 1
                    border.color: root.settings.popupCardBorderColor

                    ColumnLayout {
                        id: sliders

                        anchors.verticalCenter: parent.verticalCenter
                        x: 12
                        width: parent.width - 24
                        spacing: 6

                        RowLayout {
                            visible: audio.available
                            Layout.fillWidth: true
                            spacing: 10

                            Rectangle {
                                implicitWidth: 30
                                implicitHeight: 30
                                radius: 15
                                color: muteArea.containsMouse ? root.settings.popupHoverColor : "transparent"
                                Accessible.role: Accessible.Button
                                Accessible.name: audio.muted ? qsTr("Unmute") : qsTr("Mute")

                                Text {
                                    anchors.centerIn: parent
                                    text: audio.muted ? root.settings.icons.muted : root.settings.icons.volume
                                    textFormat: Text.PlainText
                                    color: audio.muted ? root.settings.popupTertiaryTextColor : root.settings.volumeColor
                                    font.family: root.settings.popupIconFont.family
                                    font.weight: root.settings.popupIconFont.weight
                                    font.variableAxes: root.settings.popupIconFont.variableAxes
                                    font.pixelSize: 15
                                }

                                MouseArea {
                                    id: muteArea

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: audio.toggleMute()
                                }
                            }

                            FatSlider {
                                Layout.fillWidth: true
                                value: audio.volume
                                fillColor: audio.muted ? root.settings.popupTertiaryTextColor : root.settings.volumeColor
                                handleColor: root.settings.popupColor
                                Accessible.name: qsTr("Volume")
                                onMoved: audio.setVolume(Math.round(value))
                            }

                            Text {
                                Layout.preferredWidth: 30
                                horizontalAlignment: Text.AlignRight
                                text: audio.volume
                                textFormat: Text.PlainText
                                color: root.settings.popupSecondaryTextColor
                                font.family: root.settings.popupFont.family
                                font.pixelSize: 12
                                font.features: { "tnum": 1 }
                            }
                        }

                        RowLayout {
                            visible: brightness.available
                            Layout.fillWidth: true
                            spacing: 10

                            Item {
                                implicitWidth: 30
                                implicitHeight: 30

                                Text {
                                    anchors.centerIn: parent
                                    text: root.settings.icons.brightness
                                    textFormat: Text.PlainText
                                    color: root.settings.popupAccentColor
                                    font.family: root.settings.popupIconFont.family
                                    font.weight: root.settings.popupIconFont.weight
                                    font.variableAxes: root.settings.popupIconFont.variableAxes
                                    font.pixelSize: 15
                                }
                            }

                            FatSlider {
                                Layout.fillWidth: true
                                value: Math.max(0, brightness.brightness)
                                fillColor: root.settings.popupAccentColor
                                handleColor: root.settings.popupColor
                                Accessible.name: qsTr("Brightness")
                                onMoved: brightness.setBrightness(Math.round(value))
                            }

                            Text {
                                Layout.preferredWidth: 30
                                horizontalAlignment: Text.AlignRight
                                text: Math.max(0, brightness.brightness)
                                textFormat: Text.PlainText
                                color: root.settings.popupSecondaryTextColor
                                font.family: root.settings.popupFont.family
                                font.pixelSize: 12
                                font.features: { "tnum": 1 }
                            }
                        }
                    }
                }

                // Do not disturb and dark mode
                RowLayout {
                    visible: root.settings.showToggles
                    Layout.fillWidth: true
                    spacing: 8

                    Repeater {
                        model: ["dnd", "dark"]

                        delegate: Rectangle {
                            id: toggle

                            required property string modelData
                            readonly property bool on: modelData === "dnd" ? notifications.doNotDisturb : windowsTheme.dark

                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            implicitHeight: 48
                            radius: root.settings.cardRadius
                            color: on ? Qt.alpha(root.settings.popupAccentColor, 0.16)
                                : toggleArea.containsMouse ? root.settings.popupHoverColor : root.settings.popupCardColor
                            border.width: 1
                            border.color: on ? Qt.alpha(root.settings.popupAccentColor, 0.45) : root.settings.popupCardBorderColor
                            Accessible.role: Accessible.CheckBox
                            Accessible.name: modelData === "dnd" ? qsTr("Do not disturb") : qsTr("Dark mode")
                            Accessible.checked: on

                            Behavior on color {
                                ColorAnimation { duration: 140 }
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 10

                                Rectangle {
                                    implicitWidth: 28
                                    implicitHeight: 28
                                    radius: 14
                                    color: toggle.on ? root.settings.popupAccentColor : root.settings.popupControlColor

                                    Text {
                                        anchors.centerIn: parent
                                        text: toggle.modelData === "dnd" ? root.settings.icons.doNotDisturb : root.settings.icons.darkMode
                                        textFormat: Text.PlainText
                                        color: toggle.on ? root.settings.popupOnAccentColor : root.settings.popupSecondaryTextColor
                                        font.family: root.settings.popupIconFont.family
                                        font.pixelSize: 13
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0

                                    Text {
                                        Layout.fillWidth: true
                                        text: toggle.modelData === "dnd" ? qsTr("Do not disturb") : qsTr("Dark mode")
                                        textFormat: Text.PlainText
                                        elide: Text.ElideRight
                                        color: root.settings.popupTextColor
                                        font.family: root.settings.popupFont.family
                                        font.pixelSize: 12
                                        font.weight: 600
                                    }

                                    Text {
                                        text: toggle.on ? qsTr("On") : qsTr("Off")
                                        textFormat: Text.PlainText
                                        color: root.settings.popupTertiaryTextColor
                                        font.family: root.settings.popupFont.family
                                        font.pixelSize: 11
                                    }
                                }
                            }

                            MouseArea {
                                id: toggleArea

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (toggle.modelData === "dnd")
                                        notifications.setDoNotDisturb(!notifications.doNotDisturb)
                                    else
                                        windowsTheme.toggle()
                                }
                            }
                        }
                    }
                }

                // Power
                RowLayout {
                    visible: root.settings.showPower
                    Layout.fillWidth: true
                    Layout.topMargin: 2
                    spacing: 8

                    Text {
                        Layout.fillWidth: true
                        text: root.armed ? qsTr("Click again to %1").arg((root.powerLabels[root.armed] ?? root.armed).toLowerCase())
                            : user.accountType
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: root.armed ? root.settings.popupDangerColor : root.settings.popupTertiaryTextColor
                        font.family: root.settings.popupFont.family
                        font.pixelSize: 12
                    }

                    Repeater {
                        model: root.settings.powerActions

                        delegate: Rectangle {
                            id: powerButton

                            required property string modelData
                            readonly property bool isArmed: root.armed === modelData

                            implicitWidth: 38
                            implicitHeight: 38
                            radius: 19
                            color: isArmed ? root.settings.popupDangerColor
                                : powerArea.containsMouse ? Qt.alpha(root.settings.popupDangerColor, 0.16)
                                : root.settings.popupControlColor
                            Accessible.role: Accessible.Button
                            Accessible.name: root.powerLabels[modelData] ?? modelData

                            Behavior on color {
                                ColorAnimation { duration: 120 }
                            }

                            Text {
                                anchors.centerIn: parent
                                text: root.settings.icons[powerButton.modelData] ?? ""
                                textFormat: Text.PlainText
                                color: powerButton.isArmed ? root.settings.popupOnAccentColor
                                    : powerArea.containsMouse ? root.settings.popupDangerColor : root.settings.popupSecondaryTextColor
                                font.family: root.settings.popupIconFont.family
                                font.weight: root.settings.popupIconFont.weight
                                font.variableAxes: root.settings.popupIconFont.variableAxes
                                font.pixelSize: 15
                            }

                            MouseArea {
                                id: powerArea

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.triggerPower(powerButton.modelData, session)
                            }

                            ToolTip {
                                popupType: Popup.Window
                                visible: powerArea.containsMouse && !powerButton.isArmed
                                delay: 500
                                text: root.powerLabels[powerButton.modelData] ?? powerButton.modelData
                            }
                        }
                    }
                }
            }

            // Notifications and wallpapers
            ColumnLayout {
                visible: root.settings.showNotifications || root.settings.showWallpapers
                Layout.preferredWidth: root.settings.sideWidth
                Layout.fillHeight: true
                spacing: 10

                Rectangle {
                    visible: root.settings.showNotifications
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 240
                    radius: root.settings.cardRadius
                    color: root.settings.popupCardColor
                    border.width: 1
                    border.color: root.settings.popupCardBorderColor

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Text {
                                text: root.settings.icons.bell
                                textFormat: Text.PlainText
                                color: root.settings.popupAccentColor
                                font.family: root.settings.popupIconFont.family
                                font.pixelSize: 15
                            }

                            Text {
                                text: qsTr("Notifications")
                                textFormat: Text.PlainText
                                color: root.settings.popupTextColor
                                font: root.settings.popupTitleFont
                            }

                            Rectangle {
                                visible: notifications.count > 0
                                implicitWidth: countLabel.implicitWidth + 14
                                implicitHeight: 20
                                radius: 10
                                color: root.settings.popupControlColor

                                Text {
                                    id: countLabel

                                    anchors.centerIn: parent
                                    text: notifications.count
                                    textFormat: Text.PlainText
                                    color: root.settings.popupSecondaryTextColor
                                    font.family: root.settings.popupFont.family
                                    font.pixelSize: 11
                                    font.weight: 600
                                }
                            }

                            Item {
                                Layout.fillWidth: true
                            }

                            Repeater {
                                model: ["dnd", "clear"]

                                delegate: Rectangle {
                                    id: headButton

                                    required property string modelData
                                    readonly property bool on: modelData === "dnd" && notifications.doNotDisturb
                                    readonly property bool usable: modelData === "dnd" ? notifications.doNotDisturbAvailable : notifications.notifications.length > 0

                                    implicitWidth: 28
                                    implicitHeight: 28
                                    radius: 14
                                    opacity: usable ? 1 : 0.4
                                    color: on ? Qt.alpha(root.settings.popupAccentColor, 0.2)
                                        : headArea.containsMouse ? root.settings.popupHoverColor : "transparent"
                                    Accessible.role: Accessible.Button
                                    Accessible.name: modelData === "dnd" ? qsTr("Do not disturb") : qsTr("Clear all")

                                    Text {
                                        anchors.centerIn: parent
                                        text: headButton.modelData === "dnd" ? root.settings.icons.doNotDisturb : root.settings.icons.clearAll
                                        textFormat: Text.PlainText
                                        color: headButton.on ? root.settings.popupAccentColor : root.settings.popupSecondaryTextColor
                                        font.family: root.settings.popupIconFont.family
                                        font.pixelSize: 13
                                    }

                                    MouseArea {
                                        id: headArea

                                        anchors.fill: parent
                                        hoverEnabled: true
                                        enabled: headButton.usable
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (headButton.modelData === "dnd")
                                                notifications.setDoNotDisturb(!notifications.doNotDisturb)
                                            else
                                                notifications.clearAll()
                                        }
                                    }

                                    ToolTip {
                                        popupType: Popup.Window
                                        visible: headArea.containsMouse
                                        delay: 500
                                        text: headButton.modelData === "dnd"
                                            ? (notifications.doNotDisturb ? qsTr("Turn off do not disturb") : qsTr("Turn on do not disturb"))
                                            : qsTr("Clear all")
                                    }
                                }
                            }
                        }

                        ListView {
                            id: notificationList

                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            spacing: 6
                            boundsBehavior: Flickable.StopAtBounds
                            model: notifications.notifications
                            ScrollBar.vertical: ScrollBar {}

                            delegate: Rectangle {
                                id: note

                                required property var modelData

                                width: ListView.view.width
                                implicitHeight: noteRow.implicitHeight + 20
                                radius: 10
                                color: noteArea.containsMouse ? root.settings.popupHoverColor : root.settings.popupControlColor
                                Accessible.role: Accessible.ListItem
                                Accessible.name: (modelData.appName ? modelData.appName + ": " : "") + modelData.title

                                RowLayout {
                                    id: noteRow

                                    x: 10
                                    y: 10
                                    width: parent.width - 20
                                    spacing: 10

                                    Item {
                                        Layout.alignment: Qt.AlignTop
                                        implicitWidth: 24
                                        implicitHeight: 24

                                        Image {
                                            id: appIcon

                                            anchors.fill: parent
                                            source: note.modelData.icon
                                            sourceSize.width: 48
                                            sourceSize.height: 48
                                            fillMode: Image.PreserveAspectFit
                                        }

                                        Text {
                                            anchors.centerIn: parent
                                            visible: appIcon.status !== Image.Ready
                                            text: root.settings.icons.bell
                                            textFormat: Text.PlainText
                                            color: root.settings.popupTertiaryTextColor
                                            font.family: root.settings.popupIconFont.family
                                            font.pixelSize: 14
                                        }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 1

                                        RowLayout {
                                            Layout.fillWidth: true
                                            // Room for the dismiss button
                                            Layout.rightMargin: 22

                                            Text {
                                                Layout.fillWidth: true
                                                text: note.modelData.appName || qsTr("Notification")
                                                textFormat: Text.PlainText
                                                elide: Text.ElideRight
                                                color: root.settings.popupTertiaryTextColor
                                                font.family: root.settings.popupFont.family
                                                font.pixelSize: 11
                                            }

                                            Text {
                                                text: root.timeAgo(note.modelData.time, dash.now)
                                                textFormat: Text.PlainText
                                                color: root.settings.popupTertiaryTextColor
                                                font.family: root.settings.popupFont.family
                                                font.pixelSize: 11
                                            }
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            visible: text !== ""
                                            text: note.modelData.title
                                            textFormat: Text.PlainText
                                            elide: Text.ElideRight
                                            color: root.settings.popupTextColor
                                            font.family: root.settings.popupFont.family
                                            font.pixelSize: 13
                                            font.weight: 600
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            visible: text !== ""
                                            text: note.modelData.body
                                            textFormat: Text.PlainText
                                            wrapMode: Text.Wrap
                                            maximumLineCount: 2
                                            elide: Text.ElideRight
                                            color: root.settings.popupSecondaryTextColor
                                            font.family: root.settings.popupFont.family
                                            font.pixelSize: 12
                                        }
                                    }
                                }

                                MouseArea {
                                    id: noteArea

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: notifications.activate(note.modelData.id)
                                }

                                Rectangle {
                                    anchors.right: parent.right
                                    anchors.top: parent.top
                                    anchors.margins: 6
                                    width: 24
                                    height: 24
                                    radius: 12
                                    visible: noteArea.containsMouse || dismissArea.containsMouse
                                    color: dismissArea.containsMouse ? root.settings.popupHoverColor : "transparent"
                                    Accessible.role: Accessible.Button
                                    Accessible.name: qsTr("Dismiss")

                                    Text {
                                        anchors.centerIn: parent
                                        text: root.settings.icons.dismiss
                                        textFormat: Text.PlainText
                                        color: root.settings.popupSecondaryTextColor
                                        font.family: root.settings.popupIconFont.family
                                        font.pixelSize: 10
                                    }

                                    MouseArea {
                                        id: dismissArea

                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: notifications.dismiss(note.modelData.id)
                                    }
                                }
                            }

                            // Nothing to show
                            Column {
                                anchors.centerIn: parent
                                width: parent.width - 32
                                visible: notificationList.count === 0
                                spacing: 6

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: root.settings.icons.bell
                                    textFormat: Text.PlainText
                                    color: root.settings.popupTertiaryTextColor
                                    font.family: root.settings.popupIconFont.family
                                    font.pixelSize: 26
                                }

                                Text {
                                    width: parent.width
                                    horizontalAlignment: Text.AlignHCenter
                                    text: notifications.allowed ? qsTr("All caught up") : qsTr("Notification access is off")
                                    textFormat: Text.PlainText
                                    color: root.settings.popupSecondaryTextColor
                                    font.family: root.settings.popupFont.family
                                    font.pixelSize: 13
                                    font.weight: 600
                                }

                                Text {
                                    width: parent.width
                                    horizontalAlignment: Text.AlignHCenter
                                    wrapMode: Text.Wrap
                                    text: notifications.allowed ? qsTr("New notifications show up here")
                                        : qsTr("Turn on notification access for apps in Windows' privacy settings")
                                    textFormat: Text.PlainText
                                    color: root.settings.popupTertiaryTextColor
                                    font.family: root.settings.popupFont.family
                                    font.pixelSize: 11
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    visible: root.settings.showWallpapers
                    Layout.fillWidth: true
                    implicitHeight: 150
                    radius: root.settings.cardRadius
                    color: root.settings.popupCardColor
                    border.width: 1
                    border.color: root.settings.popupCardBorderColor

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Text {
                                text: root.settings.icons.wallpaper
                                textFormat: Text.PlainText
                                color: root.settings.popupAccentColor
                                font.family: root.settings.popupIconFont.family
                                font.pixelSize: 15
                            }

                            Text {
                                Layout.fillWidth: true
                                text: qsTr("Wallpapers")
                                textFormat: Text.PlainText
                                color: root.settings.popupTextColor
                                font: root.settings.popupTitleFont
                            }

                            Repeater {
                                model: ["shuffle", "refresh"]

                                delegate: Rectangle {
                                    id: wallButton

                                    required property string modelData

                                    implicitWidth: 28
                                    implicitHeight: 28
                                    radius: 14
                                    color: wallArea.containsMouse ? root.settings.popupHoverColor : "transparent"
                                    Accessible.role: Accessible.Button
                                    Accessible.name: modelData === "shuffle" ? qsTr("Random wallpaper") : qsTr("Read the folder again")

                                    Text {
                                        anchors.centerIn: parent
                                        text: wallButton.modelData === "shuffle" ? root.settings.icons.shuffle : root.settings.icons.refresh
                                        textFormat: Text.PlainText
                                        color: root.settings.popupSecondaryTextColor
                                        font.family: root.settings.popupIconFont.family
                                        font.pixelSize: 13
                                    }

                                    MouseArea {
                                        id: wallArea

                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: wallButton.modelData === "shuffle" ? wallpapers.setRandomWallpaper() : wallpapers.refresh()
                                    }

                                    ToolTip {
                                        popupType: Popup.Window
                                        visible: wallArea.containsMouse
                                        delay: 500
                                        text: wallButton.Accessible.name
                                    }
                                }
                            }
                        }

                        ListView {
                            id: wallpaperList

                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            orientation: ListView.Horizontal
                            clip: true
                            spacing: 8
                            boundsBehavior: Flickable.StopAtBounds
                            model: wallpapers.images
                            ScrollBar.horizontal: ScrollBar {}

                            // Scrolls to here, eased, on each wheel step
                            function scrollBy(delta: real) {
                                const end = originX + Math.max(0, contentWidth - width)
                                const from = wheelScroll.running ? wheelScroll.to : contentX
                                wheelScroll.to = Math.max(originX, Math.min(end, from - delta))
                                wheelScroll.restart()
                            }

                            NumberAnimation {
                                id: wheelScroll

                                target: wallpaperList
                                property: "contentX"
                                duration: 180
                                easing.type: Easing.OutCubic
                            }

                            // A mouse wheel turns up and down; the strip runs sideways. A touchpad's sideways swipe
                            // moves it too
                            WheelHandler {
                                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                                onWheel: event => {
                                    const step = Math.abs(event.angleDelta.x) > Math.abs(event.angleDelta.y)
                                        ? event.angleDelta.x : event.angleDelta.y
                                    wallpaperList.scrollBy(step * 1.25)
                                }
                            }

                            delegate: Item {
                                id: shot

                                required property var modelData
                                required property int index
                                readonly property bool current: index === dash.currentWallpaper

                                width: Math.round(height * 1.6)
                                height: ListView.view.height - 8

                                WallpaperThumbnail {
                                    id: thumb

                                    path: shot.modelData.path
                                    size: Qt.size(Math.round(shot.width * 2), Math.round(shot.height * 2))
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: 8
                                    color: root.settings.popupControlColor
                                }

                                Image {
                                    id: shotImage

                                    anchors.fill: parent
                                    source: thumb.source
                                    fillMode: Image.PreserveAspectCrop
                                    visible: false
                                }

                                Item {
                                    id: shotMask

                                    anchors.fill: parent
                                    layer.enabled: true
                                    visible: false

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: 8
                                    }
                                }

                                MultiEffect {
                                    anchors.fill: parent
                                    source: shotImage
                                    maskEnabled: true
                                    maskSource: shotMask
                                    maskThresholdMin: 0.5
                                    maskSpreadAtMin: 1.0
                                    visible: shotImage.status === Image.Ready
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: 8
                                    color: "transparent"
                                    border.width: shot.current ? 2 : shotArea.containsMouse ? 1 : 0
                                    border.color: shot.current ? root.settings.popupAccentColor : root.settings.popupTextColor
                                }

                                MouseArea {
                                    id: shotArea

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: wallpapers.setWallpaper(shot.modelData.path)
                                }

                                ToolTip {
                                    popupType: Popup.Window
                                    visible: shotArea.containsMouse
                                    delay: 600
                                    text: shot.modelData.name
                                }
                            }

                            Text {
                                anchors.centerIn: parent
                                width: parent.width - 24
                                visible: wallpaperList.count === 0
                                horizontalAlignment: Text.AlignHCenter
                                wrapMode: Text.Wrap
                                text: wallpapers.scanning ? qsTr("Reading the folder...")
                                    : qsTr("No images here. Choose a folder in Orrery's settings.")
                                textFormat: Text.PlainText
                                color: root.settings.popupTertiaryTextColor
                                font.family: root.settings.popupFont.family
                                font.pixelSize: 12
                            }
                        }
                    }
                }
            }
        }
    }
}
