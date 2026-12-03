pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import QtQuick.Shapes
import Yasb
import Yasb.Bar
import Yasb.Themes
import "../../layouts"
import "../FrameWelcome"

// Caelestia's utilities: quick toggles, a Pomodoro timer and the power mode in a panel that grows out of the lower end of a side bar
// while the pointer rests there. Wi-Fi hides on PCs without it.
Item {
    id: utilities

    required property BarBase bar
    readonly property Theme theme: bar.theme

    // Length of the stretch at the bar's end that opens the panel, in pixels
    property int hoverLength: 160
    property int toggleSize: 48
    // Which recorder the record toggle drives: nvidia (Alt+F9), obs (through OBS's WebSocket server, which has to be
    // on in Tools > WebSocket Server Settings) or windows (Xbox Game Bar, Win+Alt+R)
    property string recorder: ThemeSettings.recorder
    // The password of OBS's WebSocket server; "" when its authentication is off. Set in the welcome guide's settings,
    // which keep it out of the theme's files
    property string obsPassword: ThemeSettings.obsPassword
    // Whether a recording was started from here; the recorders don't report it, so it can drift if one is
    // started or stopped elsewhere
    property bool recording: false
    property color cardColor: theme.colors.card
    property color offColor: theme.colors.control
    property color onColor: theme.colors.accent
    property color textColor: theme.colors.text
    property color secondaryColor: theme.colors.textSecondary
    property color textOnAccentColor: theme.colors.textOnAccent
    property font font
    font.family: theme.popup.font.family
    font.pixelSize: 12
    property font iconFont
    iconFont.family: theme.popup.iconFont.family
    iconFont.pixelSize: 18

    // The bar hides widgets with no size, so the panel takes the hover stretch; nothing is drawn there
    implicitWidth: bar.width
    implicitHeight: hoverLength

    Component.onDestruction: drawer.hide()

    HoverHandler {
        id: zoneHover

        onHoveredChanged: {
            if (hovered)
                drawer.open(false)
        }
    }

    WifiNetworks {
        id: wifi
    }

    BluetoothMonitor {
        id: bluetooth
    }

    AudioInput {
        id: microphone
    }

    DoNotDisturb {
        id: dnd
    }

    NotificationCenter {
        id: center
    }

    // Tallest the notification list grows before it scrolls, in pixels
    property int notificationsHeight: 360

    // The notifications by app, newest app first, each app's notifications newest first
    readonly property var groups: {
        const byApp = new Map()
        for (const notification of center.notifications) {
            const key = notification.appId || notification.appName
            if (!byApp.has(key))
                byApp.set(key, { appId: notification.appId, appName: notification.appName || qsTr("Unknown app"),
                    icon: notification.icon, items: [] })
            byApp.get(key).items.push(notification)
        }
        return [...byApp.values()]
    }

    function ago(time: real): string {
        const minutes = Math.floor((Date.now() - time) / 60000)
        if (minutes < 1)
            return qsTr("now")
        if (minutes < 60)
            return qsTr("%1 min").arg(minutes)
        const hours = Math.floor(minutes / 60)
        return hours < 24 ? qsTr("%1 h").arg(hours) : qsTr("%1 d").arg(Math.floor(hours / 24))
    }

    // The Pomodoro timer reads these from the first widget attached to it
    QtObject {
        id: pomodoro

        property QtObject settings: QtObject {
            // Minutes of each part, and focus sessions before a long break
            property int focusMinutes: 25
            property int shortBreakMinutes: 5
            property int longBreakMinutes: 15
            property int sessionsBeforeLongBreak: 4
            property bool autoStartBreaks: true
            property bool autoStartFocus: false
            // When a part ends: a notification (shown by FrameToasts) and YASB's sound
            property bool toast: true
            property bool sound: true
            property url soundFile
        }

        Component.onCompleted: PomodoroTimer.attach(pomodoro)
        Component.onDestruction: PomodoroTimer.detach(pomodoro)
    }

    // The Material You scheme and mode the wallpaper colours are drawn with, as matugen/apply.ps1 keeps them
    property string scheme: "scheme-smart"
    property string mode: "dark"
    property string themeScript: decodeURIComponent(Qt.resolvedUrl("../../matugen/apply.ps1").toString().replace("file:///", ""))
    readonly property var schemes: [
        { id: "scheme-smart", name: qsTr("Smart") },
        { id: "scheme-tonal-spot", name: qsTr("Tonal") },
        { id: "scheme-vibrant", name: qsTr("Vibrant") },
        { id: "scheme-expressive", name: qsTr("Expressive") },
        { id: "scheme-fidelity", name: qsTr("Fidelity") },
        { id: "scheme-monochrome", name: qsTr("Mono") }
    ]

    function applyTheme(newScheme: string, newMode: string) {
        scheme = newScheme
        mode = newMode
        applyThemeProcess.command = ["powershell.exe", "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass",
            "-File", themeScript, "-Scheme", newScheme, "-Mode", newMode]
        applyThemeProcess.run()
    }

    // Reads the saved scheme and mode once
    Component.onCompleted: {
        const [savedScheme, savedMode] = FileStore.read(Qt.resolvedUrl("../../matugen/scheme.txt")).trim().split(/\s+/)
        if (savedScheme && savedMode) {
            scheme = savedScheme
            mode = savedMode
        }
    }

    Process {
        id: applyThemeProcess

        onFailed: console.warn("Changing the scheme failed:", error)
    }

    function clock(seconds: int): string {
        return `${Math.floor(seconds / 60)}:${String(seconds % 60).padStart(2, "0")}`
    }

    Process {
        id: settings

        command: ["explorer.exe", "ms-settings:"]
    }

    // Keeps the PC and screen awake while it runs: a hidden PowerShell holding SetThreadExecutionState
    Process {
        id: awake

        command: ["powershell.exe", "-NoProfile", "-NonInteractive", "-WindowStyle", "Hidden", "-EncodedCommand",
            "JABrACAAPQAgAEEAZABkAC0AVAB5AHAAZQAgAC0ATQBlAG0AYgBlAHIARABlAGYAaQBuAGkAdABpAG8AbgAgACcAWwBEAGwAbABJAG0AcABvAHIAdAAoACIAdQBzAGUAcgAzADIALgBkAGwAbAAiACkAXQAgAHAAdQBiAGwAaQBjACAAcwB0AGEAdABpAGMAIABlAHgAdABlAHIAbgAgAHYAbwBpAGQAIABrAGUAeQBiAGQAXwBlAHYAZQBuAHQAKABiAHkAdABlACAAdgAsACAAYgB5AHQAZQAgAHMALAAgAHUAaQBuAHQAIABmACwAIABTAHkAcwB0AGUAbQAuAFUASQBuAHQAUAB0AHIAIABlACkAOwAgAFsARABsAGwASQBtAHAAbwByAHQAKAAiAGsAZQByAG4AZQBsADMAMgAuAGQAbABsACIAKQBdACAAcAB1AGIAbABpAGMAIABzAHQAYQB0AGkAYwAgAGUAeAB0AGUAcgBuACAAdQBpAG4AdAAgAFMAZQB0AFQAaAByAGUAYQBkAEUAeABlAGMAdQB0AGkAbwBuAFMAdABhAHQAZQAoAHUAaQBuAHQAIABmACkAOwAnACAALQBOAGEAbQBlACAASwAgAC0ATgBhAG0AZQBzAHAAYQBjAGUAIABZACAALQBQAGEAcwBzAFQAaAByAHUAOwAgAHcAaABpAGwAZQAgACgAJAB0AHIAdQBlACkAIAB7ACAAWwB2AG8AaQBkAF0AJABrADoAOgBTAGUAdABUAGgAcgBlAGEAZABFAHgAZQBjAHUAdABpAG8AbgBTAHQAYQB0AGUAKAAwAHgAOAAwADAAMAAwADAAMAAzACkAOwAgAFMAdABhAHIAdAAtAFMAbABlAGUAcAAgAC0AUwBlAGMAbwBuAGQAcwAgADMAMAAgAH0A"]
    }

    // OBS reports whether it records, so with it the toggle shows the real state
    Loader {
        id: obs

        active: utilities.recorder === "obs"
        sourceComponent: ObsStudio {
            password: utilities.obsPassword
        }
    }

    // Presses the recorder's start/stop shortcut: Alt+F9 for NVIDIA, Win+Alt+R for the Xbox Game Bar
    Process {
        id: recordKeys

        command: ["powershell.exe", "-NoProfile", "-NonInteractive", "-WindowStyle", "Hidden", "-EncodedCommand",
            utilities.recorder === "nvidia" ? "JABrACAAPQAgAEEAZABkAC0AVAB5AHAAZQAgAC0ATQBlAG0AYgBlAHIARABlAGYAaQBuAGkAdABpAG8AbgAgACcAWwBEAGwAbABJAG0AcABvAHIAdAAoACIAdQBzAGUAcgAzADIALgBkAGwAbAAiACkAXQAgAHAAdQBiAGwAaQBjACAAcwB0AGEAdABpAGMAIABlAHgAdABlAHIAbgAgAHYAbwBpAGQAIABrAGUAeQBiAGQAXwBlAHYAZQBuAHQAKABiAHkAdABlACAAdgAsACAAYgB5AHQAZQAgAHMALAAgAHUAaQBuAHQAIABmACwAIABTAHkAcwB0AGUAbQAuAFUASQBuAHQAUAB0AHIAIABlACkAOwAgAFsARABsAGwASQBtAHAAbwByAHQAKAAiAGsAZQByAG4AZQBsADMAMgAuAGQAbABsACIAKQBdACAAcAB1AGIAbABpAGMAIABzAHQAYQB0AGkAYwAgAGUAeAB0AGUAcgBuACAAdQBpAG4AdAAgAFMAZQB0AFQAaAByAGUAYQBkAEUAeABlAGMAdQB0AGkAbwBuAFMAdABhAHQAZQAoAHUAaQBuAHQAIABmACkAOwAnACAALQBOAGEAbQBlACAASwAgAC0ATgBhAG0AZQBzAHAAYQBjAGUAIABZACAALQBQAGEAcwBzAFQAaAByAHUAOwAgACQAawA6ADoAawBlAHkAYgBkAF8AZQB2AGUAbgB0ACgAMQA4ACwAIAAwACwAIAAwACwAIABbAFUASQBuAHQAUAB0AHIAXQA6ADoAWgBlAHIAbwApADsAIAAkAGsAOgA6AGsAZQB5AGIAZABfAGUAdgBlAG4AdAAoADEAMgAwACwAIAAwACwAIAAwACwAIABbAFUASQBuAHQAUAB0AHIAXQA6ADoAWgBlAHIAbwApADsAIABTAHQAYQByAHQALQBTAGwAZQBlAHAAIAAtAE0AaQBsAGwAaQBzAGUAYwBvAG4AZABzACAANgAwADsAIAAkAGsAOgA6AGsAZQB5AGIAZABfAGUAdgBlAG4AdAAoADEAMgAwACwAIAAwACwAIAAyACwAIABbAFUASQBuAHQAUAB0AHIAXQA6ADoAWgBlAHIAbwApADsAIAAkAGsAOgA6AGsAZQB5AGIAZABfAGUAdgBlAG4AdAAoADEAOAAsACAAMAAsACAAMgAsACAAWwBVAEkAbgB0AFAAdAByAF0AOgA6AFoAZQByAG8AKQA7AA=="
                : "JABrACAAPQAgAEEAZABkAC0AVAB5AHAAZQAgAC0ATQBlAG0AYgBlAHIARABlAGYAaQBuAGkAdABpAG8AbgAgACcAWwBEAGwAbABJAG0AcABvAHIAdAAoACIAdQBzAGUAcgAzADIALgBkAGwAbAAiACkAXQAgAHAAdQBiAGwAaQBjACAAcwB0AGEAdABpAGMAIABlAHgAdABlAHIAbgAgAHYAbwBpAGQAIABrAGUAeQBiAGQAXwBlAHYAZQBuAHQAKABiAHkAdABlACAAdgAsACAAYgB5AHQAZQAgAHMALAAgAHUAaQBuAHQAIABmACwAIABTAHkAcwB0AGUAbQAuAFUASQBuAHQAUAB0AHIAIABlACkAOwAgAFsARABsAGwASQBtAHAAbwByAHQAKAAiAGsAZQByAG4AZQBsADMAMgAuAGQAbABsACIAKQBdACAAcAB1AGIAbABpAGMAIABzAHQAYQB0AGkAYwAgAGUAeAB0AGUAcgBuACAAdQBpAG4AdAAgAFMAZQB0AFQAaAByAGUAYQBkAEUAeABlAGMAdQB0AGkAbwBuAFMAdABhAHQAZQAoAHUAaQBuAHQAIABmACkAOwAnACAALQBOAGEAbQBlACAASwAgAC0ATgBhAG0AZQBzAHAAYQBjAGUAIABZACAALQBQAGEAcwBzAFQAaAByAHUAOwAgACQAawA6ADoAawBlAHkAYgBkAF8AZQB2AGUAbgB0ACgAOQAxACwAIAAwACwAIAAwACwAIABbAFUASQBuAHQAUAB0AHIAXQA6ADoAWgBlAHIAbwApADsAIAAkAGsAOgA6AGsAZQB5AGIAZABfAGUAdgBlAG4AdAAoADEAOAAsACAAMAAsACAAMAAsACAAWwBVAEkAbgB0AFAAdAByAF0AOgA6AFoAZQByAG8AKQA7ACAAJABrADoAOgBrAGUAeQBiAGQAXwBlAHYAZQBuAHQAKAA4ADIALAAgADAALAAgADAALAAgAFsAVQBJAG4AdABQAHQAcgBdADoAOgBaAGUAcgBvACkAOwAgAFMAdABhAHIAdAAtAFMAbABlAGUAcAAgAC0ATQBpAGwAbABpAHMAZQBjAG8AbgBkAHMAIAA2ADAAOwAgACQAawA6ADoAawBlAHkAYgBkAF8AZQB2AGUAbgB0ACgAOAAyACwAIAAwACwAIAAyACwAIABbAFUASQBuAHQAUAB0AHIAXQA6ADoAWgBlAHIAbwApADsAIAAkAGsAOgA6AGsAZQB5AGIAZABfAGUAdgBlAG4AdAAoADEAOAAsACAAMAAsACAAMgAsACAAWwBVAEkAbgB0AFAAdAByAF0AOgA6AFoAZQByAG8AKQA7ACAAJABrADoAOgBrAGUAeQBiAGQAXwBlAHYAZQBuAHQAKAA5ADEALAAgADAALAAgADIALAAgAFsAVQBJAG4AdABQAHQAcgBdADoAOgBaAGUAcgBvACkAOwA="]
    }

    component Label: Text {
        color: utilities.textColor
        font.family: utilities.font.family
        font.pixelSize: utilities.font.pixelSize
    }

    // A round button, filled with the accent while on
    component Toggle: Rectangle {
        id: toggle

        required property string glyph
        required property string name
        property bool on: false

        signal clicked

        implicitWidth: utilities.toggleSize
        implicitHeight: utilities.toggleSize
        radius: on ? width / 2 : 14
        color: on ? utilities.onColor : hover.hovered ? utilities.theme.colors.controlHover : utilities.offColor
        Accessible.role: Accessible.CheckBox
        Accessible.name: name
        Accessible.checked: on

        Behavior on radius {
            NumberAnimation { duration: 250; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.2, 0, 0, 1, 1, 1] }
        }
        Behavior on color {
            ColorAnimation { duration: 150 }
        }

        Text {
            anchors.centerIn: parent
            text: toggle.glyph
            color: toggle.on ? utilities.textOnAccentColor : utilities.textColor
            font.family: utilities.iconFont.family
            font.pixelSize: utilities.iconFont.pixelSize
        }

        HoverHandler {
            id: hover

            cursorShape: Qt.PointingHandCursor
        }

        QQC.ToolTip {
            parent: toggle
            popupType: QQC.Popup.Window
            visible: hover.hovered
            delay: 600
            text: toggle.name
        }

        TapHandler {
            onTapped: toggle.clicked()
        }
    }

    // A small round cross
    component Dismiss: Text {
        id: dismiss

        signal clicked

        text: "close"
        color: dismissHover.hovered ? utilities.textColor : utilities.theme.colors.textTertiary
        font.family: utilities.iconFont.family
        font.pixelSize: 14
        padding: 2

        HoverHandler {
            id: dismissHover

            cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
            onTapped: dismiss.clicked()
        }
    }

    FrameDrawer {
        id: drawer

        bar: utilities.bar
        align: "end"
        keepOpen: zoneHover.hovered
        title: "Frame Utilities"

        ColumnLayout {
            spacing: 10

            // Notifications grouped by app: click one to open it, the cross dismisses it or its app's group
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: notificationColumn.implicitHeight + 28
                radius: 18
                color: utilities.cardColor

                ColumnLayout {
                    id: notificationColumn

                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true

                        Label {
                            Layout.fillWidth: true
                            text: center.notifications.length > 0
                                ? qsTr("Notifications · %1").arg(center.notifications.length) : qsTr("Notifications")
                            font.pixelSize: 13
                            font.weight: 600
                        }

                        Label {
                            visible: center.notifications.length > 0
                            text: qsTr("Clear all")
                            color: clearHover.hovered ? utilities.onColor : utilities.secondaryColor

                            HoverHandler {
                                id: clearHover

                                cursorShape: Qt.PointingHandCursor
                            }

                            TapHandler {
                                onTapped: center.clearAll()
                            }
                        }
                    }

                    Label {
                        Layout.fillWidth: true
                        visible: !center.allowed || utilities.groups.length === 0
                        text: !center.allowed ? qsTr("Windows privacy settings block notification access")
                            : qsTr("All caught up")
                        color: utilities.secondaryColor
                        wrapMode: Text.Wrap
                    }

                    QQC.ScrollView {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.min(groupList.implicitHeight, utilities.notificationsHeight)
                        visible: utilities.groups.length > 0
                        contentWidth: availableWidth
                        clip: true

                        ColumnLayout {
                            id: groupList

                            width: parent.width
                            spacing: 8

                            Repeater {
                                model: utilities.groups

                                delegate: Rectangle {
                                    id: group

                                    required property var modelData

                                    Layout.fillWidth: true
                                    implicitHeight: groupColumn.implicitHeight + 20
                                    radius: 14
                                    color: utilities.offColor

                                    ColumnLayout {
                                        id: groupColumn

                                        anchors.fill: parent
                                        anchors.margins: 10
                                        spacing: 4

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 8

                                            Image {
                                                Layout.preferredWidth: 16
                                                Layout.preferredHeight: 16
                                                visible: group.modelData.icon !== ""
                                                source: group.modelData.icon
                                                sourceSize: Qt.size(16, 16)
                                            }

                                            Label {
                                                Layout.fillWidth: true
                                                text: group.modelData.appName
                                                color: utilities.secondaryColor
                                                font.weight: 600
                                                elide: Text.ElideRight
                                            }

                                            Dismiss {
                                                onClicked: center.clearApp(group.modelData.appId)
                                            }
                                        }

                                        Repeater {
                                            model: group.modelData.items

                                            delegate: Rectangle {
                                                id: notification

                                                required property var modelData

                                                Layout.fillWidth: true
                                                implicitHeight: itemRow.implicitHeight + 12
                                                radius: 10
                                                color: itemHover.hovered ? utilities.theme.colors.hover : "transparent"

                                                RowLayout {
                                                    id: itemRow

                                                    anchors.fill: parent
                                                    anchors.margins: 6
                                                    spacing: 10

                                                    Image {
                                                        Layout.preferredWidth: 32
                                                        Layout.preferredHeight: 32
                                                        Layout.alignment: Qt.AlignTop
                                                        visible: notification.modelData.logo !== ""
                                                        source: notification.modelData.logo
                                                        sourceSize: Qt.size(64, 64)
                                                        fillMode: Image.PreserveAspectCrop
                                                    }

                                                    ColumnLayout {
                                                        Layout.fillWidth: true
                                                        spacing: 2

                                                        RowLayout {
                                                            Layout.fillWidth: true

                                                            Label {
                                                                Layout.fillWidth: true
                                                                text: notification.modelData.title
                                                                textFormat: Text.PlainText
                                                                font.weight: 600
                                                                elide: Text.ElideRight
                                                            }

                                                            Label {
                                                                text: utilities.ago(notification.modelData.time)
                                                                color: utilities.theme.colors.textTertiary
                                                                font.pixelSize: 11
                                                            }

                                                            Dismiss {
                                                                onClicked: center.dismiss(notification.modelData.id)
                                                            }
                                                        }

                                                        Label {
                                                            Layout.fillWidth: true
                                                            visible: text !== ""
                                                            text: notification.modelData.body
                                                            textFormat: Text.PlainText
                                                            color: utilities.secondaryColor
                                                            wrapMode: Text.Wrap
                                                            maximumLineCount: 3
                                                            elide: Text.ElideRight
                                                        }
                                                    }
                                                }

                                                HoverHandler {
                                                    id: itemHover

                                                    cursorShape: Qt.PointingHandCursor
                                                }

                                                TapHandler {
                                                    onTapped: {
                                                        drawer.close()
                                                        center.activate(notification.modelData.id)
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitWidth: toggles.implicitWidth + 32
                implicitHeight: toggleColumn.implicitHeight + 28
                radius: 18
                color: utilities.cardColor

                ColumnLayout {
                    id: toggleColumn

                    anchors.centerIn: parent
                    spacing: 10

                    Label {
                        text: qsTr("Quick toggles")
                        font.pixelSize: 13
                        font.weight: 600
                    }

                    RowLayout {
                        id: toggles

                        spacing: 10

                        Toggle {
                            visible: wifi.available
                            glyph: "wifi"
                            name: qsTr("Wi-Fi")
                            on: wifi.enabled
                            onClicked: wifi.setEnabled(!wifi.enabled)
                        }

                        Toggle {
                            glyph: "bluetooth"
                            name: qsTr("Bluetooth")
                            on: bluetooth.radioOn
                            onClicked: bluetooth.setRadio(!bluetooth.radioOn)
                        }

                        Toggle {
                            visible: microphone.available
                            glyph: microphone.muted ? "mic_off" : "mic"
                            name: qsTr("Microphone")
                            on: !microphone.muted
                            onClicked: microphone.toggleMute()
                        }

                        Toggle {
                            visible: dnd.available
                            glyph: "do_not_disturb_on"
                            name: qsTr("Do not disturb")
                            // FrameToasts keeps Windows on "priority" to hide its banners; "alarms only" silences
                            // the toasts too
                            on: dnd.status === "alarms"
                            onClicked: dnd.setStatus(on ? "priority" : "alarms")
                        }

                        Toggle {
                            glyph: "screen_record"
                            name: qsTr("Record")
                            on: utilities.recorder === "obs" ? obs.item?.recording?.active ?? false : utilities.recording
                            onClicked: {
                                if (utilities.recorder === "obs") {
                                    obs.item?.toggleRecord()
                                    return
                                }
                                utilities.recording = !utilities.recording
                                recordKeys.run()
                            }
                        }

                        Toggle {
                            glyph: "coffee"
                            name: qsTr("Keep awake")
                            on: awake.running
                            onClicked: awake.running ? awake.kill() : awake.run()
                        }

                        Toggle {
                            glyph: "settings"
                            name: qsTr("Settings")
                            onClicked: {
                                drawer.close()
                                settings.start()
                            }
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                visible: PowerModes.supported
                implicitHeight: modeColumn.implicitHeight + 28
                radius: 18
                color: utilities.cardColor

                ColumnLayout {
                    id: modeColumn

                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 10

                    Label {
                        text: qsTr("Power mode")
                        font.pixelSize: 13
                        font.weight: 600
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Repeater {
                            model: PowerModes.modes

                            delegate: Rectangle {
                                id: mode

                                required property var modelData
                                readonly property bool current: modelData.id === PowerModes.acModeId

                                Layout.fillWidth: true
                                implicitHeight: 32
                                radius: 16
                                color: current ? utilities.onColor : modeHover.hovered
                                    ? utilities.theme.colors.controlHover : utilities.offColor

                                Label {
                                    anchors.centerIn: parent
                                    text: mode.modelData.id === "efficiency" ? qsTr("Efficiency")
                                        : mode.modelData.id === "performance" ? qsTr("Performance") : qsTr("Balanced")
                                    color: mode.current ? utilities.textOnAccentColor : utilities.textColor
                                    font.weight: mode.current ? 600 : 400
                                }

                                HoverHandler {
                                    id: modeHover

                                    cursorShape: Qt.PointingHandCursor
                                }

                                TapHandler {
                                    onTapped: PowerModes.setMode(mode.modelData.id, "ac")
                                }
                            }
                        }
                    }
                }
            }

            // Colour scheme: which Material You variant is drawn from the wallpaper, and dark or light
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: schemeColumn.implicitHeight + 28
                radius: 18
                color: utilities.cardColor

                ColumnLayout {
                    id: schemeColumn

                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true

                        Label {
                            Layout.fillWidth: true
                            text: qsTr("Colour scheme")
                            font.pixelSize: 13
                            font.weight: 600
                        }

                        Toggle {
                            implicitWidth: 32
                            implicitHeight: 32
                            glyph: utilities.mode === "dark" ? "dark_mode" : "light_mode"
                            name: utilities.mode === "dark" ? qsTr("Switch to light") : qsTr("Switch to dark")
                            onClicked: utilities.applyTheme(utilities.scheme, utilities.mode === "dark" ? "light" : "dark")
                        }
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        columns: 3
                        rowSpacing: 6
                        columnSpacing: 6

                        Repeater {
                            model: utilities.schemes

                            delegate: Rectangle {
                                id: schemeChip

                                required property var modelData
                                readonly property bool current: modelData.id === utilities.scheme

                                Layout.fillWidth: true
                                implicitHeight: 32
                                radius: 16
                                color: current ? utilities.onColor : schemeHover.hovered
                                    ? utilities.theme.colors.controlHover : utilities.offColor

                                Behavior on color {
                                    ColorAnimation { duration: 150 }
                                }

                                Label {
                                    anchors.centerIn: parent
                                    text: schemeChip.modelData.name
                                    color: schemeChip.current ? utilities.textOnAccentColor : utilities.textColor
                                    font.weight: schemeChip.current ? 600 : 400
                                }

                                HoverHandler {
                                    id: schemeHover

                                    cursorShape: Qt.PointingHandCursor
                                }

                                TapHandler {
                                    onTapped: {
                                        if (!schemeChip.current)
                                            utilities.applyTheme(schemeChip.modelData.id, utilities.mode)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Pomodoro: the part's time left in a ring, its controls and today's focus
            Rectangle {
                Layout.fillWidth: true
                // Its row's width counts in the panel's, so the controls stay inside with wider fonts or texts
                implicitWidth: pomodoroRow.implicitWidth + 28
                implicitHeight: pomodoroRow.implicitHeight + 28
                radius: 18
                color: utilities.cardColor

                RowLayout {
                    id: pomodoroRow

                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 14

                    Item {
                        implicitWidth: 64
                        implicitHeight: 64

                        Shape {
                            anchors.fill: parent
                            preferredRendererType: Shape.CurveRenderer

                            ShapePath {
                                fillColor: "transparent"
                                strokeColor: utilities.offColor
                                strokeWidth: 5
                                capStyle: ShapePath.RoundCap

                                PathAngleArc {
                                    centerX: 32
                                    centerY: 32
                                    radiusX: 28
                                    radiusY: 28
                                    startAngle: -90
                                    sweepAngle: 360
                                }
                            }

                            ShapePath {
                                fillColor: "transparent"
                                strokeColor: PomodoroTimer.phase === "focus" ? utilities.onColor
                                    : utilities.theme.colors.success
                                strokeWidth: 5
                                capStyle: ShapePath.RoundCap

                                PathAngleArc {
                                    centerX: 32
                                    centerY: 32
                                    radiusX: 28
                                    radiusY: 28
                                    startAngle: -90
                                    sweepAngle: 360 * Math.max(0.001, PomodoroTimer.progress)
                                }
                            }
                        }

                        Label {
                            anchors.centerIn: parent
                            text: utilities.clock(PomodoroTimer.secondsLeft)
                            font.pixelSize: 13
                            font.weight: 600
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Label {
                            text: PomodoroTimer.phase === "focus" ? qsTr("Focus")
                                : PomodoroTimer.phase === "short" ? qsTr("Short break") : qsTr("Long break")
                            font.pixelSize: 13
                            font.weight: 600
                        }

                        Label {
                            text: PomodoroTimer.phase === "focus"
                                ? qsTr("Session %1 of %2").arg(Math.min(PomodoroTimer.cycle + 1, pomodoro.settings.sessionsBeforeLongBreak))
                                    .arg(pomodoro.settings.sessionsBeforeLongBreak)
                                : qsTr("%1 of %2 done").arg(Math.min(PomodoroTimer.cycle, pomodoro.settings.sessionsBeforeLongBreak))
                                    .arg(pomodoro.settings.sessionsBeforeLongBreak)
                            color: utilities.secondaryColor
                            font.pixelSize: 11
                        }

                        Label {
                            text: qsTr("Today: %1 · %2 min").arg(PomodoroTimer.sessionsToday)
                                .arg(Math.round(PomodoroTimer.focusSecondsToday / 60))
                            color: utilities.secondaryColor
                            font.pixelSize: 11
                        }
                    }

                    Toggle {
                        glyph: PomodoroTimer.running ? "pause" : "play_arrow"
                        name: PomodoroTimer.running ? qsTr("Pause") : qsTr("Start")
                        on: PomodoroTimer.running
                        onClicked: PomodoroTimer.toggle()
                    }

                    Toggle {
                        glyph: "skip_next"
                        name: qsTr("Skip")
                        onClicked: PomodoroTimer.skip()
                    }

                    Toggle {
                        glyph: "restart_alt"
                        name: qsTr("Reset")
                        // Dimmed, not hidden, so the panel keeps its width when a session starts
                        enabled: PomodoroTimer.started
                        opacity: enabled ? 1 : 0.4
                        onClicked: PomodoroTimer.reset()
                    }
                }
            }
        }
    }
}
