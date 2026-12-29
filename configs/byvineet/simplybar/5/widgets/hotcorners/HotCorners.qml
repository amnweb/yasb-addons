pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import Yasb
import Yasb.Bar
import Yasb.Themes
import "../bus"

Item {
    id: root

    required property BarBase bar
    readonly property Theme theme: bar.theme

    component Settings: QtObject {
        required property Theme theme

        // Master switch — set false and the zones disappear
        property bool enabled: ControlBus.hotCornersEnabled
        property int cornerWidth: ControlBus.hotCornersWidth
        property int cornerHeight: ControlBus.hotCornersHeight
        property string leftAction: ControlBus.hotCornersLeftAction
        property string rightAction: ControlBus.hotCornersRightAction
        property string leftShiftAction: ControlBus.hotCornersLeftShiftAction
        property string rightShiftAction: ControlBus.hotCornersRightShiftAction
        property bool pauseFullscreen: ControlBus.hotCornersPauseFullscreen
        // Percentage points per wheel notch
        property int volumeStep: ControlBus.hotCornersVolumeStep
        property int brightnessStep: ControlBus.hotCornersBrightnessStep
        property bool invertWheel: ControlBus.hotCornersInvertWheel
        // The confirming pill beside the corner
        property bool showOsd: ControlBus.hotCornersShowOsd
        property int osdHoldMs: 900
        property int osdWidth: 172
        property int osdHeight: 44
        property int osdEdgeGap: 14      // inset from the screen's left/right edge
        property int osdBarGap: 6        // gap below the zone's bottom
        // Pill look — flat glass, same family as the hover tips
        property color osdColor: theme.popup.background
        property color osdBorderColor: theme.popup.border
        property color accentColor: theme.colors.accent
        property color textColor: theme.colors.text
        property color trackColor: theme.colors.textDisabled
        property font iconFont: theme.popup.iconFont
        property font labelFont: theme.popup.font
    }

    readonly property Settings settings: Settings { theme: root.theme }

    SbHotkey {
        action: "hotCornersHotkey"
        keys: ControlBus.hotCornersHotkey.trim()
        onActivated: ControlBus.setSetting("hotCornersEnabled", !ControlBus.hotCornersEnabled)
    }

    // Live sources — the same providers the Control Center uses
    AudioOutput { id: speakers }
    DisplayBrightness { id: screenBrightness; window: root.Window.window }

    NowPlaying { id: nowPlaying }

    // Text shown instead of a level for track, output and workspace actions
    property string osdText: ""
    readonly property bool levelRole: osdRole === "brightness" || osdRole === "volume"
    property real pending: 0
    property string pendingAction: ""
    Timer { id: cooldown; interval: 280 }
    Process { id: workspaceStep }

    // One idle PowerShell process that prints 1 or 0 when fullscreen state changes
    property bool fullscreen: false
    Process {
        id: fullscreenWatch
        command: ["powershell", "-NoProfile", "-WindowStyle", "Hidden", "-Command",
            "$t=Add-Type -PassThru -Name Q -Namespace SB -MemberDefinition '[DllImport(\"shell32.dll\")]public static extern int SHQueryUserNotificationState(out int s);';" +
            "$up=(Get-CimInstance Win32_Process -Filter \"ProcessId=$PID\").ParentProcessId;$last=-1;" +
            "while(Get-Process -Id $up -EA 0){$s=0;[void]$t::SHQueryUserNotificationState([ref]$s);" +
            "$f=[int]($s -ge 2 -and $s -le 4);if($f -ne $last){[Console]::WriteLine($f);$last=$f};Start-Sleep -Milliseconds 1000}"]
        format: "lines"
        onReceived: line => root.fullscreen = String(line).trim() === "1"
    }
    readonly property bool watching: settings.enabled && settings.pauseFullscreen
    onWatchingChanged: if (watching && !fullscreenWatch.running) fullscreenWatch.run()
    Component.onCompleted: if (watching) fullscreenWatch.run()
    readonly property bool paused: settings.pauseFullscreen && fullscreen

    // State
    property string osdRole: ""      // "brightness" | "volume"
    property string osdCorner: "left"
    property real osdProgress: 0    // 0 hidden -> 1 shown, animated per motion rules

    readonly property int volumeLevel: speakers.available
        ? Math.max(0, Math.min(100, Math.round(speakers.volume)))
        : 0
    readonly property int brightnessLevel: screenBrightness.available
        ? Math.max(0, Math.min(100, Math.round(screenBrightness.brightness)))
        : 0
    readonly property int osdLevel: osdRole === "brightness" ? brightnessLevel : volumeLevel

    function volumeIcon(level: int, muted: bool): string {
        if (muted) return "volume_off"
        if (level <= 0) return "volume_off"
        if (level <= 33) return "volume_mute"
        if (level <= 66) return "volume_down"
        return "volume_up"
    }

    // Track, output and workspace actions move one step per wheel notch
    function stepOnce(action: string, delta: real, corner: string) {
        if (action !== pendingAction) {
            pendingAction = action
            pending = 0
        }
        pending += delta
        if (Math.abs(pending) < 120 || cooldown.running)
            return
        const next = pending < 0
        pending = 0
        cooldown.restart()

        if (action === "media") {
            if (!nowPlaying.available)
                return
            next ? nowPlaying.next() : nowPlaying.previous()
            osdText = next ? qsTr("Next track") : qsTr("Previous track")
        } else if (action === "device") {
            const list = Array.from(speakers.devices || [])
            if (list.length === 0)
                return
            const at = Math.max(0, list.findIndex(d => d.current))
            const device = list[(at + (next ? 1 : list.length - 1)) % list.length]
            speakers.setDevice(device.id)
            osdText = device.name
        } else if (action === "workspace") {
            if (workspaceStep.running)
                return
            const k = "komorebic cycle-workspace " + (next ? "next" : "previous")
            const g = "glazewm command focus --" + (next ? "next" : "prev") + "-workspace"
            workspaceStep.command = ["powershell", "-NoProfile", "-WindowStyle", "Hidden", "-Command",
                `if(Get-Process komorebi -EA 0){${k}}elseif(Get-Process glazewm -EA 0){${g}}`]
            workspaceStep.run()
            osdText = next ? qsTr("Next workspace") : qsTr("Previous workspace")
        }
        showOsd(action, corner)
    }

    function handle(action: string, deltaY: real, corner: string) {
        if (!settings.enabled || paused || action === "off" || deltaY === 0)
            return
        const dir = (deltaY > 0 ? 1 : -1) * (settings.invertWheel ? -1 : 1)
        if (action !== "brightness" && action !== "volume") {
            stepOnce(action, deltaY * (settings.invertWheel ? -1 : 1), corner)
            return
        }
        if (action === "brightness") {
            if (!screenBrightness.available)
                return
            screenBrightness.setBrightness(
                Math.max(0, Math.min(100, brightnessLevel + dir * settings.brightnessStep)))
            showOsd("brightness", corner)
        } else {
            if (!speakers.available)
                return
            speakers.setVolume(
                Math.max(0, Math.min(100, volumeLevel + dir * settings.volumeStep)))
            showOsd("volume", corner)
        }
    }

    function showOsd(role: string, corner: string) {
        osdRole = role
        osdCorner = corner
        if (!settings.showOsd)
            return
        hideAnim.stop()
        showAnim.restart()
        holdTimer.restart()
    }

    // One motion language: in 240ms OutCubic, out 180ms InCubic.
    // No "from" on the show — rapid scrolling resumes mid-flight.
    NumberAnimation {
        id: showAnim
        target: root
        property: "osdProgress"
        to: 1
        duration: ControlBus.ms(240)
        easing.type: Easing.OutCubic
    }

    NumberAnimation {
        id: hideAnim
        target: root
        property: "osdProgress"
        to: 0
        duration: ControlBus.ms(180)
        easing.type: Easing.InCubic
    }

    Timer {
        id: holdTimer
        interval: settings.osdHoldMs
        onTriggered: hideAnim.restart()
    }

    // The wheel zones
    component HotZone: Window {
        id: zone

        required property string role
        required property string action
        required property string shiftAction

        // DoesNotAcceptFocus: the strip must never become the active window,
        // so focus stays with whatever you were doing.
        flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.WindowDoesNotAcceptFocus
        color: "transparent"
        width: root.settings.cornerWidth
        height: root.settings.cornerHeight
        x: zone.role === "left"
            ? root.bar.Screen.virtualX
            : root.bar.Screen.virtualX + root.bar.Screen.width - zone.width
        y: root.bar.Screen.virtualY
        visible: root.settings.enabled && !root.paused && (zone.action !== "off" || zone.shiftAction !== "off")

        onVisibleChanged: if (visible) raise()

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            onWheel: (wheel) => root.handle(wheel.modifiers & Qt.ShiftModifier ? zone.shiftAction : zone.action,
                wheel.angleDelta.y || wheel.angleDelta.x, zone.role)
        }
    }

    HotZone { role: "left"; action: root.settings.leftAction; shiftAction: root.settings.leftShiftAction }
    HotZone { role: "right"; action: root.settings.rightAction; shiftAction: root.settings.rightShiftAction }

    // The confirming pill
    Window {
        id: osdWindow

        flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.WindowTransparentForInput
        color: "transparent"
        visible: root.osdProgress > 0.01
        width: root.settings.osdWidth
        height: root.settings.osdHeight
        // Beside the corner that was used: brightness pill leans left,
        // volume pill leans right
        x: root.osdCorner === "left"
            ? Math.round(root.bar.Screen.virtualX + root.settings.osdEdgeGap)
            : Math.round(root.bar.Screen.virtualX + root.bar.Screen.width - osdWindow.width - root.settings.osdEdgeGap)
        y: Math.round(root.bar.Screen.virtualY + root.bar.height + root.settings.osdBarGap)

        onVisibleChanged: if (visible) raise()

        Rectangle {
            id: pill

            anchors.centerIn: parent
            width: osdWindow.width
            height: osdWindow.height
            radius: height / 2
            // Scale and opacity change together from the same progress
            scale: 0.98 + 0.02 * root.osdProgress
            opacity: root.osdProgress

            color: root.settings.osdColor
            border.width: 1
            border.color: root.settings.osdBorderColor

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 15
                anchors.rightMargin: 17
                spacing: 10

                Text {
                    text: root.osdRole === "brightness"
                        ? "brightness_6"
                        : root.osdRole === "media" ? "skip_next"
                        : root.osdRole === "device" ? "speaker"
                        : root.osdRole === "workspace" ? "view_carousel"
                        : root.volumeIcon(root.volumeLevel, speakers.muted)
                    textFormat: Text.PlainText
                    color: root.settings.accentColor
                    font.family: root.settings.iconFont.family
                    font.weight: root.settings.iconFont.weight
                    font.variableAxes: root.settings.iconFont.variableAxes
                    font.pixelSize: 16
                }

                Text {
                    visible: !root.levelRole
                    Layout.fillWidth: true
                    text: root.osdText
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: root.settings.textColor
                    font.family: root.settings.labelFont.family
                    font.pixelSize: 12
                    font.weight: Font.Medium
                }

                // Slim level track, accent fill follows the level
                Item {
                    visible: root.levelRole
                    Layout.fillWidth: true
                    implicitHeight: 4

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        height: 4
                        radius: 2
                        color: Qt.alpha(root.settings.trackColor, 0.35)
                    }

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.round(parent.width * root.osdLevel / 100)
                        height: 4
                        radius: 2
                        color: root.settings.accentColor
                    }
                }

                SbRollingText {
                    visible: root.levelRole
                    Layout.preferredWidth: 34
                    text: root.osdLevel + "%"
                    alignRight: true
                    color: root.settings.textColor
                    font.family: root.settings.labelFont.family
                    font.pixelSize: 12
                    font.weight: Font.Medium
                }
            }
        }
    }
}
