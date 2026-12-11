pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../bus"

// Hot corners — thin wheel zones at the very top-left and top-right edges of
// the bar's screen. Each corner can independently adjust brightness, volume,
// or be disabled. Changes confirm with a small glass pill OSD beside the
// active corner, using the bar's motion language: 240ms
// OutCubic in, 180ms InCubic out, scale 0.98 -> 1 locked to opacity.
//
// The widget itself is zero-footprint on the bar (like Wallpapers with
// showInBar: false) — it only contributes the two zones and the OSD window.
Item {
    id: root

    required property BarBase bar
    readonly property Theme theme: bar.theme

    component Settings: QtObject {
        required property Theme theme

        // Master switch — set false and the zones disappear
        property bool enabled: ControlBus.hotCornersEnabled
        // Zone size in pixels. A slim strip AT the very top edge, in the corner:
        // 10 wide matches the islands' outer gutter, 12 tall stays above the
        // icons (they start ~10px in), so the zone never covers anything you
        // would click — and never eats a click meant for the bar or a popup.
        property int cornerWidth: ControlBus.hotCornersWidth
        property int cornerHeight: ControlBus.hotCornersHeight
        property string leftAction: ControlBus.hotCornersLeftAction
        property string rightAction: ControlBus.hotCornersRightAction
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

    // ── Live sources — the same providers the Control Center uses ──
    AudioOutput { id: speakers }
    DisplayBrightness { id: screenBrightness; window: root.Window.window }

    // ── State ──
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

    function handle(action: string, deltaY: real, corner: string) {
        if (!settings.enabled || action === "off")
            return
        const dir = (deltaY > 0 ? 1 : -1) * (settings.invertWheel ? -1 : 1)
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
        duration: 240
        easing.type: Easing.OutCubic
    }

    NumberAnimation {
        id: hideAnim
        target: root
        property: "osdProgress"
        to: 0
        duration: 180
        easing.type: Easing.InCubic
    }

    Timer {
        id: holdTimer
        interval: settings.osdHoldMs
        onTriggered: hideAnim.restart()
    }

    // ── The wheel zones ──────────────────────────────────────
    component HotZone: Window {
        id: zone

        required property string role
        required property string action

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
        visible: root.settings.enabled && zone.action !== "off"

        onVisibleChanged: if (visible) raise()

        MouseArea {
            anchors.fill: parent
            // Wheel-only: with acceptedButtons NoButton the strip never eats
            // a click — keep it in the empty corner so nothing clickable
            // sits underneath it anyway.
            acceptedButtons: Qt.NoButton
            onWheel: (wheel) => root.handle(zone.action, wheel.angleDelta.y, zone.role)
        }
    }

    HotZone { role: "left"; action: root.settings.leftAction }
    HotZone { role: "right"; action: root.settings.rightAction }

    // ── The confirming pill ───────────────────────────────────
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
                        : root.volumeIcon(root.volumeLevel, speakers.muted)
                    textFormat: Text.PlainText
                    color: root.settings.accentColor
                    font.family: root.settings.iconFont.family
                    font.weight: root.settings.iconFont.weight
                    font.variableAxes: root.settings.iconFont.variableAxes
                    font.pixelSize: 16
                }

                // Slim level track, accent fill follows the level
                Item {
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

                Text {
                    Layout.preferredWidth: 34
                    text: root.osdLevel + "%"
                    textFormat: Text.PlainText
                    horizontalAlignment: Text.AlignRight
                    color: root.settings.textColor
                    font.family: root.settings.labelFont.family
                    font.pixelSize: 12
                    font.weight: Font.Medium
                }
            }
        }
    }
}
