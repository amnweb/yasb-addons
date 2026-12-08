pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Shapes
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../../layouts"
import "../bus"

// ─────────────────────────────────────────────────────────────────────
// Minimal Quick Settings Control Center.
//
// A compact, high-contrast floating panel for Wi-Fi, Bluetooth, Volume,
// Brightness, Night Light, Theme, Microphone, Do Not Disturb and notifications.
// Network and Bluetooth device management remain in-panel custom pages.
// The panel uses the shared theme accent and stays above other windows.
// ─────────────────────────────────────────────────────────────────────
// ─────────────────────────────────────────────────────────────────────
Item {
    id: center

    component Icons: QtObject {
        property string wifi1
        property string wifi2
        property string wifi3
        property string wifiError
        property string ethernetError
        property string networkOffline
        property string settings
        property string power
        property string chevron
        property string back
        property string refresh
        property string lock
        property string check
        property string cancel
        property string wifi
        property string ethernet
        property string bluetooth
        property string dnd
        property string nightLight
        property string darkMode
        property string microphone
        property string microphoneOff
        property string brightness
        property string volumeMuted
        property string volume0
        property string volume1
        property string volume2
        property string volume3
        property string sourceSelector
        property string devices
        property string headphones
        property string speakers
        property string keyboard
        property string phone
        property string laptop
        property string monitor
        property string controller
        property string camera
        property string play
        property string pause
        property string skipNext
        property string restart
        property string notifications
        property string timer
        property string edit
        property string stopwatch
        property string flag
        property string trash
        property string mute
        property string chevronUp
        property string chevronDown
        property string browse
        property string up
        property string down
        property string plus
        property string minus
        property string image
        property string mouse
        property string tablet
        property string watch
        property string search
        property string visibility
        property string visibilityOff
        property string warning
        property string bluetoothDisabled
        property string bluetoothConnected
        property string palette
    }

    component Settings: QtObject {
        required property Theme theme
        required property color barSurfaceColor

        // Bar icon
        property string icon: "tune"
        property int iconSize: theme.bar.iconFont.pixelSize
        property color textColor: theme.colors.text
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes

        // Hotkey that opens the panel, such as "alt+shift+c"
        property string hotkey: "alt+shift+c"
        // "priority" or "alarms"
        property string dndMode: "priority"
        // Source picker button at the end of brightness and volume sliders
        property bool sourceSelector: true

        // Where the panel starts below the top of the screen — the top
        // bar's thickness plus a breath of air, so the sidebar covers
        // the full height of the screen below the bar
        // Start just below the 38px top bar with a small visual gap.
        property int sidebarTopClearance: 48
        // Tight, consistent inset around the compact panel.
        property int sidebarPadding: 8
        // A compact empty state; real notifications grow the list as needed.
        property int notificationsMinHeight: 56

        // Countdown timer — the offered chips, in minutes
        property var timerPresets: [5, 10, 15, 25, 45, 60]
        // Pomodoro defaults (read by PomodoroTimer singleton)
        property int focusMinutes: 25
        property int shortBreakMinutes: 5
        property int longBreakMinutes: 15
        property int sessionsBeforeLongBreak: 4

        // Daily controls + Focus & Time (Pomodoro, Timer, Stopwatch).
        property var layoutOrder: ["connectivity", "sliders", "toggles", "utilities", "notifications"]
        property var quickToggles: ["nightLight", "theme", "microphone", "dnd", "snip"]
        // Five compact controls fit in one clear icon row.
        property int toggleColumns: 5
        // Which sliders appear: brightness, volume
        property var sliders: ["volume", "brightness"]
        // The breath the scrolling stack keeps above the panel's bottom
        // edge, so nothing ever feels cut off by it
        property int scrollBottomMargin: 8
        // Keep the notification list compact; the main stack owns scrolling.
        property int notificationsMaxHeight: 168

        readonly property Icons icons: Icons {
            settings: "settings"
            power: "power_settings_new"
            chevron: "chevron_right"
            back: "arrow_back"
            refresh: "refresh"
            lock: "lock"
            check: "check"
            cancel: "close"
            wifi: "wifi"
            ethernet: "lan"
            bluetooth: "bluetooth"
            dnd: "do_not_disturb_on"
            nightLight: "nightlight"
            darkMode: "dark_mode"
            microphone: "mic"
            microphoneOff: "mic_off"
            brightness: "brightness_6"
            volumeMuted: "volume_off"
            volume0: "volume_off"
            volume1: "volume_mute"
            volume2: "volume_down"
            volume3: "volume_up"
            sourceSelector: "cast"
            devices: "devices"
            headphones: "headphones"
            speakers: "speaker"
            keyboard: "keyboard"
            phone: "smartphone"
            laptop: "laptop"
            monitor: "monitor"
            controller: "sports_esports"
            camera: "photo_camera"
            wifi1: "network_wifi_1_bar"
            wifi2: "network_wifi_2_bar"
            wifi3: "network_wifi_3_bar"
            wifiError: "signal_wifi_bad"
            ethernetError: "link_off"
            networkOffline: "wifi_off"
            play: "play_arrow"
            pause: "pause"
            skipNext: "skip_next"
            restart: "restart_alt"
            notifications: "notifications"
            timer: "timer"
            edit: "edit"
            stopwatch: "stopwatch"
            flag: "flag"
            trash: "delete"
            mute: "do_not_disturb_on"
            chevronUp: "keyboard_arrow_up"
            chevronDown: "keyboard_arrow_down"
            browse: "folder_open"
            up: "arrow_upward"
            down: "arrow_downward"
            plus: "add"
            minus: "remove"
            image: "image"
            mouse: "mouse"
            tablet: "tablet"
            watch: "watch"
            search: "search"
            visibility: "visibility"
            visibilityOff: "visibility_off"
            warning: "warning"
            bluetoothDisabled: "bluetooth_disabled"
            bluetoothConnected: "bluetooth_connected"
            palette: "palette"
        }

        // Narrow enough to leave the desktop visible, wide enough for readable labels.
        property int popupWidth: 350
        property color popupColor: barSurfaceColor
        property color popupBorderColor: theme.colors.border
        property color popupTextColor: theme.colors.text
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color popupTertiaryTextColor: theme.colors.textTertiary
        property color popupDividerColor: theme.colors.divider
        property color popupHoverColor: theme.colors.hover
        property color popupPressedColor: theme.colors.pressed
        property color popupCardColor: theme.colors.card
        property color popupCardBorderColor: theme.colors.cardBorder
        property color popupFooterColor: theme.colors.backgroundSecondary
        property color errorColor: theme.colors.critical
        property color successColor: theme.colors.success
        property real popupRadius: Math.max(14, theme.popup.radius)
        property real popupGap: theme.popup.gap
        property int popupOpenDuration: theme.popup.openDuration
        property int popupCloseDuration: theme.popup.closeDuration

        property color controlColor: theme.colors.control
        property color controlHoverColor: theme.colors.controlHover
        property color controlBorderColor: theme.colors.controlBorder
        property color accentColor: theme.colors.accent
        property color textOnAccentColor: theme.colors.textOnAccent

        property int tileRadius: 15
        property int cardRadius: 18
        property int pillRadius: 11

        // Quiet, high-contrast surfaces. Wallpaper accent is reserved for active states.
        property color mainCardColor: theme.colors.card
        property color mainRaisedColor: theme.colors.control
        property color mainBorderColor: theme.colors.cardBorder
        property color mainTrackColor: Qt.alpha(theme.colors.text, theme.dark ? 0.17 : 0.14)
        property color mainMutedColor: theme.colors.textSecondary

        // Typography hierarchy — one family everywhere, the theme's
        property font popupFont
        popupFont.family: theme.bar.font.family
        popupFont.weight: theme.bar.font.weight
        popupFont.letterSpacing: theme.bar.font.letterSpacing
        popupFont.pixelSize: 13
        property font popupSmallFont
        popupSmallFont.family: theme.bar.font.family
        popupSmallFont.weight: theme.bar.font.weight
        popupSmallFont.letterSpacing: theme.bar.font.letterSpacing
        popupSmallFont.pixelSize: 12
        property font popupMetaFont
        popupMetaFont.family: theme.bar.font.family
        popupMetaFont.weight: theme.bar.font.weight
        popupMetaFont.letterSpacing: theme.bar.font.letterSpacing
        popupMetaFont.pixelSize: 10
        property font popupTitleFont
        popupTitleFont.family: theme.bar.font.family
        popupTitleFont.letterSpacing: theme.bar.font.letterSpacing
        popupTitleFont.pixelSize: 15
        popupTitleFont.weight: Font.DemiBold
        property font popupCardTitleFont
        popupCardTitleFont.family: theme.bar.font.family
        popupCardTitleFont.letterSpacing: theme.bar.font.letterSpacing
        popupCardTitleFont.pixelSize: 13
        popupCardTitleFont.weight: Font.DemiBold
        property font popupBigFont
        popupBigFont.family: theme.bar.font.family
        popupBigFont.letterSpacing: theme.bar.font.letterSpacing
        popupBigFont.pixelSize: 26
        popupBigFont.weight: Font.DemiBold

        property font popupIconFont
        popupIconFont.family: theme.bar.iconFont.family
        popupIconFont.weight: theme.popup.iconFont.weight
        popupIconFont.variableAxes: theme.popup.iconFont.variableAxes

        // Power & source menus
        property int menuWidth: 168
        property color menuColor: theme.menu.background
        property color menuBorderColor: theme.menu.border
        property color menuTextColor: theme.colors.text
        property real menuRadius: Math.max(12, theme.menu.radius)
        property font menuFont: theme.menu.font
        property int menuOpenDuration: theme.menu.openDuration
    }

    component Glyph: Text {
        textFormat: Text.PlainText
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        color: center.settings.popupTextColor
        font.family: center.settings.popupIconFont.family
        font.weight: center.settings.popupIconFont.weight
        font.variableAxes: center.settings.popupIconFont.variableAxes
    }

    // Round profile thumbnails with the same holder + antialiased mask
    // structure used by media's CircularArtwork component.
    component CircularThumbnail: Item {
        id: thumbnail

        property url source
        readonly property bool ready: thumbnailImage.status === Image.Ready

        Item {
            anchors.fill: parent
            visible: thumbnailImage.status === Image.Ready
            layer.enabled: visible
            layer.smooth: true
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: thumbnailMask
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1.0
            }

            Image {
                id: thumbnailImage
                anchors.fill: parent
                source: thumbnail.source
                sourceSize: Qt.size(Math.max(1, width * 2), Math.max(1, height * 2))
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                smooth: true
            }
        }

        Rectangle {
            id: thumbnailMask
            anchors.fill: parent
            radius: Math.min(width, height) / 2
            color: "white"
            antialiasing: true
            visible: false
            layer.enabled: true
        }
    }

    component IconButton: Item {
        id: button

        property string glyph
        property int iconSize: 14
        property int boxSize: 30
        property int cornerRadius: center.settings.pillRadius
        property color iconColor: center.settings.popupTextColor
        property string tip
        property bool active: false

        signal clicked

        implicitWidth: boxSize
        implicitHeight: boxSize
        opacity: enabled ? 1 : 0.4
        scale: buttonArea.pressed ? 0.90 : 1
        Accessible.role: Accessible.Button
        Accessible.name: tip
        Accessible.onPressAction: button.clicked()

        Behavior on scale {
            NumberAnimation { duration: 110; easing.type: Easing.OutCubic }
        }

        Rectangle {
            anchors.fill: parent
            radius: button.cornerRadius
            color: button.active
                ? Qt.alpha(center.settings.accentColor, center.theme.dark ? 0.20 : 0.14)
                : buttonArea.pressed
                    ? center.settings.popupPressedColor
                    : buttonArea.containsMouse
                        ? center.settings.popupHoverColor
                        : "transparent"

            Behavior on color {
                ColorAnimation { duration: 150 }
            }
        }

        Glyph {
            anchors.centerIn: parent
            text: button.glyph
            color: button.active ? center.settings.accentColor : button.iconColor
            font.pixelSize: button.iconSize

            Behavior on color {
                ColorAnimation { duration: 150 }
            }
        }

        MouseArea {
            id: buttonArea

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: button.clicked()
        }
    }

    // A compact, rounded quick-action tile. The wallpaper accent fills its
    // active state; the icon automatically contrasts against that colour.
    component Toggle: Rectangle {
        id: tog

        property string glyph
        property bool on: false
        property string tip: ""

        signal toggled

        implicitWidth: 54
        implicitHeight: 44
        radius: 22
        color: tog.on
            ? center.settings.accentColor
            : togArea.containsMouse
                ? center.settings.controlHoverColor
                : center.settings.mainRaisedColor
        border.width: 1
        border.color: tog.on ? Qt.alpha(center.settings.accentColor, 0.72) : center.settings.mainBorderColor
        scale: togArea.pressed ? 0.94 : 1

        Accessible.role: Accessible.CheckBox
        Accessible.name: tog.tip
        Accessible.checked: tog.on
        Accessible.onPressAction: tog.toggled()

        Behavior on color { ColorAnimation { duration: 180 } }
        Behavior on border.color { ColorAnimation { duration: 180 } }
        Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

        Glyph {
            anchors.centerIn: parent
            text: tog.glyph
            color: tog.on ? center.settings.textOnAccentColor : center.settings.popupSecondaryTextColor
            font.pixelSize: 19
            Behavior on color { ColorAnimation { duration: 180 } }
        }

        MouseArea {
            id: togArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: tog.toggled()
        }
    }

    // A quiet layout section with consistent insets and an optional
    // heading. The reference design keeps the content airy rather than
    // enclosing every group in a separate opaque dashboard card.
    component SectionCard: Rectangle {
        id: sectionCard

        default property alias content: sectionColumn.data
        property string title: ""
        property alias headerContent: sectionHeaderRow.data

        Layout.fillWidth: true
        Layout.leftMargin: 12
        Layout.rightMargin: 12
        radius: center.settings.cardRadius
        color: "transparent"
        border.width: 0
        border.color: "transparent"
        implicitHeight: sectionColumn.implicitHeight + (sectionCard.title !== "" ? 58 : 12)

        Rectangle {
            x: 16
            y: 17
            width: 6
            height: 6
            radius: 3
            visible: sectionCard.title !== ""
            color: center.settings.accentColor
        }

        RowLayout {
            id: sectionHeaderRow
            visible: sectionCard.title !== ""
            x: 28
            y: 11
            width: sectionCard.width - 44
            spacing: 8

            Text {
                text: sectionCard.title
                textFormat: Text.PlainText
                color: center.settings.popupSecondaryTextColor
                font.family: center.settings.popupFont.family
                font.pixelSize: 12
                font.weight: Font.DemiBold
                font.letterSpacing: 0.3
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                height: 1
                color: center.settings.popupDividerColor
            }
        }

        ColumnLayout {
            id: sectionColumn
            x: 10
            y: sectionCard.title !== "" ? 47 : 6
            width: sectionCard.width - 20
            spacing: 12
        }
    }

    // A stadium chip — YASBElestia's small pill for presets and actions
    // Compact segmented control used for timer/stopwatch and presets.
    component Chip: Rectangle {
        id: chip

        property string text: ""
        property bool on: false
        property string tip: ""

        signal clicked

        implicitWidth: chipLabel.implicitWidth + 22
        implicitHeight: 30
        radius: 11
        color: chip.on
            ? Qt.alpha(center.settings.accentColor, center.theme.dark ? 0.20 : 0.12)
            : center.settings.mainRaisedColor
        border.width: 1
        border.color: chip.on ? Qt.alpha(center.settings.accentColor, 0.32) : center.settings.mainBorderColor
        scale: chipArea.pressed ? 0.96 : 1

        Behavior on color { ColorAnimation { duration: 160 } }
        Behavior on border.color { ColorAnimation { duration: 160 } }
        Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

        Text {
            id: chipLabel
            anchors.centerIn: parent
            text: chip.text
            textFormat: Text.PlainText
            color: chip.on ? center.settings.accentColor : center.settings.popupSecondaryTextColor
            font.family: center.settings.popupFont.family
            font.pixelSize: 11
            font.weight: chip.on ? Font.DemiBold : Font.Medium
            Behavior on color { ColorAnimation { duration: 160 } }
        }

        MouseArea {
            id: chipArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: chip.clicked()
        }
    }

    // A compact connectivity tile. The tile opens its in-panel device page;
    // the radio badge is a separate quick toggle, so both actions are easy to reach.
    // Connection card. The full card opens its in-panel device list;
    // the circular badge is the independent on/off control.
    component ConnectivityRow: Rectangle {
        id: connRow

        property string glyph
        property string title
        property string subtitle
        property string actionLabel
        property bool on: false
        property bool canQuickToggle: true

        signal opened
        signal quickToggled

        Layout.fillWidth: true
        Layout.preferredHeight: 62
        radius: 20
        color: connRow.on
            ? (connArea.pressed ? Qt.darker(center.settings.accentColor, 1.12) : center.settings.accentColor)
            : (connArea.pressed
                ? center.settings.popupPressedColor
                : connArea.containsMouse
                    ? center.settings.mainRaisedColor
                    : center.settings.mainCardColor)
        border.width: 1
        border.color: connRow.on ? Qt.alpha(center.settings.accentColor, 0.85) : center.settings.mainBorderColor
        scale: connArea.pressed ? 0.985 : 1

        Accessible.role: Accessible.Button
        Accessible.name: `${title}, ${on ? qsTr("On") : qsTr("Off")}, ${subtitle}`
        Accessible.onPressAction: connRow.opened()

        Behavior on color { ColorAnimation { duration: 160 } }
        Behavior on border.color { ColorAnimation { duration: 160 } }
        Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

        MouseArea {
            id: connArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: connRow.opened()
        }

        RowLayout {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 9

            Rectangle {
                id: connBadge
                Layout.preferredWidth: 36
                Layout.preferredHeight: 36
                radius: 18
                color: connRow.on
                    ? Qt.alpha(center.settings.textOnAccentColor, 0.18)
                    : center.settings.mainRaisedColor
                border.width: connRow.on ? 0 : 1
                border.color: connRow.on ? "transparent" : center.settings.mainBorderColor

                Glyph {
                    anchors.centerIn: parent
                    text: connRow.glyph
                    color: connRow.on ? center.settings.textOnAccentColor : center.settings.mainMutedColor
                    font.pixelSize: 18
                }

                MouseArea {
                    id: badgeArea
                    anchors.fill: parent
                    enabled: connRow.canQuickToggle
                    hoverEnabled: connRow.canQuickToggle
                    cursorShape: connRow.canQuickToggle ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: mouse => {
                        mouse.accepted = true
                        connRow.quickToggled()
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 5

                    Text {
                        Layout.fillWidth: true
                        text: connRow.title
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: connRow.on ? center.settings.textOnAccentColor : center.settings.popupTextColor
                        font.family: center.settings.popupFont.family
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: connRow.subtitle
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: connRow.on ? Qt.alpha(center.settings.textOnAccentColor, 0.82) : center.settings.popupSecondaryTextColor
                    font.family: center.settings.popupFont.family
                    font.pixelSize: 11
                }
            }
        }
    }

    component PillSwitch: Switch {
        id: sw

        implicitWidth: 38
        implicitHeight: 22
        padding: 0

        HoverHandler { cursorShape: Qt.PointingHandCursor }

        indicator: Rectangle {
            implicitWidth: 38
            implicitHeight: 22
            radius: 11
            color: sw.checked
                ? center.settings.accentColor
                : Qt.alpha(center.settings.popupTextColor, center.theme.dark ? 0.14 : 0.12)
            border.width: 1
            border.color: sw.checked ? center.settings.accentColor : center.settings.controlBorderColor

            Behavior on color {
                ColorAnimation { duration: 150 }
            }

            Rectangle {
                x: sw.checked ? parent.width - width - 3 : 3
                anchors.verticalCenter: parent.verticalCenter
                width: 16
                height: 16
                radius: 8
                color: sw.checked ? center.settings.textOnAccentColor : center.settings.popupTextColor

                Behavior on x {
                    NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                }
            }
        }
    }

    component Card: Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: 12
        Layout.rightMargin: 12
        radius: center.settings.cardRadius
        color: center.settings.popupCardColor
        border.width: 1
        border.color: center.settings.popupCardBorderColor
    }

    // Android-style thick capsule slider row: circular icon on the left,
    // tall pill slider on the right (taking majority width), and an optional
    // subtle device description + dropdown row underneath.
    component LevelRow: RowLayout {
        id: level

        property string glyph
        property string tip
        property string label: ""
        property string description: ""
        property int value: 0
        property bool active: true
        property bool dimmed: false
        property bool glyphButton: false
        property bool selectable: false
        property string selectorTip

        signal moved(int value)
        signal glyphClicked
        signal selectorClicked(Item button)

        Layout.fillWidth: true
        spacing: 10
        opacity: level.active ? 1 : 0.5

        Rectangle {
            Layout.preferredWidth: 38
            Layout.preferredHeight: 38
            Layout.alignment: Qt.AlignTop
            radius: 19
            color: level.glyphButton && !level.dimmed && level.active
                ? Qt.alpha(center.settings.accentColor, center.theme.dark ? 0.18 : 0.14)
                : center.settings.mainRaisedColor
            border.width: 1
            border.color: level.glyphButton && !level.dimmed && level.active
                ? Qt.alpha(center.settings.accentColor, 0.32)
                : center.settings.mainBorderColor

            IconButton {
                anchors.fill: parent
                visible: level.glyphButton
                enabled: level.active
                glyph: level.glyph
                iconSize: 18
                boxSize: 38
                cornerRadius: 19
                tip: level.tip
                iconColor: level.dimmed ? center.settings.popupTertiaryTextColor : center.settings.accentColor
                onClicked: level.glyphClicked()
            }

            Glyph {
                anchors.centerIn: parent
                visible: !level.glyphButton
                text: level.glyph
                color: level.dimmed ? center.settings.popupTertiaryTextColor : center.settings.accentColor
                font.pixelSize: 18
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            Item {
                id: track
                Layout.fillWidth: true
                Layout.preferredHeight: 38

                Rectangle {
                    id: trackBg
                    anchors.fill: parent
                    radius: 19
                    color: center.settings.mainTrackColor
                    border.width: 1
                    border.color: center.settings.mainBorderColor
                    clip: true

                    Rectangle {
                        id: trackFill
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        readonly property real clamped: Math.max(0, Math.min(100, level.value)) / 100
                        width: clamped <= 0 ? 0 : Math.min(parent.width, Math.max(parent.height * 0.55, parent.width * clamped))
                        radius: 19
                        color: level.dimmed ? center.settings.popupTertiaryTextColor : center.settings.accentColor

                        Behavior on width {
                            enabled: !trackArea.dragging
                            NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
                        }

                        // Subtle Android-style pill handle inside the right edge of the active fill
                        Rectangle {
                            anchors.right: parent.right
                            anchors.rightMargin: 6
                            anchors.verticalCenter: parent.verticalCenter
                            visible: parent.width >= 20
                            width: 4
                            height: 16
                            radius: 2
                            color: Qt.alpha(center.settings.textOnAccentColor, 0.85)
                        }
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        text: `${Math.max(0, Math.min(100, level.value))}%`
                        color: level.value >= 84 && !level.dimmed
                            ? center.settings.textOnAccentColor
                            : center.settings.popupSecondaryTextColor
                        font.family: center.settings.popupFont.family
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                    }
                }

                MouseArea {
                    id: trackArea
                    property bool dragging: false
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    enabled: level.active
                    onPressed: mouse => {
                        dragging = true
                        level.moved(Math.max(0, Math.min(100, Math.round(mouse.x / width * 100))))
                    }
                    onPositionChanged: mouse => {
                        if (dragging)
                            level.moved(Math.max(0, Math.min(100, Math.round(mouse.x / width * 100))))
                    }
                    onReleased: dragging = false
                    onWheel: wheel => {
                        wheel.accepted = true
                        level.moved(Math.max(0, Math.min(100, level.value + (wheel.angleDelta.y > 0 ? 2 : -2))))
                    }
                }
            }

            Rectangle {
                id: descRow
                visible: level.description !== "" || (level.selectable && center.settings.sourceSelector)
                Layout.fillWidth: true
                Layout.preferredHeight: 22
                radius: 11
                color: descArea.containsMouse && level.selectable && center.settings.sourceSelector && level.active
                    ? center.settings.popupHoverColor
                    : "transparent"

                Behavior on color { ColorAnimation { duration: 130 } }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 6
                    anchors.rightMargin: 6
                    spacing: 5

                    Glyph {
                        text: level.glyph
                        color: center.settings.popupTertiaryTextColor
                        font.pixelSize: 12
                    }

                    Text {
                        Layout.fillWidth: true
                        text: level.description !== "" ? level.description : level.selectorTip
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: center.settings.popupSecondaryTextColor
                        font.family: center.settings.popupFont.family
                        font.pixelSize: 11
                    }

                    Glyph {
                        visible: level.selectable && center.settings.sourceSelector
                        text: center.settings.icons.chevronDown
                        color: center.settings.popupSecondaryTextColor
                        font.pixelSize: 14
                    }
                }

                MouseArea {
                    id: descArea
                    anchors.fill: parent
                    enabled: level.selectable && center.settings.sourceSelector && level.active
                    hoverEnabled: true
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: level.selectorClicked(descRow)
                }
            }
        }
    }

    // Accent-filled horizontal slider used for volume and brightness.
    // Its tint follows Wallpapers' sampled dominant colour in real time.
    component SliderPill: Rectangle {
        id: pill

        property string glyph: ""
        property string label: ""
        property int value: 0
        property bool active: true
        property bool dimmed: false
        property bool glyphButton: false
        property bool selectable: false
        property string selectorTip: ""

        signal moved(int value)
        signal glyphClicked
        signal selectorClicked(Item button)

        Layout.fillWidth: true
        Layout.minimumHeight: 68
        Layout.preferredHeight: 68
        implicitHeight: 68
        radius: 18
        color: center.settings.accentColor
        border.width: 1
        border.color: Qt.alpha(center.settings.accentColor, 0.72)
        opacity: pill.active ? 1 : 0.48

        Behavior on color { ColorAnimation { duration: 320 } }
        Behavior on border.color { ColorAnimation { duration: 320 } }

        RowLayout {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 8

            Item {
                Layout.preferredWidth: 24
                Layout.preferredHeight: 28

                Glyph {
                    anchors.centerIn: parent
                    text: pill.glyph
                    color: center.settings.textOnAccentColor
                    font.pixelSize: 18
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: pill.glyphButton && pill.active
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: pill.glyphClicked()
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 3

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    Text {
                        Layout.fillWidth: true
                        text: pill.label
                        color: center.settings.textOnAccentColor
                        font.family: center.settings.popupFont.family
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }

                    Text {
                        text: `${Math.max(0, Math.min(100, pill.value))}%`
                        color: center.settings.textOnAccentColor
                        opacity: 0.88
                        font.family: center.settings.popupFont.family
                        font.pixelSize: 10
                        font.weight: Font.Bold
                    }
                }

                Item {
                    id: pillTrack
                    Layout.fillWidth: true
                    Layout.preferredHeight: 12

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        height: 5
                        radius: 3
                        color: Qt.alpha(center.settings.textOnAccentColor, 0.24)
                    }

                    Rectangle {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width * Math.max(0, Math.min(100, pill.value)) / 100
                        height: 5
                        radius: 3
                        color: center.settings.textOnAccentColor
                        opacity: pill.dimmed ? 0.45 : 0.95

                        Behavior on width {
                            enabled: !pillTrackArea.dragging
                            NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
                        }
                    }

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        x: Math.max(0, Math.min(parent.width - 10, parent.width * Math.max(0, Math.min(100, pill.value)) / 100 - 5))
                        width: 10
                        height: 10
                        radius: 5
                        color: center.settings.textOnAccentColor
                        border.width: 1
                        border.color: Qt.alpha(center.settings.textOnAccentColor, 0.3)
                    }

                    MouseArea {
                        id: pillTrackArea
                        property bool dragging: false
                        anchors.fill: parent
                        anchors.topMargin: -7
                        anchors.bottomMargin: -7
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        enabled: pill.active
                        onPressed: mouse => {
                            dragging = true
                            pill.moved(Math.max(0, Math.min(100, Math.round(mouse.x / width * 100))))
                        }
                        onPositionChanged: mouse => {
                            if (dragging)
                                pill.moved(Math.max(0, Math.min(100, Math.round(mouse.x / width * 100))))
                        }
                        onReleased: dragging = false
                        onWheel: wheel => {
                            wheel.accepted = true
                            pill.moved(Math.max(0, Math.min(100, pill.value + (wheel.angleDelta.y > 0 ? 2 : -2))))
                        }
                    }
                }
            }

            IconButton {
                id: pillSelector
                visible: pill.selectable && center.settings.sourceSelector
                glyph: center.settings.icons.sourceSelector
                iconSize: 12
                boxSize: 23
                cornerRadius: 11
                iconColor: center.settings.textOnAccentColor
                tip: pill.selectorTip
                onClicked: pill.selectorClicked(pillSelector)
            }
        }
    }

    component WidgetMenu: Menu {
        popupType: Popup.Item
        width: center.settings.menuWidth
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent
        enter: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: center.settings.menuOpenDuration; easing.type: Easing.OutCubic }
        }
        topInset: 0
        leftInset: 0
        rightInset: 0
        bottomInset: 0
        font: center.settings.menuFont
        palette.active.text: center.settings.menuTextColor
        palette.inactive.text: center.settings.menuTextColor

        background: Rectangle {
            implicitWidth: center.settings.menuWidth
            radius: center.settings.menuRadius
            color: center.settings.menuColor
            border.width: 1
            border.color: center.settings.menuBorderColor
        }
    }

    component SourceMenu: WidgetMenu {
        id: sourceMenu

        function fitWidth() {
            let widest = center.settings.menuWidth
            for (let index = 0; index < sourceMenu.count; ++index) {
                const item = sourceMenu.itemAt(index) as SourceItem
                if (item)
                    widest = Math.max(widest, item.implicitWidth + sourceMenu.leftPadding + sourceMenu.rightPadding)
            }
            sourceMenu.width = widest
        }

        onAboutToShow: {
            contentItem.Window.window?.raise()
            for (let index = 0; index < sourceMenu.count; ++index) {
                const item = sourceMenu.itemAt(index) as SourceItem
                if (item)
                    item.checked = item.current
            }
        }
    }

    component SourceItem: MenuItem {
        property bool current: false
        checkable: true
    }

    required property BarBase bar
    // This widget is hosted by the transparent edge bar. Use the exact shared
    // surface token painted by layouts/bar.qml, not edge.bar.color.
    readonly property color barSurfaceColor: theme.popup.background
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: center.theme
        barSurfaceColor: center.barSurfaceColor
    }

    readonly property string edge: bar.edge

    // The page the sidebar shows: the main stack, or one of the lists that
    // opened inside the panel
    property string page: "main"

    property string brightnessScreen: ""
    // Fed by the sliders section, which owns the per-display rows
    property bool otherScreenShown: false

    property int utilitiesPage: 0

    // ── RUNTIME CUSTOMIZATION ────────────────────────────────────
    // Everything the panel's own Customize page edits lives in `custom`
    // and is persisted in this addon's data folder (FileStore, via
    // ControlBus) — the
    // panel's own settings window, no Windows Settings, no config.yaml
    // rewrite. "" / -1 / null mean "not customized": the Settings defaults
    // (config.yaml) carry on underneath.
    readonly property string customStorePath: ControlBus.dataFile("controlcenter-custom.json")

    QtObject {
        id: custom

        property var layoutOrder: null
        property var quickToggles: null
        property int toggleColumns: -1
        property var sliders: null
    }

    readonly property bool effRoundButtons: true
    // Whitelist the minimal surface so stale custom.json values cannot
    // restore the removed profile, timer, or decorative sections.
    readonly property var effLayoutOrder: {
        const allowed = ["connectivity", "toggles", "sliders", "utilities", "notifications"]
        const source = custom.layoutOrder !== null ? custom.layoutOrder : settings.layoutOrder
        const visible = source.filter(name => allowed.indexOf(name) !== -1)
        return visible.length > 0 ? visible : allowed
    }
        readonly property var effQuickToggles: {
        const allowed = ["nightLight", "theme", "microphone", "dnd", "snip"]
        const source = custom.quickToggles !== null ? custom.quickToggles : settings.quickToggles
        const visible = allowed.filter(name => source.indexOf(name) !== -1)
        return visible.length > 0 ? visible : allowed
    }
    readonly property int effToggleColumns: 5
    readonly property var effSliders: {
        const allowed = ["volume", "brightness"]
        const source = custom.sliders !== null ? custom.sliders : settings.sliders
        const visible = allowed.filter(name => source.indexOf(name) !== -1)
        return visible.length > 0 ? visible : allowed
    }

    // Saves a breath after the last change, so a burst of edits writes once
    Timer {
        id: customSaver

        interval: 400
        onTriggered: center.saveCustom()
    }

    function scheduleSave() {
        customSaver.restart()
    }

    function saveCustom() {
        if (center.customStorePath === "")
            return
        try {
            FileStore.write(center.customStorePath, JSON.stringify({
                layoutOrder: custom.layoutOrder,
                quickToggles: custom.quickToggles,
                toggleColumns: custom.toggleColumns,
                sliders: custom.sliders
            }))
        } catch (e) {
            console.warn("ControlCenter: could not save controlcenter-custom.json:", e)
        }
    }

    function loadCustom() {
        if (center.customStorePath === "")
            return
        try {
            let text = FileStore.read(center.customStorePath)
            if (!text || String(text).trim().length === 0) {
                // First run in the data folder: carry over pre-1.1
                // customizations from the shared %LOCALAPPDATA%\YASB folder.
                const legacyPath = ControlBus.legacyFile("controlcenter-custom.json")
                if (legacyPath !== "") {
                    const legacy = FileStore.read(legacyPath)
                    if (legacy && String(legacy).trim().length > 0) {
                        text = legacy
                        FileStore.write(center.customStorePath, String(legacy))
                    }
                }
            }
            if (!text)
                return
            const data = JSON.parse(String(text))
            if (Array.isArray(data.layoutOrder) && data.layoutOrder.length > 0)
                custom.layoutOrder = data.layoutOrder
            if (Array.isArray(data.quickToggles) && data.quickToggles.length > 0)
                custom.quickToggles = data.quickToggles
            if (typeof data.toggleColumns === "number" && data.toggleColumns > 0)
                custom.toggleColumns = data.toggleColumns
            if (Array.isArray(data.sliders) && data.sliders.length > 0)
                custom.sliders = data.sliders
        } catch (e) {
            console.warn("ControlCenter: could not read controlcenter-custom.json:", e)
        }
    }

    function resetCustom() {
        custom.layoutOrder = null
        custom.quickToggles = null
        custom.toggleColumns = -1
        custom.sliders = null
        saveCustom()
    }

    // Every known section in its current order, the omitted ones at the
    // end with their switches off — the Customize page's section list
    readonly property var customizeSections: {
        const known = ["connectivity", "toggles", "sliders", "utilities", "notifications"]
        const order = center.effLayoutOrder
        const present = known.filter(name => order.indexOf(name) !== -1)
            .sort((a, b) => order.indexOf(a) - order.indexOf(b))
        const omitted = known.filter(name => order.indexOf(name) === -1)
        return present.concat(omitted).map(name => ({
            name: name,
            on: order.indexOf(name) !== -1
        }))
    }

    function sectionLabel(name: string): string {
        switch (name) {
        case "connectivity":
            return qsTr("Wi-Fi & Bluetooth")
        case "sliders":
            return qsTr("Sound & brightness")
        case "utilities":
            return qsTr("Focus & time")
        case "toggles":
            return qsTr("Quick controls")
        case "notifications":
            return qsTr("Notifications")
        default:
            return name
        }
    }

    function setSectionVisible(name: string, visible: bool) {
        const order = center.effLayoutOrder.slice()
        const at = order.indexOf(name)
        if (visible && at === -1)
            order.push(name)
        else if (!visible && at !== -1)
            order.splice(at, 1)
        else
            return
        custom.layoutOrder = order
        scheduleSave()
    }

    function moveSection(name: string, delta: int) {
        const order = center.effLayoutOrder.slice()
        const at = order.indexOf(name)
        const to = at + delta
        if (at === -1 || to < 0 || to >= order.length)
            return
        order.splice(to, 0, order.splice(at, 1)[0])
        custom.layoutOrder = order
        scheduleSave()
    }

    function toggleInList(list: var, name: string, on: bool): var {
        const out = list.slice()
        const at = out.indexOf(name)
        if (on && at === -1)
            out.push(name)
        else if (!on && at !== -1)
            out.splice(at, 1)
        return out
    }

    function swText(ms: real): string {
        const total = Math.floor(ms)
        const cc = Math.floor((total % 1000) / 10)
        const secs = Math.floor(total / 1000)
        const mins = Math.floor(secs / 60)
        const s = secs % 60
        return `${mins}:${s < 10 ? "0" : ""}${s}.${cc < 10 ? "0" : ""}${cc}`
    }

    property bool nightLightOn: false
    property string wifiPasswordSsid: ""
    property string wifiFilter: ""
    property string btFilter: ""

    // A compact floating surface sized for a 1280×800 desktop. On smaller
    // screens it gives up height gracefully and the main page scrolls.
    readonly property real panelHeight: Math.min(660, Math.max(500,
        bar.height - settings.sidebarTopClearance - 2 * settings.sidebarPadding))

    readonly property string nightLightReadScript:
        "$p='HKCU:\\Software\\Microsoft\\Windows\\CurrentVersion\\CloudStore\\Store\\DefaultAccount\\Current\\default$windows.data.bluelightreduction.bluelightreductionstate\\windows.data.bluelightreduction.bluelightreductionstate';" +
        "if(Test-Path $p){$d=(Get-ItemProperty -Path $p -Name Data -ErrorAction SilentlyContinue).Data;" +
        "if($d -and $d.Length -gt 18 -and $d[18] -eq 0x15){'1'}else{'0'}}else{'0'}"

    readonly property string nightLightToggleScript:
        "$p='HKCU:\\Software\\Microsoft\\Windows\\CurrentVersion\\CloudStore\\Store\\DefaultAccount\\Current\\default$windows.data.bluelightreduction.bluelightreductionstate\\windows.data.bluelightreduction.bluelightreductionstate';" +
        "if(Test-Path $p){$d=[byte[]](Get-ItemProperty -Path $p -Name Data -ErrorAction SilentlyContinue).Data;" +
        "if($d -and $d.Length -gt 24){" +
        "for($i=10;$i -lt 15;$i++){if($d[$i] -ne 0xff){$d[$i]++;break}}" +
        "if($d[18] -eq 0x15){$d[18]=0x13;$n=New-Object byte[] ($d.Length-2);[Array]::Copy($d,0,$n,0,23);[Array]::Copy($d,25,$n,23,$d.Length-25);Set-ItemProperty -Path $p -Name Data -Value $n -Type Binary;'0'}" +
        "elseif($d[18] -eq 0x13){$d[18]=0x15;$n=New-Object byte[] ($d.Length+2);[Array]::Copy($d,0,$n,0,23);$n[23]=0x10;$n[24]=0x00;[Array]::Copy($d,23,$n,25,$d.Length-23);Set-ItemProperty -Path $p -Name Data -Value $n -Type Binary;'1'}" +
        "else{'fallback'}}else{'fallback'}}else{'fallback'}"

    function toggleNightLight() {
        if (nightLightToggler.running)
            return
        nightLightOn = !nightLightOn
        nightLightToggler.run()
    }

    function volumeIcon(level: int, muted: bool): string {
        const icons = settings.icons
        return muted ? icons.volumeMuted : level === 0 ? icons.volume0 : level < 34 ? icons.volume1
            : level < 67 ? icons.volume2 : icons.volume3
    }

    function batteryIcon(percent: int, charging: bool): string {
        return String.fromCodePoint((charging ? 0xEBAB : 0xEBA0) + Math.round(Math.max(0, Math.min(100, percent)) / 10))
    }

    readonly property bool effectiveWifiOn: ControlBus.wifiPendingState !== -1
        ? (ControlBus.wifiPendingState === 1)
        : wifi.enabled
    readonly property bool effectiveBtOn: ControlBus.btPendingState !== -1
        ? (ControlBus.btPendingState === 1)
        : bluetooth.radioOn

    function toggleWifiRadio() {
        const next = !effectiveWifiOn
        ControlBus.setWifiPending(next)
        wifi.setEnabled(next)
    }

    function toggleBtRadio() {
        const next = !effectiveBtOn
        ControlBus.setBtPending(next)
        bluetooth.setRadio(next)
    }

    readonly property var notifGroups: {
        const list = notifCenter.notifications || []
        const byApp = {}
        const order = []
        for (let i = 0; i < list.length; i++) {
            const n = list[i]
            if (!n)
                continue
            const appId = n.appId || n.appName || "system"
            if (!byApp[appId]) {
                byApp[appId] = {
                    appId: appId,
                    appName: n.appName || appId,
                    icon: n.icon || n.logo || "",
                    items: []
                }
                order.push(byApp[appId])
            }
            byApp[appId].items.push(n)
        }
        return order
    }

    function ago(timeVal: var): string {
        if (!timeVal)
            return ""
        const ms = (timeVal instanceof Date) ? timeVal.getTime()
            : (typeof timeVal === "number") ? (timeVal < 1e12 ? timeVal * 1000 : timeVal)
            : Date.parse(String(timeVal))
        if (isNaN(ms) || ms <= 0)
            return ""
        const diffSec = Math.max(0, Math.floor((Date.now() - ms) / 1000))
        if (diffSec < 60)
            return qsTr("now")
        const diffMin = Math.floor(diffSec / 60)
        if (diffMin < 60)
            return qsTr("%1m").arg(diffMin)
        const diffHr = Math.floor(diffMin / 60)
        if (diffHr < 24)
            return qsTr("%1h").arg(diffHr)
        return qsTr("%1d").arg(Math.floor(diffHr / 24))
    }

    function syncBusTimer() {
        if (PomodoroTimer.running || PomodoroTimer.started) {
            ControlBus.activeTimerKind = "pomodoro"
            ControlBus.activeTimerText = clockText(PomodoroTimer.secondsLeft)
            ControlBus.activeTimerRunning = PomodoroTimer.running
        } else if (countdown.running || countdown.paused || countdown.done) {
            ControlBus.activeTimerKind = "timer"
            ControlBus.activeTimerText = countdown.done ? qsTr("Done") : clockText(countdown.secondsLeft)
            ControlBus.activeTimerRunning = countdown.running
        } else if (stopwatch.running || stopwatch.shown > 0) {
            ControlBus.activeTimerKind = "stopwatch"
            ControlBus.activeTimerText = clockText(Math.floor(stopwatch.shown / 1000))
            ControlBus.activeTimerRunning = stopwatch.running
        } else {
            ControlBus.activeTimerKind = ""
            ControlBus.activeTimerText = ""
            ControlBus.activeTimerRunning = false
        }
    }

    QtObject {
        id: countdown
        property int minutes: 5
        property int totalSeconds: minutes * 60
        property int secondsLeft: minutes * 60
        property bool running: false
        property bool paused: false
        property bool done: false
        property real endsAt: 0
        readonly property real progress: totalSeconds > 0 ? Math.max(0, Math.min(1, 1 - secondsLeft / totalSeconds)) : 0

        function setMinutes(m: int) {
            const clamped = Math.max(1, Math.min(180, m))
            running = false
            paused = false
            done = false
            minutes = clamped
            totalSeconds = clamped * 60
            secondsLeft = totalSeconds
            center.syncBusTimer()
        }

        function adjustMinutes(delta: int) {
            setMinutes(Math.max(1, Math.min(180, Math.round(secondsLeft / 60) + delta)))
        }

        function start() {
            if (done || secondsLeft <= 0) {
                totalSeconds = minutes * 60
                secondsLeft = totalSeconds
            }
            done = false
            paused = false
            endsAt = Date.now() + secondsLeft * 1000
            running = true
            center.syncBusTimer()
        }

        function pause() {
            running = false
            paused = true
            secondsLeft = Math.max(0, Math.ceil((endsAt - Date.now()) / 1000))
            center.syncBusTimer()
        }

        function toggle() {
            if (running) pause()
            else start()
        }

        function reset() {
            running = false
            paused = false
            done = false
            totalSeconds = minutes * 60
            secondsLeft = totalSeconds
            center.syncBusTimer()
        }
    }

    Process {
        id: toastNotifier
    }

    function sendToast(title: string, body: string) {
        const esc = s => String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/'/g, "''")
        const t = esc(title)
        const b = esc(body)
        const ps = `[Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime] | Out-Null;` +
            `[Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom.XmlDocument, ContentType = WindowsRuntime] | Out-Null;` +
            `$x = New-Object Windows.Data.Xml.Dom.XmlDocument;` +
            `$x.LoadXml('<toast><visual><binding template="ToastText02"><text id="1">${t}</text><text id="2">${b}</text></binding></visual></toast>');` +
            `$n = [Windows.UI.Notifications.ToastNotification]::new($x);` +
            `[Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier('YASB').Show($n)`
        toastNotifier.command = ["powershell", "-NoProfile", "-WindowStyle", "Hidden", "-Command", ps]
        toastNotifier.run()
    }

    Timer {
        interval: 250
        repeat: true
        running: countdown.running
        onTriggered: {
            const left = Math.max(0, Math.ceil((countdown.endsAt - Date.now()) / 1000))
            countdown.secondsLeft = left
            if (left <= 0) {
                countdown.running = false
                countdown.paused = false
                countdown.done = true
                center.sendToast(qsTr("Timer finished"), qsTr("Your %1-minute timer is complete.").arg(countdown.minutes))
            }
            center.syncBusTimer()
        }
    }

    QtObject {
        id: stopwatch
        property bool running: false
        property real elapsed: 0
        property real shown: 0
        property real startedAt: 0
        property var laps: []

        function toggle() {
            if (running) {
                elapsed += Date.now() - startedAt
                shown = elapsed
                running = false
            } else {
                startedAt = Date.now()
                running = true
            }
            center.syncBusTimer()
        }

        function lap() {
            if (!running) return
            const cur = elapsed + (Date.now() - startedAt)
            const prevTotal = laps.length > 0 ? laps[0].total : 0
            const nextLaps = laps.slice()
            nextLaps.unshift({ num: nextLaps.length + 1, split: cur - prevTotal, total: cur })
            laps = nextLaps
        }

        function reset() {
            running = false
            elapsed = 0
            shown = 0
            laps = []
            center.syncBusTimer()
        }
    }

    Timer {
        interval: 100
        repeat: true
        running: stopwatch.running
        onTriggered: {
            stopwatch.shown = stopwatch.elapsed + (Date.now() - stopwatch.startedAt)
            center.syncBusTimer()
        }
    }

    Connections {
        target: PomodoroTimer
        function onNowChanged() { center.syncBusTimer() }
        function onRunningChanged() { center.syncBusTimer() }
        function onPhaseChanged() { center.syncBusTimer() }
        function onEnded(phase: string, next: string) {
            const title = phase === "focus" ? qsTr("Focus session complete") : qsTr("Break complete")
            const body = next === "long" ? qsTr("Time for a long break.")
                : next === "short" ? qsTr("Time for a short break.")
                : qsTr("Time to focus.")
            center.sendToast(title, body)
        }
    }

    function barNetworkIcon(): string {
        const icons = settings.icons
        if (ControlBus.wifiPendingState === 0)
            return icons.networkOffline
        const primary = network.primary
        if (primary.kind === "ethernet")
            return primary.connectivity === "internet" ? icons.ethernet : icons.ethernetError
        if (primary.kind === "wifi") {
            if (primary.connectivity !== "internet")
                return icons.wifiError
            return primary.signal >= 70 ? icons.wifi
                : primary.signal >= 40 ? icons.wifi3
                : primary.signal >= 15 ? icons.wifi2 : icons.wifi1
        }
        if (primary.kind !== "none")
            return primary.connectivity === "internet" ? icons.ethernet : icons.ethernetError
        if (ControlBus.wifiPendingState === 1)
            return icons.wifi
        return icons.networkOffline
    }

    function wifiSubtitle(): string {
        if (!wifi.available)
            return qsTr("Unavailable")
        if (!effectiveWifiOn)
            return qsTr("Wi-Fi is off")
        if (ControlBus.wifiPendingState === 1)
            return qsTr("Wi-Fi is on")
        const primary = network.primary
        if (primary.kind === "wifi")
            return primary.ssid !== "" ? primary.ssid : qsTr("Connected")
        return qsTr("Not connected")
    }

    function bluetoothSubtitle(): string {
        if (!effectiveBtOn)
            return qsTr("Bluetooth is off")
        if (ControlBus.btPendingState === 1)
            return bluetooth.connected.length > 0 ? bluetooth.connected[0] : qsTr("No devices connected")
        return bluetooth.connected.length > 0 ? bluetooth.connected[0] : qsTr("No devices connected")
    }

    function selectedBrightness(): int {
        if (center.brightnessScreen === "")
            return screenBrightness.brightness
        const display = screenBrightness.displays.find(item => item.subtitle === center.brightnessScreen)
        return display ? display.brightness : screenBrightness.brightness
    }

    function bluetoothKindIcon(kind: string): string {
        const icons = settings.icons
        switch (kind) {
        case "headphones":
        case "headset":
            return icons.headphones
        case "speaker":
            return icons.speakers
        case "keyboard":
            return icons.keyboard
        case "mouse":
            return icons.mouse
        case "phone":
            return icons.phone
        case "tablet":
            return icons.tablet
        case "watch":
            return icons.watch
        case "laptop":
            return icons.laptop
        case "computer":
            return icons.monitor
        case "controller":
            return icons.controller
        case "camera":
            return icons.camera
        default:
            return icons.devices
        }
    }

    function bluetoothKindLabel(kind: string): string {
        switch (kind) {
        case "headphones":
            return qsTr("Headphones")
        case "headset":
            return qsTr("Headset")
        case "speaker":
            return qsTr("Speaker")
        case "keyboard":
            return qsTr("Keyboard")
        case "mouse":
            return qsTr("Mouse")
        case "phone":
            return qsTr("Phone")
        case "tablet":
            return qsTr("Tablet")
        case "watch":
            return qsTr("Watch")
        case "laptop":
            return qsTr("Laptop")
        case "computer":
            return qsTr("Computer")
        case "controller":
            return qsTr("Controller")
        case "camera":
            return qsTr("Camera")
        default:
            return qsTr("Bluetooth device")
        }
    }

    function wifiSignalLabel(quality: int): string {
        if (quality >= 75)
            return qsTr("Excellent")
        if (quality >= 50)
            return qsTr("Good")
        if (quality >= 25)
            return qsTr("Fair")
        return qsTr("Weak")
    }

    function wifiErrorText(code: string): string {
        switch (code) {
        case "accessDenied":
            return qsTr("Location access is needed to scan Wi-Fi.")
        case "accessRevoked":
            return qsTr("Access to Wi-Fi was revoked by Windows.")
        case "invalidCredential":
            return qsTr("Incorrect network password. Please try again.")
        case "radioDenied":
            return qsTr("Windows blocked changing Wi-Fi power.")
        case "scanFailed":
            return qsTr("Could not scan for nearby networks.")
        case "connectFailed":
            return qsTr("Could not connect to this network.")
        case "timeout":
            return qsTr("Connection timed out.")
        case "networkNotAvailable":
            return qsTr("Network is no longer in range.")
        case "unsupportedAuthenticationProtocol":
            return qsTr("This network's security type is not supported.")
        default:
            return code !== "" ? qsTr("Wi-Fi action failed (%1).").arg(code) : ""
        }
    }

    function uptimeText(seconds: int): string {
        const days = Math.floor(seconds / 86400)
        const hours = Math.floor(seconds % 86400 / 3600)
        const minutes = Math.floor(seconds % 3600 / 60)
        if (days > 0)
            return qsTr("Up %1d %2h").arg(days).arg(hours)
        return hours > 0 ? qsTr("Up %1h %2m").arg(hours).arg(minutes) : qsTr("Up %1m").arg(minutes)
    }

    function clockText(seconds: int): string {
        return `${Math.floor(seconds / 60)}:${String(seconds % 60).padStart(2, "0")}`
    }

    function openUrl(url: string) {
        page = "main"
        drawer.close()
        Qt.openUrlExternally(url)
    }

    function toggleMenu(menu: Menu, button: Item) {
        if (menu.visible) {
            menu.close()
            return
        }
        (menu as SourceMenu)?.fitWidth()
        const targetWidth = menu.width > 0 ? menu.width : center.settings.menuWidth
        menu.popup(button, button.width - targetWidth, button.height + 4)
    }

    function toggleDrawer() {
        drawer.toggle()
    }

    // A card's list opens inside the panel as its own page — no separate
    // popup window, no dark scrim around it. Pinning the panel keeps the
    // keyboard for the Wi-Fi password field.
    function showPage(p: string) {
        if (page === p)
            return
        drawer.open(true)
        page = p
        if (p !== "wifi") {
            wifiPasswordSsid = ""
            wifiFilter = ""
        }
        if (p !== "bt")
            btFilter = ""
    }

    // The whole edge opens the panel; nothing is drawn there. The trigger zone
    // starts below the top bar's thickness so the corner wheel zones keep working.
    implicitWidth: bar.width
    implicitHeight: bar.height

    // How far down the screen the strip's trigger zone starts
    property int hoverTopMargin: settings.sidebarTopClearance

    Component.onCompleted: {
        loadCustom()
        PomodoroTimer.attach(center)
        syncBusTimer()
        ControlBus.registerTheme(center.theme)
        if (ControlBus.matugenPalette)
            ControlBus.applyAppearanceToTheme(center.theme)
        if (ControlBus.isFirstLaunch && !ControlBus.onboardingOpen)
            Qt.callLater(() => onboardingWin.openWizard())
    }

    Connections {
        target: ControlBus
        function onMatugenPaletteChanged() {
            if (ControlBus.matugenPalette)
                ControlBus.applyMatugenToTheme(center.theme, ControlBus.matugenPalette)
        }
        function onTimerToggleRequested() {
            if (PomodoroTimer.running || PomodoroTimer.started)
                PomodoroTimer.toggle()
            else if (countdown.running || countdown.paused || countdown.done)
                countdown.toggle()
            else if (stopwatch.running || stopwatch.shown > 0)
                stopwatch.toggle()
        }
    }

    Connections {
        target: center.theme
        function onDarkChanged() {
            if (ControlBus.matugenPalette)
                ControlBus.applyMatugenToTheme(center.theme, ControlBus.matugenPalette)
        }
    }
    Component.onDestruction: {
        drawer.hide()
        PomodoroTimer.detach(center)
    }

    // ── THE SERVICES ─────────────────────────────────────────────
    NetworkConnections { id: network }
    WifiNetworks {
        id: wifi
        watching: drawer.shown
        onEnabledChanged: ControlBus.clearWifiPendingIfMatched(enabled)
        onConnectingChanged: {
            if (!connecting && error === "")
                center.wifiPasswordSsid = ""
        }
    }
    BluetoothMonitor {
        id: bluetooth
        watching: drawer.shown
        onRadioOnChanged: ControlBus.clearBtPendingIfMatched(radioOn)
    }
    DoNotDisturb { id: dnd }
    AudioInput { id: microphone }
    AudioOutput { id: speakers }
    DisplayBrightness { id: screenBrightness; window: center.Window.window }

    readonly property string currentSpeakerName: {
        if (!speakers.available)
            return qsTr("No output device")
        const list = speakers.devices || []
        for (let i = 0; i < list.length; ++i) {
            if (list[i] && list[i].current)
                return list[i].name || qsTr("Speakers")
        }
        return qsTr("Speakers")
    }

    readonly property string currentBrightnessName: {
        if (center.brightnessScreen !== "")
            return center.brightnessScreen
        const list = screenBrightness.displays || []
        if (list.length > 0 && list[0] && list[0].subtitle)
            return list[0].subtitle
        return qsTr("Display")
    }
    BatteryMonitor { id: battery }
    PowerSession { id: session }
    WindowsTheme { id: winTheme }
    NotificationCenter { id: notifCenter }

    // Night light — read and toggled straight in Windows' CloudStore
    // registry, with the Settings page as the fallback
    Process {
        id: nightLightReader
        command: ["powershell", "-NoProfile", "-WindowStyle", "Hidden", "-Command", center.nightLightReadScript]
        onFinished: {
            const out = String(output).trim()
            if (out === "1" || out === "0")
                center.nightLightOn = (out === "1")
        }
    }

    Process {
        id: nightLightToggler
        command: ["powershell", "-NoProfile", "-WindowStyle", "Hidden", "-Command", center.nightLightToggleScript]
        onFinished: {
            const out = String(output).trim()
            if (out === "1" || out === "0")
                center.nightLightOn = (out === "1")
            else
                center.openUrl("ms-settings:nightlight")
        }
        onFailed: center.openUrl("ms-settings:nightlight")
    }

    Hotkey {
        keys: center.settings.hotkey
        onActivated: center.toggleDrawer()
    }

    // The top bar's control-center pill and anything else on another bar reach
    // the panel through the shared ControlBus singleton
    Connections {
        target: ControlBus

        function onToggleRequested(screen: string) {
            if (screen === "" || center.Screen.name === "" || screen === center.Screen.name)
                center.toggleDrawer()
        }
        function onOpenRequested(screen: string) {
            if (screen === "" || center.Screen.name === "" || screen === center.Screen.name)
                drawer.open(false)
        }
        function onReleaseRequested(screen: string) {
            if (screen === "" || center.Screen.name === "" || screen === center.Screen.name)
                drawer.release()
        }
    }

    // Keep the bus and the cleanup in step with the drawer
    Connections {
        target: drawer

        function onShownChanged() {
            ControlBus.ccOpen = drawer.shown
            if (drawer.shown) {
                session.refresh()
                nightLightReader.run()
                if (!countdown.running && !countdown.done)
                    countdown.reset()
            } else {
                speakerMenu.close()
                screenMenu.close()
                powerMenu.close()
                page = "main"
                center.wifiPasswordSsid = ""
                center.wifiFilter = ""
                center.btFilter = ""
            }
        }
    }

    // The strip is the trigger, like YASBElestia's edge bar: resting the pointer
    // anywhere on it grows the panel out of the edge; a click pins it open
    Item {
        anchors.left: parent.left
        anchors.right: parent.right
        y: center.hoverTopMargin
        height: Math.max(0, parent.height - center.hoverTopMargin)

        // Hover opens the panel without taking the keyboard; it stays while the
        // pointer rests on the strip (drawer.keepOpen) or on the panel itself
        HoverHandler {
            id: zoneHover
            onHoveredChanged: if (hovered) drawer.open(false)
        }

        // A click pins the panel for typing; a click while pinned closes it
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: center.toggleDrawer()
        }
    }

    OnboardingWindow {
        id: onboardingWin
        theme: center.theme
    }

    SettingsWindow {
        id: settingsWin
        theme: center.theme
    }

    Connections {
        target: ControlBus
        function onOpenOnboardingRequested() {
            if (!ControlBus.onboardingOpen)
                onboardingWin.openWizard()
        }
        function onOpenSettingsRequested(page) {
            settingsWin.openPage(page)
        }
    }

    // The panel: grown out of the screen's right edge by the shared YasbIslandDrawer,
    // with the overshoot curve, the sliding contents and the soft shadow. It
    // stretches the screen's full height below the top bar.
    YasbIslandDrawer {
        id: drawer

        bar: center.bar
        edge: "right"
        align: "start"
        endMargin: center.settings.sidebarTopClearance
        padding: center.settings.sidebarPadding
        fillet: 12
        // Same semi-transparent surface as the top bar and hover cards.
        panelColor: center.settings.popupColor
        panelBorderColor: center.theme.colors.border
        stayVisibleOnFocusLoss: false
        keepOpen: zoneHover.hovered || speakerMenu.visible || screenMenu.visible || powerMenu.visible

        Item {
            id: surface

            implicitWidth: center.settings.popupWidth
            implicitHeight: center.panelHeight
            palette.active.accent: center.settings.accentColor
            palette.inactive.accent: center.settings.accentColor

            // ── THE PAGES ─────────────────────────────────────────
            // The panel's content cross-fades and slides between the main
            // stack and the Wi-Fi, Bluetooth and Customize pages, which
            // open inside the panel instead of a popup of their own.
            Item {
                id: pageHost

                anchors.fill: parent

                // ── MAIN PAGE ──────────────────────────────────────
                Item {
                    id: mainPage
                    z: 1

                    // No anchors: x slides the page while it cross-fades
                    width: pageHost.width
                    height: pageHost.height
                    clip: true
                    visible: opacity > 0.01
                    opacity: center.page === "main" ? 1 : 0
                    x: center.page === "main" ? 0 : -18

                    Behavior on opacity {
                        NumberAnimation { duration: center.settings.popupOpenDuration; easing.type: Easing.OutCubic }
                    }
                    Behavior on x {
                        NumberAnimation { duration: center.settings.popupOpenDuration; easing.type: Easing.OutCubic }
                    }

                    // ── THE SCROLLING STACK ─────────────────────
                    // The sections stack in the order the settings ask
                    // for (settings.layoutOrder); when they outgrow the
                    // panel's height the whole stack scrolls, always
                    // keeping a breath of air above the bottom edge.
                    Flickable {
                        id: mainScroll

                        anchors.fill: parent
                        clip: true
                        contentWidth: width
                        contentHeight: mainColumn.implicitHeight + center.settings.scrollBottomMargin
                        boundsBehavior: Flickable.StopAtBounds

                        ScrollBar.vertical: ScrollBar {
                            policy: ScrollBar.AsNeeded
                        }

                        ColumnLayout {
                            id: mainColumn

                            width: mainScroll.width
                            spacing: 9

                            // Minimal top action row: title + Settings + Power
                            RowLayout {
                                Layout.fillWidth: true
                                Layout.leftMargin: 4
                                Layout.rightMargin: 4
                                spacing: 6

                                Text {
                                    Layout.fillWidth: true
                                    text: qsTr("Quick Settings")
                                    textFormat: Text.PlainText
                                    color: center.settings.popupTextColor
                                    font: center.settings.popupCardTitleFont
                                }

                                IconButton {
                                    glyph: center.settings.icons.settings
                                    iconSize: 15
                                    boxSize: 28
                                    cornerRadius: 14
                                    tip: qsTr("Settings")
                                    onClicked: {
                                        drawer.close()
                                        ControlBus.openSettings("general")
                                    }
                                }

                                IconButton {
                                    id: headerPower
                                    glyph: center.settings.icons.power
                                    iconSize: 15
                                    boxSize: 28
                                    cornerRadius: 14
                                    tip: qsTr("Power")
                                    onClicked: center.toggleMenu(powerMenu, headerPower)
                                }
                            }

                            // The panel is intentionally limited to daily-use controls.
                            Repeater {
                                model: center.effLayoutOrder

                                delegate: ColumnLayout {
                                    id: sectionDelegate
                                    required property string modelData
                                    required property int index
                                    Layout.fillWidth: true
                                    spacing: 6

                                    // Plain divider between control groups
                                    Rectangle {
                                        visible: sectionDelegate.index > 0 && sectionDelegate.modelData !== "notifications"
                                        Layout.fillWidth: true
                                        Layout.leftMargin: 22
                                        Layout.rightMargin: 22
                                        Layout.topMargin: 2
                                        Layout.bottomMargin: 2
                                        Layout.preferredHeight: 1
                                        color: center.settings.popupDividerColor
                                    }

                                    // Centered "Notifications" divider above notifications
                                    Item {
                                        visible: sectionDelegate.modelData === "notifications"
                                        Layout.fillWidth: true
                                        Layout.leftMargin: 22
                                        Layout.rightMargin: 22
                                        Layout.topMargin: 2
                                        Layout.bottomMargin: 2
                                        Layout.preferredHeight: 28

                                        Rectangle {
                                            anchors.left: parent.left
                                            anchors.right: notifDividerLabel.left
                                            anchors.rightMargin: 10
                                            anchors.verticalCenter: parent.verticalCenter
                                            height: 1
                                            color: center.settings.popupDividerColor
                                        }

                                        Text {
                                            id: notifDividerLabel
                                            anchors.centerIn: parent
                                            text: qsTr("Notifications")
                                            textFormat: Text.PlainText
                                            color: center.settings.popupSecondaryTextColor
                                            font.family: center.settings.popupFont.family
                                            font.pixelSize: 11
                                            font.weight: Font.DemiBold
                                            font.letterSpacing: 0.3
                                        }

                                        Rectangle {
                                            anchors.left: notifDividerLabel.right
                                            anchors.leftMargin: 10
                                            anchors.right: clearAllNotifsBtn.visible ? clearAllNotifsBtn.left : parent.right
                                            anchors.rightMargin: clearAllNotifsBtn.visible ? 10 : 0
                                            anchors.verticalCenter: parent.verticalCenter
                                            height: 1
                                            color: center.settings.popupDividerColor
                                        }

                                        IconButton {
                                            id: clearAllNotifsBtn
                                            anchors.right: parent.right
                                            anchors.verticalCenter: parent.verticalCenter
                                            z: 1
                                            width: boxSize
                                            height: boxSize
                                            visible: notifCenter.notifications.length > 0
                                            glyph: center.settings.icons.trash
                                            iconSize: 15
                                            boxSize: 26
                                            cornerRadius: 13
                                            tip: qsTr("Clear all notifications")
                                            onClicked: notifCenter.clearAll()
                                        }
                                    }

                                    Loader {
                                        id: sectionLoader
                                        Layout.fillWidth: true

                                        sourceComponent: sectionDelegate.modelData === "connectivity" ? connectivitySection
                                            : sectionDelegate.modelData === "sliders" ? slidersSection
                                            : sectionDelegate.modelData === "utilities" ? utilitiesSection
                                            : sectionDelegate.modelData === "toggles" ? togglesSection
                                            : sectionDelegate.modelData === "notifications" ? notificationsSection
                                            : null
                                    }
                                }
                            }

                            // No profile/date/battery rail: the panel ends with notifications.
                        }
                    }

                    // ── CONNECTIONS — paired radio cards ──────────
                    Component {
                        id: connectivitySection

                        SectionCard {

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                ConnectivityRow {
                                    Layout.fillWidth: true
                                    Layout.preferredWidth: 1
                                    glyph: center.barNetworkIcon()
                                    title: qsTr("Wi-Fi")
                                    subtitle: center.wifiSubtitle()
                                    actionLabel: qsTr("Manage networks")
                                    on: center.effectiveWifiOn
                                    canQuickToggle: wifi.available
                                    onOpened: center.showPage("wifi")
                                    onQuickToggled: center.toggleWifiRadio()
                                }

                                ConnectivityRow {
                                    Layout.fillWidth: true
                                    Layout.preferredWidth: 1
                                    glyph: center.settings.icons.bluetooth
                                    title: qsTr("Bluetooth")
                                    subtitle: center.bluetoothSubtitle()
                                    actionLabel: qsTr("Manage devices")
                                    on: center.effectiveBtOn
                                    canQuickToggle: true
                                    onOpened: center.showPage("bt")
                                    onQuickToggled: center.toggleBtRadio()
                                }
                            }
                        }
                    }

                    // ── QUICK TOGGLES — YASBElestia's morphing toggles ─
                    Component {
                        id: togglesSection

                        SectionCard {

                            GridLayout {
                                Layout.fillWidth: true
                                columns: center.effToggleColumns
                                columnSpacing: 10
                                rowSpacing: 12

                                Repeater {
                                    model: center.effQuickToggles

                                    delegate: Column {
                                        id: toggleCell

                                        required property string modelData

                                        readonly property bool on: modelData === "dnd" ? dnd.active
                                            : modelData === "nightLight" ? center.nightLightOn
                                            : modelData === "microphone" ? (microphone.available && !microphone.muted)
                                            : modelData === "theme" ? winTheme.dark
                                            : false
                                        readonly property string glyph: modelData === "microphone" && !on
                                            ? center.settings.icons.microphoneOff
                                            : modelData === "dnd" ? center.settings.icons.dnd
                                            : modelData === "nightLight" ? center.settings.icons.nightLight
                                            : modelData === "microphone" ? center.settings.icons.microphone
                                            : modelData === "theme" ? center.settings.icons.palette
                                            : modelData === "snip" ? "screenshot_region"
                                            : ""
                                        readonly property string label: modelData === "dnd" ? qsTr("DND")
                                            : modelData === "nightLight" ? qsTr("Night Light")
                                            : modelData === "microphone" ? qsTr("Mic")
                                            : modelData === "theme" ? qsTr("Theme")
                                            : modelData === "snip" ? qsTr("Snip")
                                            : modelData

                                        Layout.fillWidth: true
                                        Layout.preferredWidth: 1
                                        Layout.minimumWidth: 0

                                        Toggle {
                                            width: parent.width
                                            implicitHeight: 40
                                            glyph: toggleCell.glyph
                                            on: toggleCell.on
                                            tip: toggleCell.label

                                            onToggled: {
                                                if (toggleCell.modelData === "dnd")
                                                    dnd.toggle(center.settings.dndMode)
                                                else if (toggleCell.modelData === "nightLight")
                                                    center.toggleNightLight()
                                                else if (toggleCell.modelData === "microphone")
                                                    microphone.toggleMute()
                                                else if (toggleCell.modelData === "theme")
                                                    winTheme.toggle()
                                                else if (toggleCell.modelData === "snip")
                                                    center.openUrl("ms-screenclip:")
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // ── SOUND & DISPLAY — paired wallpaper-accent sliders ──
                    Component {
                        id: slidersSection

                        SectionCard {
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 10

                                LevelRow {
                                    glyph: center.volumeIcon(speakers.volume, speakers.muted)
                                    tip: qsTr("Mute or unmute volume")
                                    label: qsTr("Volume")
                                    description: center.currentSpeakerName
                                    value: speakers.volume
                                    active: speakers.available
                                    dimmed: speakers.muted
                                    glyphButton: true
                                    selectable: speakers.available
                                    selectorTip: qsTr("Choose output device")
                                    onMoved: value => speakers.setVolume(value)
                                    onGlyphClicked: speakers.toggleMute()
                                    onSelectorClicked: button => center.toggleMenu(speakerMenu, button)
                                }

                                LevelRow {
                                    glyph: center.settings.icons.brightness
                                    tip: qsTr("Brightness")
                                    label: qsTr("Brightness")
                                    description: screenBrightness.displays.length > 1 ? center.currentBrightnessName : ""
                                    value: center.selectedBrightness()
                                    active: screenBrightness.available
                                    onMoved: value => {
                                        if (center.brightnessScreen === "") {
                                            screenBrightness.setBrightness(value)
                                        } else {
                                            const display = screenBrightness.displays.find(item => item.subtitle === center.brightnessScreen)
                                            if (display)
                                                screenBrightness.setDisplayBrightness(display.monitor, value)
                                        }
                                    }
                                    selectable: screenBrightness.displays.length > 1
                                    selectorTip: qsTr("Choose display")
                                    onSelectorClicked: button => center.toggleMenu(screenMenu, button)
                                }
                            }
                        }
                    }

                    // ── FOCUS & TIME — Pomodoro, Timer, Stopwatch ─────
                    Component {
                        id: utilitiesSection

                        SectionCard {

                            // 3-tab segmented pill switcher
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 32
                                radius: 11
                                color: center.settings.mainRaisedColor
                                border.width: 1
                                border.color: center.settings.mainBorderColor

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.margins: 3
                                    spacing: 3

                                    Repeater {
                                        model: [
                                            { name: qsTr("Pomodoro"), page: 0 },
                                            { name: qsTr("Timer"), page: 1 },
                                            { name: qsTr("Stopwatch"), page: 2 }
                                        ]

                                        delegate: Rectangle {
                                            id: tabPill
                                            required property var modelData
                                            readonly property bool active: center.utilitiesPage === modelData.page

                                            Layout.fillWidth: true
                                            Layout.preferredWidth: 1
                                            Layout.fillHeight: true
                                            radius: 8
                                            color: active ? center.settings.accentColor
                                                : tabArea.containsMouse ? center.settings.popupHoverColor : "transparent"

                                            Behavior on color { ColorAnimation { duration: 150 } }

                                            Text {
                                                anchors.centerIn: parent
                                                text: tabPill.modelData.name
                                                textFormat: Text.PlainText
                                                color: tabPill.active ? center.settings.textOnAccentColor : center.settings.popupSecondaryTextColor
                                                font.family: center.settings.popupFont.family
                                                font.pixelSize: 11
                                                font.weight: tabPill.active ? Font.DemiBold : Font.Medium
                                            }

                                            MouseArea {
                                                id: tabArea
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    center.utilitiesPage = tabPill.modelData.page
                                                    utilsPager.setCurrentIndex(center.utilitiesPage)
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            SwipeView {
                                id: utilsPager

                                Layout.fillWidth: true
                                Layout.preferredHeight: 112
                                currentIndex: center.utilitiesPage
                                interactive: false
                                clip: true

                                // ── 0: Pomodoro (Caelestia circular ring) ──
                                Item {
                                    id: pomodoroPage

                                    RowLayout {
                                        anchors.fill: parent
                                        spacing: 12

                                        // Circular progress ring
                                        Item {
                                            Layout.preferredWidth: 72
                                            Layout.preferredHeight: 72
                                            Layout.alignment: Qt.AlignVCenter

                                            Shape {
                                                anchors.fill: parent
                                                preferredRendererType: Shape.CurveRenderer
                                                smooth: true

                                                ShapePath {
                                                    fillColor: "transparent"
                                                    strokeColor: center.settings.mainTrackColor
                                                    strokeWidth: 5
                                                    capStyle: ShapePath.RoundCap

                                                    PathAngleArc {
                                                        centerX: 36
                                                        centerY: 36
                                                        radiusX: 30
                                                        radiusY: 30
                                                        startAngle: -90
                                                        sweepAngle: 360
                                                    }
                                                }

                                                ShapePath {
                                                    fillColor: "transparent"
                                                    strokeColor: center.settings.accentColor
                                                    strokeWidth: 5
                                                    capStyle: ShapePath.RoundCap

                                                    PathAngleArc {
                                                        centerX: 36
                                                        centerY: 36
                                                        radiusX: 30
                                                        radiusY: 30
                                                        startAngle: -90
                                                        sweepAngle: Math.max(0.5, 360 * Math.max(0, Math.min(1, PomodoroTimer.progress)))
                                                    }
                                                }
                                            }

                                            // Tip dot on the arc
                                            Rectangle {
                                                readonly property real ang: (-90 + 360 * Math.max(0, Math.min(1, PomodoroTimer.progress))) * Math.PI / 180
                                                x: 36 + 30 * Math.cos(ang) - 3.5
                                                y: 36 + 30 * Math.sin(ang) - 3.5
                                                width: 7
                                                height: 7
                                                radius: 3.5
                                                color: center.settings.popupTextColor
                                            }

                                            Text {
                                                anchors.centerIn: parent
                                                text: center.clockText(PomodoroTimer.secondsLeft)
                                                color: PomodoroTimer.running ? center.settings.popupTextColor : center.settings.popupSecondaryTextColor
                                                font.family: center.settings.popupFont.family
                                                font.pixelSize: 14
                                                font.weight: Font.DemiBold
                                            }
                                        }

                                        // Phase & session details
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            Layout.alignment: Qt.AlignVCenter
                                            spacing: 2

                                            Text {
                                                text: PomodoroTimer.phase === "focus" ? qsTr("Focus")
                                                    : PomodoroTimer.phase === "short" ? qsTr("Short break")
                                                    : qsTr("Long break")
                                                color: center.settings.popupTextColor
                                                font.family: center.settings.popupFont.family
                                                font.pixelSize: 13
                                                font.weight: Font.DemiBold
                                            }

                                            Text {
                                                text: qsTr("Session %1 of %2").arg(PomodoroTimer.cycle + 1).arg(center.settings.sessionsBeforeLongBreak)
                                                color: center.settings.popupSecondaryTextColor
                                                font.family: center.settings.popupFont.family
                                                font.pixelSize: 11
                                            }

                                            Text {
                                                text: qsTr("Today: %1 · %2 min").arg(PomodoroTimer.sessionsToday).arg(Math.round(PomodoroTimer.focusSecondsToday / 60))
                                                color: center.settings.popupTertiaryTextColor
                                                font.family: center.settings.popupFont.family
                                                font.pixelSize: 11
                                            }
                                        }

                                        // Rounded-square Play/Pause + Skip/Reset controls
                                        Row {
                                            Layout.alignment: Qt.AlignVCenter
                                            spacing: 6

                                            IconButton {
                                                glyph: PomodoroTimer.running ? center.settings.icons.pause : center.settings.icons.play
                                                iconSize: 18
                                                boxSize: 36
                                                cornerRadius: 12
                                                active: PomodoroTimer.running
                                                tip: PomodoroTimer.running ? qsTr("Pause") : qsTr("Start")
                                                onClicked: PomodoroTimer.toggle()
                                            }

                                            IconButton {
                                                glyph: center.settings.icons.skipNext
                                                iconSize: 17
                                                boxSize: 36
                                                cornerRadius: 12
                                                tip: qsTr("Skip phase")
                                                onClicked: PomodoroTimer.skip()
                                            }

                                            IconButton {
                                                glyph: center.settings.icons.restart
                                                iconSize: 16
                                                boxSize: 36
                                                cornerRadius: 12
                                                tip: qsTr("Reset")
                                                onClicked: PomodoroTimer.reset()
                                            }
                                        }
                                    }
                                }

                                // ── 1: Countdown Timer ──
                                Item {
                                    id: timerPage

                                    ColumnLayout {
                                        anchors.fill: parent
                                        spacing: 7

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 8

                                            IconButton {
                                                glyph: center.settings.icons.minus
                                                iconSize: 15
                                                boxSize: 28
                                                cornerRadius: 10
                                                enabled: !countdown.running
                                                tip: qsTr("-1 min")
                                                onClicked: countdown.adjustMinutes(-1)
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                horizontalAlignment: Text.AlignHCenter
                                                text: countdown.done ? qsTr("Done!") : center.clockText(countdown.secondsLeft)
                                                color: countdown.done ? center.settings.accentColor : countdown.running ? center.settings.popupTextColor : center.settings.popupSecondaryTextColor
                                                font.family: center.settings.popupFont.family
                                                font.pixelSize: 26
                                                font.weight: Font.DemiBold
                                            }

                                            IconButton {
                                                glyph: center.settings.icons.plus
                                                iconSize: 15
                                                boxSize: 28
                                                cornerRadius: 10
                                                enabled: !countdown.running
                                                tip: qsTr("+1 min")
                                                onClicked: countdown.adjustMinutes(1)
                                            }
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 4

                                            Repeater {
                                                model: center.settings.timerPresets

                                                delegate: Chip {
                                                    id: presetChip
                                                    required property int modelData
                                                    Layout.fillWidth: true
                                                    Layout.preferredWidth: 1
                                                    Layout.preferredHeight: 24
                                                    text: qsTr("%1m").arg(presetChip.modelData)
                                                    on: countdown.minutes === presetChip.modelData && !countdown.running && !countdown.done
                                                    onClicked: countdown.setMinutes(presetChip.modelData)
                                                }
                                            }
                                        }

                                        Rectangle {
                                            Layout.fillWidth: true
                                            Layout.preferredHeight: 4
                                            radius: 2
                                            color: center.settings.mainTrackColor

                                            Rectangle {
                                                width: parent.width * countdown.progress
                                                height: parent.height
                                                radius: 2
                                                color: center.settings.accentColor
                                                Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                                            }
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 8

                                            Rectangle {
                                                Layout.fillWidth: true
                                                Layout.preferredHeight: 32
                                                radius: 11
                                                color: center.settings.accentColor
                                                scale: timerPlayArea.pressed ? 0.97 : 1

                                                Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

                                                Row {
                                                    anchors.centerIn: parent
                                                    spacing: 6

                                                    Glyph {
                                                        anchors.verticalCenter: parent.verticalCenter
                                                        text: countdown.running ? center.settings.icons.pause : center.settings.icons.play
                                                        color: center.settings.textOnAccentColor
                                                        font.pixelSize: 16
                                                    }

                                                    Text {
                                                        anchors.verticalCenter: parent.verticalCenter
                                                        text: countdown.running ? qsTr("Pause") : (countdown.paused ? qsTr("Resume") : qsTr("Start Timer"))
                                                        color: center.settings.textOnAccentColor
                                                        font.family: center.settings.popupFont.family
                                                        font.pixelSize: 12
                                                        font.weight: Font.DemiBold
                                                    }
                                                }

                                                MouseArea {
                                                    id: timerPlayArea
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: countdown.toggle()
                                                }
                                            }

                                            IconButton {
                                                glyph: center.settings.icons.restart
                                                iconSize: 16
                                                boxSize: 32
                                                cornerRadius: 11
                                                tip: qsTr("Reset")
                                                onClicked: countdown.reset()
                                            }
                                        }
                                    }
                                }

                                // ── 2: Stopwatch ──
                                Item {
                                    id: stopwatchPage

                                    ColumnLayout {
                                        anchors.fill: parent
                                        spacing: 7

                                        Text {
                                            Layout.fillWidth: true
                                            horizontalAlignment: Text.AlignHCenter
                                            text: center.swText(stopwatch.shown)
                                            color: stopwatch.running ? center.settings.popupTextColor : center.settings.popupSecondaryTextColor
                                            font.family: center.settings.popupFont.family
                                            font.pixelSize: 26
                                            font.weight: Font.DemiBold
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 8

                                            Rectangle {
                                                Layout.fillWidth: true
                                                Layout.preferredHeight: 32
                                                radius: 11
                                                color: center.settings.accentColor
                                                scale: swPlayArea.pressed ? 0.97 : 1

                                                Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

                                                Row {
                                                    anchors.centerIn: parent
                                                    spacing: 6

                                                    Glyph {
                                                        anchors.verticalCenter: parent.verticalCenter
                                                        text: stopwatch.running ? center.settings.icons.pause : center.settings.icons.play
                                                        color: center.settings.textOnAccentColor
                                                        font.pixelSize: 16
                                                    }

                                                    Text {
                                                        anchors.verticalCenter: parent.verticalCenter
                                                        text: stopwatch.running ? qsTr("Stop") : (stopwatch.shown > 0 ? qsTr("Resume") : qsTr("Start"))
                                                        color: center.settings.textOnAccentColor
                                                        font.family: center.settings.popupFont.family
                                                        font.pixelSize: 12
                                                        font.weight: Font.DemiBold
                                                    }
                                                }

                                                MouseArea {
                                                    id: swPlayArea
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: stopwatch.toggle()
                                                }
                                            }

                                            IconButton {
                                                glyph: center.settings.icons.flag
                                                iconSize: 15
                                                boxSize: 32
                                                cornerRadius: 11
                                                tip: qsTr("Lap")
                                                enabled: stopwatch.running
                                                onClicked: stopwatch.lap()
                                            }

                                            IconButton {
                                                glyph: center.settings.icons.restart
                                                iconSize: 16
                                                boxSize: 32
                                                cornerRadius: 11
                                                tip: qsTr("Reset")
                                                enabled: stopwatch.shown > 0 || stopwatch.running
                                                onClicked: stopwatch.reset()
                                            }
                                        }

                                        // The laps — newest first
                                        Flickable {
                                            Layout.fillWidth: true
                                            Layout.fillHeight: true
                                            clip: true
                                            contentWidth: width
                                            contentHeight: lapsColumn.implicitHeight
                                            boundsBehavior: Flickable.StopAtBounds
                                            visible: stopwatch.laps.length > 0

                                            ColumnLayout {
                                                id: lapsColumn
                                                width: parent ? parent.width : 0
                                                spacing: 3

                                                Repeater {
                                                    model: stopwatch.laps

                                                    delegate: RowLayout {
                                                        required property var modelData
                                                        required property int index

                                                        width: parent.width
                                                        spacing: 8

                                                        Text {
                                                            text: qsTr("Lap %1").arg(modelData.num)
                                                            color: center.settings.popupSecondaryTextColor
                                                            font: center.settings.popupMetaFont
                                                        }

                                                        Item {
                                                            Layout.fillWidth: true
                                                            Layout.preferredHeight: 1
                                                        }

                                                        Text {
                                                            text: `+${center.swText(modelData.split)}`
                                                            color: center.settings.popupSecondaryTextColor
                                                            font: center.settings.popupMetaFont
                                                        }

                                                        Text {
                                                            Layout.preferredWidth: 72
                                                            horizontalAlignment: Text.AlignRight
                                                            text: center.swText(modelData.total)
                                                            color: center.settings.popupTextColor
                                                            font: center.settings.popupMetaFont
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

                    // ── NOTIFICATIONS — the centre, grouped by app ────
                    Component {
                        id: notificationsSection

                        SectionCard {
                            // The quiet empty state
                            Item {
                                Layout.fillWidth: true
                                Layout.preferredHeight: center.settings.notificationsMinHeight
                                visible: center.notifGroups.length === 0

                                Column {
                                    anchors.centerIn: parent
                                    spacing: 8

                                    Glyph {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: center.settings.icons.notifications
                                        color: center.settings.popupTertiaryTextColor
                                        font.pixelSize: 24
                                    }

                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: qsTr("You're all caught up")
                                        color: center.settings.popupSecondaryTextColor
                                        font: center.settings.popupSmallFont
                                    }
                                }
                            }

                            // The groups, newest app first; the card
                            // grows to its content up to the max, then
                            // scrolls its own
                            Flickable {
                                id: notifScroll

                                Layout.fillWidth: true
                                Layout.preferredHeight: center.notifGroups.length === 0 ? 0
                                    : Math.min(notifGroupsColumn.implicitHeight, center.settings.notificationsMaxHeight)
                                interactive: notifGroupsColumn.implicitHeight > center.settings.notificationsMaxHeight
                                clip: true
                                contentWidth: width
                                contentHeight: notifGroupsColumn.implicitHeight
                                boundsBehavior: Flickable.StopAtBounds

                                ScrollBar.vertical: ScrollBar {
                                    policy: ScrollBar.AsNeeded
                                }

                                ColumnLayout {
                                    id: notifGroupsColumn

                                    width: notifScroll.width
                                    spacing: 8

                                    Repeater {
                                        model: center.notifGroups

                                        delegate: Rectangle {
                                            id: appGroup

                                            required property var modelData

                                            Layout.fillWidth: true
                                            implicitHeight: groupColumn.implicitHeight + 16
                                            radius: 18
                                            color: center.settings.controlColor

                                            ColumnLayout {
                                                id: groupColumn

                                                anchors.left: parent.left
                                                anchors.right: parent.right
                                                anchors.top: parent.top
                                                anchors.leftMargin: 10
                                                anchors.rightMargin: 10
                                                anchors.topMargin: 8
                                                spacing: 4

                                                RowLayout {
                                                    Layout.fillWidth: true
                                                    spacing: 8

                                                    Image {
                                                        Layout.preferredWidth: 16
                                                        Layout.preferredHeight: 16
                                                        visible: appGroup.modelData.icon !== undefined && appGroup.modelData.icon !== ""
                                                        source: appGroup.modelData.icon || ""
                                                        sourceSize: Qt.size(32, 32)
                                                        fillMode: Image.PreserveAspectFit
                                                        asynchronous: true
                                                    }

                                                    Text {
                                                        Layout.fillWidth: true
                                                        text: appGroup.modelData.appName
                                                        textFormat: Text.PlainText
                                                        elide: Text.ElideRight
                                                        color: center.settings.popupTextColor
                                                        font: center.settings.popupSmallFont
                                                    }

                                                    IconButton {
                                                        glyph: center.settings.icons.cancel
                                                        iconSize: 11
                                                        boxSize: 22
                                                        tip: qsTr("Dismiss all from %1").arg(appGroup.modelData.appName)
                                                        onClicked: notifCenter.clearApp(appGroup.modelData.appId)
                                                    }
                                                }

                                                Repeater {
                                                    model: appGroup.modelData.items

                                                    delegate: Rectangle {
                                                        id: notifItem

                                                        required property var modelData

                                                        Layout.fillWidth: true
                                                        implicitHeight: notifRow.implicitHeight + 12
                                                        radius: 10
                                                        color: notifHover.hovered ? center.settings.popupHoverColor : "transparent"

                                                        Behavior on color {
                                                            ColorAnimation { duration: 150 }
                                                        }

                                                        RowLayout {
                                                            id: notifRow

                                                            anchors.left: parent.left
                                                            anchors.right: parent.right
                                                            anchors.verticalCenter: parent.verticalCenter
                                                            anchors.leftMargin: 8
                                                            anchors.rightMargin: 8
                                                            spacing: 8

                                                            Image {
                                                                id: notifLogo

                                                                Layout.preferredWidth: 32
                                                                Layout.preferredHeight: 32
                                                                Layout.alignment: Qt.AlignTop
                                                                visible: notifItem.modelData.logo !== undefined && notifItem.modelData.logo !== ""
                                                                source: notifItem.modelData.logo || ""
                                                                sourceSize: Qt.size(64, 64)
                                                                fillMode: Image.PreserveAspectFit
                                                                asynchronous: true
                                                            }

                                                            ColumnLayout {
                                                                Layout.fillWidth: true
                                                                spacing: 2

                                                                RowLayout {
                                                                    Layout.fillWidth: true
                                                                    spacing: 6

                                                                    Text {
                                                                        Layout.fillWidth: true
                                                                        text: notifItem.modelData.title !== "" ? notifItem.modelData.title : notifItem.modelData.appName
                                                                        textFormat: Text.PlainText
                                                                        elide: Text.ElideRight
                                                                        color: center.settings.popupTextColor
                                                                        font: center.settings.popupSmallFont
                                                                    }

                                                                    Text {
                                                                        text: center.ago(notifItem.modelData.time)
                                                                        color: center.settings.popupTertiaryTextColor
                                                                        font: center.settings.popupMetaFont
                                                                    }
                                                                }

                                                                Text {
                                                                    Layout.fillWidth: true
                                                                    visible: notifItem.modelData.body !== ""
                                                                    text: notifItem.modelData.body
                                                                    textFormat: Text.PlainText
                                                                    color: center.settings.popupSecondaryTextColor
                                                                    font: center.settings.popupMetaFont
                                                                    wrapMode: Text.Wrap
                                                                    maximumLineCount: 3
                                                                    elide: Text.ElideRight
                                                                }
                                                            }

                                                            IconButton {
                                                                Layout.alignment: Qt.AlignTop
                                                                glyph: center.settings.icons.cancel
                                                                iconSize: 11
                                                                boxSize: 22
                                                                tip: qsTr("Dismiss")
                                                                onClicked: notifCenter.dismiss(notifItem.modelData.id)
                                                            }
                                                        }

                                                        HoverHandler {
                                                            id: notifHover

                                                            cursorShape: Qt.PointingHandCursor
                                                        }

                                                        TapHandler {
                                                            onTapped: {
                                                                drawer.close()
                                                                notifCenter.activate(notifItem.modelData.id)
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
                }


                // ── WI-FI PAGE ───────────────────────────────────
                // The Wi-Fi list opens inside the panel — its own page, not a
                // popup with a dark scrim around it. The header keeps the
                // back chevron, the radio switch and the scan and settings
                // buttons; the list fills the panel's height.
                Item {
                    id: wifiPage

                    // No anchors: x slides the page while it cross-fades
                    width: pageHost.width
                    height: pageHost.height
                    clip: true
                    visible: opacity > 0.01
                    opacity: center.page === "wifi" ? 1 : 0
                    x: center.page === "wifi" ? 0 : 18

                    Behavior on opacity {
                        NumberAnimation { duration: center.settings.popupOpenDuration; easing.type: Easing.OutCubic }
                    }
                    Behavior on x {
                        NumberAnimation { duration: center.settings.popupOpenDuration; easing.type: Easing.OutCubic }
                    }

                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 0

                        // ── Header ───────────────────────────────────────
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.leftMargin: 10
                            Layout.rightMargin: 10
                            Layout.topMargin: 10
                            Layout.bottomMargin: 8
                            spacing: 8

                            IconButton {
                                glyph: center.settings.icons.back
                                iconSize: 13
                                boxSize: 28
                                tip: qsTr("Back")
                                onClicked: {
                                    center.page = "main"
                                    center.wifiPasswordSsid = ""
                                    center.wifiFilter = ""
                                }
                            }

                            Rectangle {
                                Layout.preferredWidth: 30
                                Layout.preferredHeight: 30
                                radius: 10
                                color: center.effectiveWifiOn
                                    ? Qt.alpha(center.settings.accentColor, center.theme.dark ? 0.18 : 0.12)
                                    : center.settings.controlColor

                                Glyph {
                                    anchors.centerIn: parent
                                    text: center.effectiveWifiOn ? center.settings.icons.wifi : center.settings.icons.networkOffline
                                    color: center.effectiveWifiOn ? center.settings.accentColor : center.settings.popupSecondaryTextColor
                                    font.pixelSize: 16
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0

                                Text {
                                    Layout.fillWidth: true
                                    text: qsTr("Wi-Fi")
                                    color: center.settings.popupTextColor
                                    font: center.settings.popupTitleFont
                                    elide: Text.ElideRight
                                }

                                Text {
                                    Layout.fillWidth: true
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    color: center.settings.popupSecondaryTextColor
                                    font.family: center.settings.popupFont.family
                                    font.pixelSize: 11
                                    text: {
                                        if (!wifi.available)
                                            return qsTr("Adapter unavailable")
                                        if (!center.effectiveWifiOn)
                                            return qsTr("Turned off")
                                        if (wifi.connecting)
                                            return qsTr("Connecting…")
                                        const primary = network.primary
                                        if (primary.kind === "wifi") {
                                            if (primary.connectivity !== "internet")
                                                return qsTr("No internet · %1").arg(primary.ssid || qsTr("Connected"))
                                            return primary.signal > 0
                                                ? qsTr("Connected · %1%").arg(primary.signal)
                                                : qsTr("Connected")
                                        }
                                        if (wifi.scanning)
                                            return qsTr("Scanning nearby…")
                                        return wifi.networks.count > 0
                                            ? qsTr("%1 networks nearby").arg(wifi.networks.count)
                                            : qsTr("Not connected")
                                    }
                                }
                            }

                            IconButton {
                                enabled: wifi.enabled && !wifi.scanning
                                glyph: center.settings.icons.refresh
                                iconSize: 14
                                boxSize: 28
                                tip: qsTr("Scan networks")
                                onClicked: wifi.scan()
                            }

                            IconButton {
                                glyph: center.settings.icons.settings
                                iconSize: 14
                                boxSize: 28
                                tip: qsTr("Network settings")
                                onClicked: center.openUrl("ms-settings:network-wifi")
                            }

                            PillSwitch {
                                enabled: wifi.available
                                checked: center.effectiveWifiOn
                                onToggled: {
                                    ControlBus.setWifiPending(checked)
                                    wifi.setEnabled(checked)
                                }
                            }
                        }

                        LoadingLine {
                            Layout.fillWidth: true
                            running: wifi.scanning || wifi.connecting
                            trackColor: center.settings.popupDividerColor
                        }

                        // ── Error banner ─────────────────────────────────
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.leftMargin: 10
                            Layout.rightMargin: 10
                            Layout.topMargin: 8
                            visible: wifi.error !== ""
                            implicitHeight: wifiErrorRow.implicitHeight + 14
                            radius: center.settings.pillRadius
                            color: Qt.alpha(center.settings.errorColor, center.theme.dark ? 0.16 : 0.10)
                            border.width: 1
                            border.color: Qt.alpha(center.settings.errorColor, 0.35)

                            RowLayout {
                                id: wifiErrorRow

                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 8

                                Glyph {
                                    text: center.settings.icons.warning
                                    color: center.settings.errorColor
                                    font.pixelSize: 15
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: center.wifiErrorText(wifi.error)
                                    color: center.settings.errorColor
                                    font: center.settings.popupSmallFont
                                    wrapMode: Text.Wrap
                                    textFormat: Text.PlainText
                                }
                            }
                        }

                        // ── Quick filter ─────────────────────────────────
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.leftMargin: 10
                            Layout.rightMargin: 10
                            Layout.topMargin: 8
                            Layout.bottomMargin: 2
                            visible: wifi.enabled && wifi.networks.count > 4
                            height: 32
                            radius: 10
                            color: center.settings.controlColor
                            border.width: 1
                            border.color: wifiSearchField.activeFocus
                                ? center.settings.accentColor
                                : center.settings.controlBorderColor

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 4
                                spacing: 6

                                Glyph {
                                    text: center.settings.icons.search
                                    color: center.settings.popupTertiaryTextColor
                                    font.pixelSize: 14
                                }

                                TextInput {
                                    id: wifiSearchField

                                    Layout.fillWidth: true
                                    text: center.wifiFilter
                                    font: center.settings.popupSmallFont
                                    color: center.settings.popupTextColor
                                    clip: true
                                    selectByMouse: true
                                    verticalAlignment: TextInput.AlignVCenter
                                    onTextChanged: center.wifiFilter = text

                                    Text {
                                        anchors.fill: parent
                                        verticalAlignment: Text.AlignVCenter
                                        text: qsTr("Filter networks…")
                                        color: center.settings.popupTertiaryTextColor
                                        font: center.settings.popupSmallFont
                                        visible: wifiSearchField.text === ""
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        acceptedButtons: Qt.LeftButton
                                        cursorShape: Qt.IBeamCursor
                                        onPressed: mouse => {
                                            drawer.open(true)
                                            mouse.accepted = false
                                        }
                                    }
                                }

                                IconButton {
                                    visible: center.wifiFilter !== ""
                                    glyph: center.settings.icons.cancel
                                    iconSize: 12
                                    boxSize: 24
                                    tip: qsTr("Clear filter")
                                    onClicked: {
                                        center.wifiFilter = ""
                                        wifiSearchField.text = ""
                                    }
                                }
                            }
                        }

                        // ── Empty / disabled state ───────────────────────
                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            visible: !wifi.enabled || wifi.networks.count === 0

                            Column {
                                anchors.centerIn: parent
                                width: Math.min(parent.width - 40, 260)
                                spacing: 10

                                Rectangle {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: 48
                                    height: 48
                                    radius: 24
                                    color: center.settings.controlColor

                                    Glyph {
                                        anchors.centerIn: parent
                                        text: !wifi.enabled ? center.settings.icons.networkOffline : center.settings.icons.wifi
                                        color: center.settings.popupSecondaryTextColor
                                        font.pixelSize: 22
                                    }
                                }

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: parent.width
                                    horizontalAlignment: Text.AlignHCenter
                                    wrapMode: Text.Wrap
                                    text: !wifi.available
                                        ? qsTr("No Wi-Fi adapter detected")
                                        : !wifi.enabled
                                            ? qsTr("Wi-Fi is turned off")
                                            : wifi.scanning
                                                ? qsTr("Scanning nearby networks…")
                                                : qsTr("No networks found")
                                    color: center.settings.popupTextColor
                                    font: center.settings.popupCardTitleFont
                                }

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: parent.width
                                    horizontalAlignment: Text.AlignHCenter
                                    wrapMode: Text.Wrap
                                    text: !wifi.available
                                        ? qsTr("Check your network hardware or Windows settings.")
                                        : !wifi.enabled
                                            ? qsTr("Turn on Wi-Fi to view and connect to nearby networks.")
                                            : wifi.scanning
                                                ? qsTr("This only takes a moment.")
                                                : qsTr("Make sure your router is in range and try scanning again.")
                                    color: center.settings.popupSecondaryTextColor
                                    font: center.settings.popupSmallFont
                                }

                                Rectangle {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    visible: wifi.available && (!wifi.enabled || !wifi.scanning)
                                    width: wifiActionBtnLabel.implicitWidth + 28
                                    height: 32
                                    radius: 16
                                    color: wifiActionBtnArea.containsMouse
                                        ? Qt.alpha(center.settings.accentColor, 0.88)
                                        : center.settings.accentColor
                                    scale: wifiActionBtnArea.pressed ? 0.94 : 1

                                    Behavior on scale {
                                        NumberAnimation { duration: 110; easing.type: Easing.OutCubic }
                                    }

                                    Text {
                                        id: wifiActionBtnLabel

                                        anchors.centerIn: parent
                                        text: !wifi.enabled ? qsTr("Turn on Wi-Fi") : qsTr("Scan again")
                                        color: center.settings.textOnAccentColor
                                        font: center.settings.popupSmallFont
                                    }

                                    MouseArea {
                                        id: wifiActionBtnArea

                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (!wifi.enabled) {
                                                ControlBus.setWifiPending(true)
                                                wifi.setEnabled(true)
                                            } else {
                                                wifi.scan()
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // ── Network list ─────────────────────────────────
                        Flickable {
                            id: wifiScroll

                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            visible: wifi.enabled && wifi.networks.count > 0
                            clip: true
                            contentWidth: width
                            contentHeight: wifiColumn.implicitHeight + 16
                            boundsBehavior: Flickable.StopAtBounds

                            ScrollBar.vertical: ScrollBar {
                                policy: ScrollBar.AsNeeded
                            }

                            ColumnLayout {
                                id: wifiColumn

                                x: 10
                                y: 8
                                width: Math.max(0, wifiScroll.width - 20)
                                spacing: 6

                                // Connected network hero card
                                Repeater {
                                    model: wifi.networks

                                    delegate: Rectangle {
                                        id: connectedNetCard

                                        required property string ssid
                                        required property bool hidden
                                        required property int quality
                                        required property bool secured
                                        required property bool connected
                                        required property bool known
                                        required property bool autoConnect

                                        readonly property bool noInternet: network.primary.kind === "wifi"
                                            && network.primary.connectivity !== "internet"

                                        function qualityIcon(): string {
                                            const icons = center.settings.icons
                                            return quality >= 70 ? icons.wifi : quality >= 40 ? icons.wifi3
                                                : quality >= 15 ? icons.wifi2 : icons.wifi1
                                        }

                                        Layout.fillWidth: true
                                        visible: connected
                                        implicitHeight: connectedNetRow.implicitHeight + 18
                                        radius: 14
                                        color: Qt.alpha(center.settings.accentColor, center.theme.dark ? 0.16 : 0.10)
                                        border.width: 1
                                        border.color: Qt.alpha(center.settings.accentColor, 0.35)

                                        RowLayout {
                                            id: connectedNetRow

                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.verticalCenter: parent.verticalCenter
                                            anchors.leftMargin: 10
                                            anchors.rightMargin: 10
                                            spacing: 10

                                            Rectangle {
                                                Layout.preferredWidth: 36
                                                Layout.preferredHeight: 36
                                                radius: 11
                                                color: Qt.alpha(center.settings.accentColor, center.theme.dark ? 0.24 : 0.16)

                                                Glyph {
                                                    anchors.centerIn: parent
                                                    text: connectedNetCard.qualityIcon()
                                                    color: connectedNetCard.noInternet
                                                        ? center.settings.errorColor
                                                        : center.settings.accentColor
                                                    font.pixelSize: 18
                                                }

                                                Glyph {
                                                    anchors.right: parent.right
                                                    anchors.bottom: parent.bottom
                                                    anchors.rightMargin: 3
                                                    anchors.bottomMargin: 3
                                                    visible: connectedNetCard.secured
                                                    text: center.settings.icons.lock
                                                    color: center.settings.accentColor
                                                    font.pixelSize: 9
                                                }
                                            }

                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: 2

                                                Text {
                                                    Layout.fillWidth: true
                                                    text: connectedNetCard.hidden ? qsTr("Hidden network") : connectedNetCard.ssid
                                                    textFormat: Text.PlainText
                                                    elide: Text.ElideRight
                                                    color: center.settings.popupTextColor
                                                    font: center.settings.popupCardTitleFont
                                                }

                                                Text {
                                                    Layout.fillWidth: true
                                                    textFormat: Text.PlainText
                                                    elide: Text.ElideRight
                                                    color: connectedNetCard.noInternet
                                                        ? center.settings.errorColor
                                                        : center.settings.accentColor
                                                    font.family: center.settings.popupFont.family
                                                    font.pixelSize: 11
                                                    text: (connectedNetCard.noInternet ? qsTr("No internet") : qsTr("Connected"))
                                                        + qsTr(" · %1 (%2%)").arg(center.wifiSignalLabel(connectedNetCard.quality)).arg(connectedNetCard.quality)
                                                        + (connectedNetCard.secured ? qsTr(" · Secured") : qsTr(" · Open"))
                                                }
                                            }

                                            Rectangle {
                                                id: disconnectNetBtn

                                                Layout.preferredWidth: disconnectNetLabel.implicitWidth + 18
                                                Layout.preferredHeight: 28
                                                radius: 14
                                                color: disconnectNetArea.containsMouse
                                                    ? center.settings.controlHoverColor
                                                    : center.settings.controlColor
                                                border.width: 1
                                                border.color: center.settings.controlBorderColor
                                                scale: disconnectNetArea.pressed ? 0.94 : 1

                                                Behavior on scale {
                                                    NumberAnimation { duration: 110; easing.type: Easing.OutCubic }
                                                }

                                                Text {
                                                    id: disconnectNetLabel

                                                    anchors.centerIn: parent
                                                    text: qsTr("Disconnect")
                                                    color: center.settings.popupTextColor
                                                    font.family: center.settings.popupFont.family
                                                    font.pixelSize: 11
                                                    font.weight: Font.Medium
                                                }

                                                MouseArea {
                                                    id: disconnectNetArea

                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: wifi.disconnect()
                                                }
                                            }
                                        }
                                    }
                                }

                                // Section label for other networks
                                Text {
                                    Layout.fillWidth: true
                                    Layout.topMargin: 4
                                    Layout.leftMargin: 4
                                    text: center.wifiFilter !== ""
                                        ? qsTr("MATCHING NETWORKS")
                                        : qsTr("AVAILABLE NETWORKS")
                                    textFormat: Text.PlainText
                                    color: center.settings.popupTertiaryTextColor
                                    font: center.settings.popupMetaFont
                                }

                                // Other networks
                                Repeater {
                                    model: wifi.networks

                                    delegate: Rectangle {
                                        id: netRow

                                        required property string ssid
                                        required property bool hidden
                                        required property int quality
                                        required property bool secured
                                        required property bool connected
                                        required property bool known
                                        required property bool autoConnect

                                        property bool showPassword: false
                                        readonly property bool isConnecting: wifi.connecting && wifi.connectingTo === ssid
                                        readonly property bool askingPassword: !connected && secured && !known && !hidden && ssid !== "" && center.wifiPasswordSsid === ssid
                                        readonly property string displayName: hidden ? qsTr("Hidden network") : ssid
                                        readonly property bool matchesFilter: center.wifiFilter.trim() === ""
                                            || displayName.toLowerCase().indexOf(center.wifiFilter.trim().toLowerCase()) !== -1

                                        function qualityIcon(): string {
                                            const icons = center.settings.icons
                                            return quality >= 70 ? icons.wifi : quality >= 40 ? icons.wifi3
                                                : quality >= 15 ? icons.wifi2 : icons.wifi1
                                        }

                                        Layout.fillWidth: true
                                        visible: !connected && matchesFilter
                                        implicitHeight: netColumn.implicitHeight + 14
                                        radius: 12
                                        color: askingPassword
                                            ? Qt.alpha(center.settings.accentColor, center.theme.dark ? 0.12 : 0.08)
                                            : netArea.containsMouse
                                                ? center.settings.popupHoverColor
                                                : center.settings.popupCardColor
                                        border.width: 1
                                        border.color: askingPassword
                                            ? Qt.alpha(center.settings.accentColor, 0.40)
                                            : netArea.containsMouse
                                                ? center.settings.controlBorderColor
                                                : center.settings.popupCardBorderColor

                                        Behavior on color {
                                            ColorAnimation { duration: 150 }
                                        }

                                        MouseArea {
                                            id: netArea

                                            anchors.fill: parent
                                            anchors.bottomMargin: netRow.askingPassword ? passwordDrawer.height + 8 : 0
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            enabled: !netRow.isConnecting
                                            onClicked: {
                                                if (netRow.secured && !netRow.known && !netRow.hidden) {
                                                    center.wifiPasswordSsid = netRow.askingPassword ? "" : netRow.ssid
                                                    if (center.wifiPasswordSsid === netRow.ssid)
                                                        drawer.open(true)
                                                } else {
                                                    wifi.connectTo(netRow.ssid, "", true)
                                                }
                                            }
                                        }

                                        ColumnLayout {
                                            id: netColumn

                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.verticalCenter: parent.verticalCenter
                                            anchors.leftMargin: 10
                                            anchors.rightMargin: 10
                                            spacing: 8

                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: 10

                                                Rectangle {
                                                    Layout.preferredWidth: 32
                                                    Layout.preferredHeight: 32
                                                    radius: 10
                                                    color: center.settings.controlColor

                                                    Glyph {
                                                        anchors.centerIn: parent
                                                        text: netRow.qualityIcon()
                                                        color: netRow.isConnecting ? center.settings.accentColor : center.settings.popupTextColor
                                                        font.pixelSize: 16
                                                    }

                                                    Glyph {
                                                        anchors.right: parent.right
                                                        anchors.bottom: parent.bottom
                                                        anchors.rightMargin: 2
                                                        anchors.bottomMargin: 2
                                                        visible: netRow.secured
                                                        text: center.settings.icons.lock
                                                        color: center.settings.popupSecondaryTextColor
                                                        font.pixelSize: 8
                                                    }
                                                }

                                                ColumnLayout {
                                                    Layout.fillWidth: true
                                                    spacing: 1

                                                    Text {
                                                        Layout.fillWidth: true
                                                        text: netRow.displayName
                                                        textFormat: Text.PlainText
                                                        elide: Text.ElideRight
                                                        color: netRow.isConnecting ? center.settings.accentColor : center.settings.popupTextColor
                                                        font.family: center.settings.popupFont.family
                                                        font.pixelSize: 13
                                                        font.weight: Font.Medium
                                                    }

                                                    Text {
                                                        Layout.fillWidth: true
                                                        textFormat: Text.PlainText
                                                        elide: Text.ElideRight
                                                        color: netRow.isConnecting ? center.settings.accentColor : center.settings.popupTertiaryTextColor
                                                        font.family: center.settings.popupFont.family
                                                        font.pixelSize: 11
                                                        text: netRow.isConnecting
                                                            ? qsTr("Connecting…")
                                                            : qsTr("%1 (%2%)").arg(center.wifiSignalLabel(netRow.quality)).arg(netRow.quality)
                                                                + (netRow.secured ? qsTr(" · Secured") : qsTr(" · Open"))
                                                    }
                                                }

                                                Rectangle {
                                                    visible: !netRow.isConnecting && (netRow.known || netRow.autoConnect)
                                                    Layout.preferredWidth: savedTagLabel.implicitWidth + 12
                                                    Layout.preferredHeight: 20
                                                    radius: 10
                                                    color: Qt.alpha(center.settings.accentColor, center.theme.dark ? 0.16 : 0.10)

                                                    Text {
                                                        id: savedTagLabel

                                                        anchors.centerIn: parent
                                                        text: qsTr("Saved")
                                                        color: center.settings.accentColor
                                                        font: center.settings.popupMetaFont
                                                    }
                                                }

                                                IconButton {
                                                    visible: netRow.known && !netRow.isConnecting && !netRow.askingPassword
                                                    glyph: center.settings.icons.trash
                                                    iconSize: 13
                                                    boxSize: 26
                                                    tip: qsTr("Forget network")
                                                    iconColor: center.settings.popupSecondaryTextColor
                                                    onClicked: wifi.forget(netRow.ssid)
                                                }

                                                Glyph {
                                                    visible: !netRow.known && !netRow.isConnecting && !netRow.askingPassword
                                                    text: center.settings.icons.chevron
                                                    color: center.settings.popupTertiaryTextColor
                                                    font.pixelSize: 14
                                                }
                                            }

                                            // Inline password prompt with show/hide & Connect/Cancel
                                            ColumnLayout {
                                                id: passwordDrawer

                                                Layout.fillWidth: true
                                                visible: netRow.askingPassword
                                                spacing: 8

                                                RowLayout {
                                                    Layout.fillWidth: true
                                                    spacing: 6

                                                    TextField {
                                                        id: passwordField

                                                        Layout.fillWidth: true
                                                        echoMode: netRow.showPassword ? TextInput.Normal : TextInput.Password
                                                        placeholderText: qsTr("Enter password")
                                                        font: center.settings.popupSmallFont
                                                        color: center.settings.popupTextColor
                                                        selectByMouse: true
                                                        leftPadding: 10
                                                        rightPadding: 10
                                                        verticalAlignment: TextInput.AlignVCenter
                                                        onPressed: drawer.open(true)
                                                        onAccepted: {
                                                            if (text.length > 0 && !netRow.isConnecting)
                                                                wifi.connectTo(netRow.ssid, text, true)
                                                        }

                                                        background: Rectangle {
                                                            implicitHeight: 34
                                                            radius: 10
                                                            color: center.settings.controlColor
                                                            border.width: 1
                                                            border.color: passwordField.activeFocus
                                                                ? center.settings.accentColor
                                                                : center.settings.controlBorderColor
                                                        }
                                                    }

                                                    IconButton {
                                                        glyph: netRow.showPassword
                                                            ? center.settings.icons.visibilityOff
                                                            : center.settings.icons.visibility
                                                        iconSize: 15
                                                        boxSize: 32
                                                        cornerRadius: 10
                                                        tip: netRow.showPassword ? qsTr("Hide password") : qsTr("Show password")
                                                        onClicked: netRow.showPassword = !netRow.showPassword
                                                    }
                                                }

                                                RowLayout {
                                                    Layout.fillWidth: true
                                                    spacing: 6

                                                    Item {
                                                        Layout.fillWidth: true
                                                        Layout.preferredHeight: 1
                                                    }

                                                    Rectangle {
                                                        width: cancelPwdLabel.implicitWidth + 18
                                                        height: 28
                                                        radius: 14
                                                        color: cancelPwdArea.containsMouse
                                                            ? center.settings.controlHoverColor
                                                            : center.settings.controlColor
                                                        border.width: 1
                                                        border.color: center.settings.controlBorderColor
                                                        scale: cancelPwdArea.pressed ? 0.94 : 1

                                                        Behavior on scale {
                                                            NumberAnimation { duration: 110; easing.type: Easing.OutCubic }
                                                        }

                                                        Text {
                                                            id: cancelPwdLabel

                                                            anchors.centerIn: parent
                                                            text: qsTr("Cancel")
                                                            color: center.settings.popupSecondaryTextColor
                                                            font.family: center.settings.popupFont.family
                                                            font.pixelSize: 11
                                                            font.weight: Font.Medium
                                                        }

                                                        MouseArea {
                                                            id: cancelPwdArea

                                                            anchors.fill: parent
                                                            hoverEnabled: true
                                                            cursorShape: Qt.PointingHandCursor
                                                            onClicked: center.wifiPasswordSsid = ""
                                                        }
                                                    }

                                                    Rectangle {
                                                        readonly property bool canSubmit: passwordField.text.length > 0 && !netRow.isConnecting

                                                        width: submitPwdLabel.implicitWidth + 20
                                                        height: 28
                                                        radius: 14
                                                        opacity: canSubmit ? 1 : 0.45
                                                        color: submitPwdArea.containsMouse && canSubmit
                                                            ? Qt.alpha(center.settings.accentColor, 0.88)
                                                            : center.settings.accentColor
                                                        scale: submitPwdArea.pressed && canSubmit ? 0.94 : 1

                                                        Behavior on scale {
                                                            NumberAnimation { duration: 110; easing.type: Easing.OutCubic }
                                                        }

                                                        Text {
                                                            id: submitPwdLabel

                                                            anchors.centerIn: parent
                                                            text: netRow.isConnecting ? qsTr("Connecting…") : qsTr("Connect")
                                                            color: center.settings.textOnAccentColor
                                                            font.family: center.settings.popupFont.family
                                                            font.pixelSize: 11
                                                            font.weight: Font.DemiBold
                                                        }

                                                        MouseArea {
                                                            id: submitPwdArea

                                                            anchors.fill: parent
                                                            hoverEnabled: true
                                                            cursorShape: Qt.PointingHandCursor
                                                            enabled: parent.canSubmit
                                                            onClicked: wifi.connectTo(netRow.ssid, passwordField.text, true)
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

                // ── BLUETOOTH PAGE ───────────────────────────────
                // The device list opens inside the panel too — paired
                // devices at the top, the nearby scan beneath them.
                Item {
                    id: btPage

                    width: pageHost.width
                    height: pageHost.height
                    clip: true
                    visible: opacity > 0.01
                    opacity: center.page === "bt" ? 1 : 0
                    x: center.page === "bt" ? 0 : 18

                    Behavior on opacity {
                        NumberAnimation { duration: center.settings.popupOpenDuration; easing.type: Easing.OutCubic }
                    }
                    Behavior on x {
                        NumberAnimation { duration: center.settings.popupOpenDuration; easing.type: Easing.OutCubic }
                    }

                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 0

                        // ── Header ───────────────────────────────────────
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.leftMargin: 10
                            Layout.rightMargin: 10
                            Layout.topMargin: 10
                            Layout.bottomMargin: 8
                            spacing: 8

                            IconButton {
                                glyph: center.settings.icons.back
                                iconSize: 13
                                boxSize: 28
                                tip: qsTr("Back")
                                onClicked: {
                                    center.page = "main"
                                    center.btFilter = ""
                                }
                            }

                            Rectangle {
                                Layout.preferredWidth: 30
                                Layout.preferredHeight: 30
                                radius: 10
                                color: center.effectiveBtOn
                                    ? Qt.alpha(center.settings.accentColor, center.theme.dark ? 0.18 : 0.12)
                                    : center.settings.controlColor

                                Glyph {
                                    anchors.centerIn: parent
                                    text: !center.effectiveBtOn
                                        ? center.settings.icons.bluetoothDisabled
                                        : bluetooth.connected.length > 0
                                            ? center.settings.icons.bluetoothConnected
                                            : center.settings.icons.bluetooth
                                    color: center.effectiveBtOn ? center.settings.accentColor : center.settings.popupSecondaryTextColor
                                    font.pixelSize: 16
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0

                                Text {
                                    Layout.fillWidth: true
                                    text: qsTr("Bluetooth")
                                    color: center.settings.popupTextColor
                                    font: center.settings.popupTitleFont
                                    elide: Text.ElideRight
                                }

                                Text {
                                    Layout.fillWidth: true
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    color: center.settings.popupSecondaryTextColor
                                    font.family: center.settings.popupFont.family
                                    font.pixelSize: 11
                                    text: {
                                        if (!center.effectiveBtOn)
                                            return qsTr("Turned off")
                                        if (bluetooth.busy)
                                            return qsTr("Scanning for devices…")
                                        if (bluetooth.connected.length === 1)
                                            return qsTr("Connected to %1").arg(bluetooth.connected[0])
                                        if (bluetooth.connected.length > 1)
                                            return qsTr("%1 devices connected").arg(bluetooth.connected.length)
                                        return qsTr("On · No devices connected")
                                    }
                                }
                            }

                            IconButton {
                                enabled: bluetooth.radioOn && !bluetooth.busy
                                glyph: center.settings.icons.refresh
                                iconSize: 14
                                boxSize: 28
                                tip: qsTr("Scan devices")
                                onClicked: bluetooth.scan()
                            }

                            IconButton {
                                glyph: center.settings.icons.settings
                                iconSize: 14
                                boxSize: 28
                                tip: qsTr("Bluetooth settings")
                                onClicked: center.openUrl("ms-settings:bluetooth")
                            }

                            PillSwitch {
                                enabled: true
                                checked: center.effectiveBtOn
                                onToggled: {
                                    ControlBus.setBtPending(checked)
                                    bluetooth.setRadio(checked)
                                }
                            }
                        }

                        LoadingLine {
                            Layout.fillWidth: true
                            running: bluetooth.busy || bluetooth.pending !== ""
                            trackColor: center.settings.popupDividerColor
                        }

                        // ── Error banner ─────────────────────────────────
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.leftMargin: 10
                            Layout.rightMargin: 10
                            Layout.topMargin: 8
                            visible: bluetooth.error !== ""
                            implicitHeight: btErrorRow.implicitHeight + 14
                            radius: center.settings.pillRadius
                            color: Qt.alpha(center.settings.errorColor, center.theme.dark ? 0.16 : 0.10)
                            border.width: 1
                            border.color: Qt.alpha(center.settings.errorColor, 0.35)

                            RowLayout {
                                id: btErrorRow

                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 8

                                Glyph {
                                    text: center.settings.icons.warning
                                    color: center.settings.errorColor
                                    font.pixelSize: 15
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: bluetooth.error
                                    color: center.settings.errorColor
                                    font: center.settings.popupSmallFont
                                    wrapMode: Text.Wrap
                                    textFormat: Text.PlainText
                                }
                            }
                        }

                        // ── Quick filter ─────────────────────────────────
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.leftMargin: 10
                            Layout.rightMargin: 10
                            Layout.topMargin: 8
                            Layout.bottomMargin: 2
                            visible: bluetooth.radioOn && (bluetooth.devices.count + bluetooth.nearby.count) > 6
                            height: 32
                            radius: 10
                            color: center.settings.controlColor
                            border.width: 1
                            border.color: btSearchField.activeFocus
                                ? center.settings.accentColor
                                : center.settings.controlBorderColor

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 4
                                spacing: 6

                                Glyph {
                                    text: center.settings.icons.search
                                    color: center.settings.popupTertiaryTextColor
                                    font.pixelSize: 14
                                }

                                TextInput {
                                    id: btSearchField

                                    Layout.fillWidth: true
                                    text: center.btFilter
                                    font: center.settings.popupSmallFont
                                    color: center.settings.popupTextColor
                                    clip: true
                                    selectByMouse: true
                                    verticalAlignment: TextInput.AlignVCenter
                                    onTextChanged: center.btFilter = text

                                    Text {
                                        anchors.fill: parent
                                        verticalAlignment: Text.AlignVCenter
                                        text: qsTr("Filter devices…")
                                        color: center.settings.popupTertiaryTextColor
                                        font: center.settings.popupSmallFont
                                        visible: btSearchField.text === ""
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        acceptedButtons: Qt.LeftButton
                                        cursorShape: Qt.IBeamCursor
                                        onPressed: mouse => {
                                            drawer.open(true)
                                            mouse.accepted = false
                                        }
                                    }
                                }

                                IconButton {
                                    visible: center.btFilter !== ""
                                    glyph: center.settings.icons.cancel
                                    iconSize: 12
                                    boxSize: 24
                                    tip: qsTr("Clear filter")
                                    onClicked: {
                                        center.btFilter = ""
                                        btSearchField.text = ""
                                    }
                                }
                            }
                        }

                        // ── Empty / disabled state ───────────────────────
                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            visible: !bluetooth.radioOn || (bluetooth.devices.count === 0 && bluetooth.nearby.count === 0)

                            Column {
                                anchors.centerIn: parent
                                width: Math.min(parent.width - 40, 260)
                                spacing: 10

                                Rectangle {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: 48
                                    height: 48
                                    radius: 24
                                    color: center.settings.controlColor

                                    Glyph {
                                        anchors.centerIn: parent
                                        text: !bluetooth.radioOn
                                            ? center.settings.icons.bluetoothDisabled
                                            : center.settings.icons.bluetooth
                                        color: center.settings.popupSecondaryTextColor
                                        font.pixelSize: 22
                                    }
                                }

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: parent.width
                                    horizontalAlignment: Text.AlignHCenter
                                    wrapMode: Text.Wrap
                                    text: !bluetooth.radioOn
                                        ? qsTr("Bluetooth is turned off")
                                        : bluetooth.busy
                                            ? qsTr("Scanning for devices…")
                                            : qsTr("No devices found")
                                    color: center.settings.popupTextColor
                                    font: center.settings.popupCardTitleFont
                                }

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: parent.width
                                    horizontalAlignment: Text.AlignHCenter
                                    wrapMode: Text.Wrap
                                    text: !bluetooth.radioOn
                                        ? qsTr("Turn on Bluetooth to connect to headphones, keyboards, and other devices.")
                                        : bluetooth.busy
                                            ? qsTr("Make sure your device is in pairing mode.")
                                            : qsTr("Put your accessory in pairing mode and scan again.")
                                    color: center.settings.popupSecondaryTextColor
                                    font: center.settings.popupSmallFont
                                }

                                Rectangle {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    visible: !bluetooth.radioOn || !bluetooth.busy
                                    width: btActionBtnLabel.implicitWidth + 28
                                    height: 32
                                    radius: 16
                                    color: btActionBtnArea.containsMouse
                                        ? Qt.alpha(center.settings.accentColor, 0.88)
                                        : center.settings.accentColor
                                    scale: btActionBtnArea.pressed ? 0.94 : 1

                                    Behavior on scale {
                                        NumberAnimation { duration: 110; easing.type: Easing.OutCubic }
                                    }

                                    Text {
                                        id: btActionBtnLabel

                                        anchors.centerIn: parent
                                        text: !bluetooth.radioOn ? qsTr("Turn on Bluetooth") : qsTr("Scan for devices")
                                        color: center.settings.textOnAccentColor
                                        font: center.settings.popupSmallFont
                                    }

                                    MouseArea {
                                        id: btActionBtnArea

                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (!bluetooth.radioOn) {
                                                ControlBus.setBtPending(true)
                                                bluetooth.setRadio(true)
                                            } else {
                                                bluetooth.scan()
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // ── Device lists ─────────────────────────────────
                        Flickable {
                            id: btScroll

                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            visible: bluetooth.radioOn && (bluetooth.devices.count > 0 || bluetooth.nearby.count > 0)
                            clip: true
                            contentWidth: width
                            contentHeight: btColumn.implicitHeight + 16
                            boundsBehavior: Flickable.StopAtBounds

                            ScrollBar.vertical: ScrollBar {
                                policy: ScrollBar.AsNeeded
                            }

                            ColumnLayout {
                                id: btColumn

                                x: 10
                                y: 8
                                width: Math.max(0, btScroll.width - 20)
                                spacing: 6

                                // ── Connected devices ────────────────────
                                Text {
                                    Layout.fillWidth: true
                                    Layout.topMargin: 2
                                    Layout.leftMargin: 4
                                    visible: bluetooth.connected.length > 0
                                    text: qsTr("CONNECTED")
                                    textFormat: Text.PlainText
                                    color: center.settings.popupTertiaryTextColor
                                    font: center.settings.popupMetaFont
                                }

                                Repeater {
                                    model: bluetooth.devices

                                    delegate: Rectangle {
                                        id: btConnectedRow

                                        required property string address
                                        required property string name
                                        required property string kind
                                        required property bool connected
                                        required property bool known
                                        required property int battery
                                        required property bool canConnect

                                        readonly property bool isPending: bluetooth.pending === address
                                        readonly property bool matchesFilter: center.btFilter.trim() === ""
                                            || name.toLowerCase().indexOf(center.btFilter.trim().toLowerCase()) !== -1

                                        Layout.fillWidth: true
                                        visible: connected && matchesFilter
                                        implicitHeight: btConnContent.implicitHeight + 18
                                        radius: 14
                                        color: Qt.alpha(center.settings.accentColor, center.theme.dark ? 0.16 : 0.10)
                                        border.width: 1
                                        border.color: Qt.alpha(center.settings.accentColor, 0.35)

                                        RowLayout {
                                            id: btConnContent

                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.verticalCenter: parent.verticalCenter
                                            anchors.leftMargin: 10
                                            anchors.rightMargin: 10
                                            spacing: 10

                                            Rectangle {
                                                Layout.preferredWidth: 36
                                                Layout.preferredHeight: 36
                                                radius: 11
                                                color: Qt.alpha(center.settings.accentColor, center.theme.dark ? 0.24 : 0.16)

                                                Glyph {
                                                    anchors.centerIn: parent
                                                    text: center.bluetoothKindIcon(btConnectedRow.kind)
                                                    color: center.settings.accentColor
                                                    font.pixelSize: 18
                                                }
                                            }

                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: 2

                                                Text {
                                                    Layout.fillWidth: true
                                                    text: btConnectedRow.name
                                                    textFormat: Text.PlainText
                                                    elide: Text.ElideRight
                                                    color: center.settings.popupTextColor
                                                    font: center.settings.popupCardTitleFont
                                                }

                                                RowLayout {
                                                    Layout.fillWidth: true
                                                    spacing: 6

                                                    Text {
                                                        textFormat: Text.PlainText
                                                        elide: Text.ElideRight
                                                        color: center.settings.accentColor
                                                        font.family: center.settings.popupFont.family
                                                        font.pixelSize: 11
                                                        text: btConnectedRow.isPending
                                                            ? qsTr("Disconnecting…")
                                                            : qsTr("Connected · %1").arg(center.bluetoothKindLabel(btConnectedRow.kind))
                                                    }

                                                    Rectangle {
                                                        visible: btConnectedRow.battery >= 0
                                                        Layout.preferredWidth: btConnBatRow.implicitWidth + 10
                                                        Layout.preferredHeight: 18
                                                        radius: 9
                                                        color: btConnectedRow.battery <= 20
                                                            ? Qt.alpha(center.settings.errorColor, 0.18)
                                                            : Qt.alpha(center.settings.popupTextColor, center.theme.dark ? 0.10 : 0.08)

                                                        Row {
                                                            id: btConnBatRow

                                                            anchors.centerIn: parent
                                                            spacing: 2

                                                            Glyph {
                                                                anchors.verticalCenter: parent.verticalCenter
                                                                text: btConnectedRow.battery <= 15 ? "battery_0_bar"
                                                                    : btConnectedRow.battery <= 35 ? "battery_2_bar"
                                                                    : btConnectedRow.battery <= 65 ? "battery_4_bar"
                                                                    : btConnectedRow.battery <= 90 ? "battery_6_bar" : "battery_full"
                                                                color: btConnectedRow.battery <= 20
                                                                    ? center.settings.errorColor
                                                                    : center.settings.popupSecondaryTextColor
                                                                font.pixelSize: 11
                                                            }

                                                            Text {
                                                                anchors.verticalCenter: parent.verticalCenter
                                                                text: qsTr("%1%").arg(btConnectedRow.battery)
                                                                color: btConnectedRow.battery <= 20
                                                                    ? center.settings.errorColor
                                                                    : center.settings.popupSecondaryTextColor
                                                                font: center.settings.popupMetaFont
                                                            }
                                                        }
                                                    }
                                                }
                                            }

                                            Rectangle {
                                                Layout.preferredWidth: btDiscLabel.implicitWidth + 18
                                                Layout.preferredHeight: 28
                                                radius: 14
                                                opacity: btConnectedRow.isPending ? 0.5 : 1
                                                color: btDiscArea.containsMouse && !btConnectedRow.isPending
                                                    ? center.settings.controlHoverColor
                                                    : center.settings.controlColor
                                                border.width: 1
                                                border.color: center.settings.controlBorderColor
                                                scale: btDiscArea.pressed && !btConnectedRow.isPending ? 0.94 : 1

                                                Behavior on scale {
                                                    NumberAnimation { duration: 110; easing.type: Easing.OutCubic }
                                                }

                                                Text {
                                                    id: btDiscLabel

                                                    anchors.centerIn: parent
                                                    text: btConnectedRow.isPending ? qsTr("Working…") : qsTr("Disconnect")
                                                    color: center.settings.popupTextColor
                                                    font.family: center.settings.popupFont.family
                                                    font.pixelSize: 11
                                                    font.weight: Font.Medium
                                                }

                                                MouseArea {
                                                    id: btDiscArea

                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    enabled: !btConnectedRow.isPending
                                                    onClicked: bluetooth.disconnectDevice(btConnectedRow.address)
                                                }
                                            }
                                        }
                                    }
                                }

                                // ── Paired (disconnected) devices ────────
                                Text {
                                    Layout.fillWidth: true
                                    Layout.topMargin: bluetooth.connected.length > 0 ? 6 : 2
                                    Layout.leftMargin: 4
                                    visible: bluetooth.devices.count > bluetooth.connected.length
                                    text: qsTr("PAIRED DEVICES")
                                    textFormat: Text.PlainText
                                    color: center.settings.popupTertiaryTextColor
                                    font: center.settings.popupMetaFont
                                }

                                Repeater {
                                    model: bluetooth.devices

                                    delegate: Rectangle {
                                        id: btRow

                                        required property string address
                                        required property string name
                                        required property string kind
                                        required property bool connected
                                        required property bool known
                                        required property int battery
                                        required property bool canConnect

                                        readonly property bool isPending: bluetooth.pending === address
                                        readonly property bool matchesFilter: center.btFilter.trim() === ""
                                            || name.toLowerCase().indexOf(center.btFilter.trim().toLowerCase()) !== -1

                                        Layout.fillWidth: true
                                        visible: !connected && matchesFilter
                                        implicitHeight: btPairedContent.implicitHeight + 14
                                        radius: 12
                                        color: btArea.containsMouse
                                            ? center.settings.popupHoverColor
                                            : center.settings.popupCardColor
                                        border.width: 1
                                        border.color: btArea.containsMouse
                                            ? center.settings.controlBorderColor
                                            : center.settings.popupCardBorderColor

                                        Behavior on color {
                                            ColorAnimation { duration: 150 }
                                        }

                                        MouseArea {
                                            id: btArea

                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            enabled: !btRow.isPending
                                            onClicked: {
                                                if (btRow.canConnect)
                                                    bluetooth.connectDevice(btRow.address)
                                                else
                                                    center.openUrl("ms-settings:bluetooth")
                                            }
                                        }

                                        RowLayout {
                                            id: btPairedContent

                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.verticalCenter: parent.verticalCenter
                                            anchors.leftMargin: 10
                                            anchors.rightMargin: 10
                                            spacing: 10

                                            Rectangle {
                                                Layout.preferredWidth: 32
                                                Layout.preferredHeight: 32
                                                radius: 10
                                                color: center.settings.controlColor

                                                Glyph {
                                                    anchors.centerIn: parent
                                                    text: center.bluetoothKindIcon(btRow.kind)
                                                    color: btRow.isPending ? center.settings.accentColor : center.settings.popupTextColor
                                                    font.pixelSize: 16
                                                }
                                            }

                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: 1

                                                Text {
                                                    Layout.fillWidth: true
                                                    text: btRow.name
                                                    textFormat: Text.PlainText
                                                    elide: Text.ElideRight
                                                    color: btRow.isPending ? center.settings.accentColor : center.settings.popupTextColor
                                                    font.family: center.settings.popupFont.family
                                                    font.pixelSize: 13
                                                    font.weight: Font.Medium
                                                }

                                                Text {
                                                    Layout.fillWidth: true
                                                    textFormat: Text.PlainText
                                                    elide: Text.ElideRight
                                                    color: btRow.isPending ? center.settings.accentColor : center.settings.popupTertiaryTextColor
                                                    font.family: center.settings.popupFont.family
                                                    font.pixelSize: 11
                                                    text: btRow.isPending
                                                        ? qsTr("Connecting…")
                                                        : center.bluetoothKindLabel(btRow.kind)
                                                            + (btRow.battery >= 0 ? qsTr(" · %1%").arg(btRow.battery) : "")
                                                }
                                            }

                                            Rectangle {
                                                Layout.preferredWidth: btConnectLabel.implicitWidth + 16
                                                Layout.preferredHeight: 26
                                                radius: 13
                                                color: btRow.isPending
                                                    ? Qt.alpha(center.settings.accentColor, 0.16)
                                                    : btArea.containsMouse
                                                        ? center.settings.accentColor
                                                        : center.settings.controlColor
                                                border.width: btArea.containsMouse && !btRow.isPending ? 0 : 1
                                                border.color: center.settings.controlBorderColor

                                                Text {
                                                    id: btConnectLabel

                                                    anchors.centerIn: parent
                                                    text: btRow.isPending
                                                        ? qsTr("Connecting…")
                                                        : btRow.canConnect ? qsTr("Connect") : qsTr("Settings")
                                                    color: btRow.isPending
                                                        ? center.settings.accentColor
                                                        : btArea.containsMouse
                                                            ? center.settings.textOnAccentColor
                                                            : center.settings.popupSecondaryTextColor
                                                    font.family: center.settings.popupFont.family
                                                    font.pixelSize: 11
                                                    font.weight: Font.Medium
                                                }
                                            }
                                        }
                                    }
                                }

                                // ── Nearby (unpaired) devices ────────────
                                Text {
                                    Layout.fillWidth: true
                                    Layout.topMargin: bluetooth.devices.count > 0 ? 6 : 2
                                    Layout.leftMargin: 4
                                    visible: bluetooth.nearby.count > 0
                                    text: qsTr("NEARBY DEVICES")
                                    textFormat: Text.PlainText
                                    color: center.settings.popupTertiaryTextColor
                                    font: center.settings.popupMetaFont
                                }

                                Repeater {
                                    model: bluetooth.nearby

                                    delegate: Rectangle {
                                        id: nearbyRow

                                        required property string address
                                        required property string name
                                        required property string kind
                                        required property bool connected
                                        required property bool known
                                        required property int battery
                                        required property bool canConnect

                                        readonly property bool isPending: bluetooth.pending === address
                                        readonly property string displayName: name !== "" ? name : address
                                        readonly property bool matchesFilter: center.btFilter.trim() === ""
                                            || displayName.toLowerCase().indexOf(center.btFilter.trim().toLowerCase()) !== -1

                                        Layout.fillWidth: true
                                        visible: matchesFilter
                                        implicitHeight: btNearbyContent.implicitHeight + 14
                                        radius: 12
                                        color: nearbyArea.containsMouse
                                            ? center.settings.popupHoverColor
                                            : center.settings.popupCardColor
                                        border.width: 1
                                        border.color: nearbyArea.containsMouse
                                            ? center.settings.controlBorderColor
                                            : center.settings.popupCardBorderColor

                                        Behavior on color {
                                            ColorAnimation { duration: 150 }
                                        }

                                        MouseArea {
                                            id: nearbyArea

                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            enabled: !nearbyRow.isPending
                                            onClicked: {
                                                if (nearbyRow.canConnect)
                                                    bluetooth.connectDevice(nearbyRow.address)
                                                else
                                                    center.openUrl("ms-settings:bluetooth")
                                            }
                                        }

                                        RowLayout {
                                            id: btNearbyContent

                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.verticalCenter: parent.verticalCenter
                                            anchors.leftMargin: 10
                                            anchors.rightMargin: 10
                                            spacing: 10

                                            Rectangle {
                                                Layout.preferredWidth: 32
                                                Layout.preferredHeight: 32
                                                radius: 10
                                                color: center.settings.controlColor

                                                Glyph {
                                                    anchors.centerIn: parent
                                                    text: center.bluetoothKindIcon(nearbyRow.kind)
                                                    color: nearbyRow.isPending ? center.settings.accentColor : center.settings.popupTextColor
                                                    font.pixelSize: 16
                                                }
                                            }

                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: 1

                                                Text {
                                                    Layout.fillWidth: true
                                                    text: nearbyRow.displayName
                                                    textFormat: Text.PlainText
                                                    elide: Text.ElideRight
                                                    color: nearbyRow.isPending ? center.settings.accentColor : center.settings.popupTextColor
                                                    font.family: center.settings.popupFont.family
                                                    font.pixelSize: 13
                                                    font.weight: Font.Medium
                                                }

                                                Text {
                                                    Layout.fillWidth: true
                                                    textFormat: Text.PlainText
                                                    elide: Text.ElideRight
                                                    color: nearbyRow.isPending ? center.settings.accentColor : center.settings.popupTertiaryTextColor
                                                    font.family: center.settings.popupFont.family
                                                    font.pixelSize: 11
                                                    text: nearbyRow.isPending
                                                        ? qsTr("Pairing…")
                                                        : qsTr("Ready to pair · %1").arg(center.bluetoothKindLabel(nearbyRow.kind))
                                                }
                                            }

                                            Rectangle {
                                                Layout.preferredWidth: pairPillRow.implicitWidth + 14
                                                Layout.preferredHeight: 26
                                                radius: 13
                                                color: nearbyRow.isPending
                                                    ? Qt.alpha(center.settings.accentColor, 0.16)
                                                    : nearbyArea.containsMouse
                                                        ? center.settings.accentColor
                                                        : center.settings.controlColor
                                                border.width: nearbyArea.containsMouse && !nearbyRow.isPending ? 0 : 1
                                                border.color: center.settings.controlBorderColor

                                                Row {
                                                    id: pairPillRow

                                                    anchors.centerIn: parent
                                                    spacing: 3

                                                    Glyph {
                                                        anchors.verticalCenter: parent.verticalCenter
                                                        visible: !nearbyRow.isPending
                                                        text: center.settings.icons.plus
                                                        color: nearbyArea.containsMouse
                                                            ? center.settings.textOnAccentColor
                                                            : center.settings.popupSecondaryTextColor
                                                        font.pixelSize: 12
                                                    }

                                                    Text {
                                                        anchors.verticalCenter: parent.verticalCenter
                                                        text: nearbyRow.isPending ? qsTr("Pairing…") : qsTr("Pair")
                                                        color: nearbyRow.isPending
                                                            ? center.settings.accentColor
                                                            : nearbyArea.containsMouse
                                                                ? center.settings.textOnAccentColor
                                                                : center.settings.popupSecondaryTextColor
                                                        font.family: center.settings.popupFont.family
                                                        font.pixelSize: 11
                                                        font.weight: Font.Medium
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

                // ── CUSTOMIZE PAGE ───────────────────────────────
                // The panel's own settings: the profile, the banner, the
                // sections, the toggles and sliders, the tile colour —
                // everything saved into custom.json beside the widget.
                Item {
                    id: customizePage

                    width: pageHost.width
                    height: pageHost.height
                    clip: true
                    visible: opacity > 0.01
                    opacity: center.page === "customize" ? 1 : 0
                    x: center.page === "customize" ? 0 : 18

                    Behavior on opacity {
                        NumberAnimation { duration: center.settings.popupOpenDuration; easing.type: Easing.OutCubic }
                    }
                    Behavior on x {
                        NumberAnimation { duration: center.settings.popupOpenDuration; easing.type: Easing.OutCubic }
                    }

                    Flickable {
                        id: customizeScroll

                        anchors.fill: parent
                        clip: true
                        contentWidth: width
                        contentHeight: customizeColumn.implicitHeight + center.settings.scrollBottomMargin
                        boundsBehavior: Flickable.StopAtBounds

                        ScrollBar.vertical: ScrollBar {
                            policy: ScrollBar.AsNeeded
                        }

                        ColumnLayout {
                            id: customizeColumn

                            width: customizeScroll.width
                            spacing: 10

                            // ── SECTIONS ─────────────────────────
                            SectionCard {
                                title: qsTr("Sections")

                                Repeater {
                                    model: center.customizeSections

                                    delegate: RowLayout {
                                        id: sectionRow

                                        required property var modelData

                                        Layout.fillWidth: true
                                        spacing: 4

                                        Text {
                                            Layout.fillWidth: true
                                            text: center.sectionLabel(sectionRow.modelData.name)
                                            textFormat: Text.PlainText
                                            elide: Text.ElideRight
                                            color: sectionRow.modelData.on ? center.settings.popupTextColor : center.settings.popupTertiaryTextColor
                                            font: center.settings.popupSmallFont
                                        }

                                        IconButton {
                                            glyph: center.settings.icons.up
                                            iconSize: 11
                                            boxSize: 22
                                            tip: qsTr("Move up")
                                            enabled: sectionRow.modelData.on
                                            onClicked: center.moveSection(sectionRow.modelData.name, -1)
                                        }

                                        IconButton {
                                            glyph: center.settings.icons.down
                                            iconSize: 11
                                            boxSize: 22
                                            tip: qsTr("Move down")
                                            enabled: sectionRow.modelData.on
                                            onClicked: center.moveSection(sectionRow.modelData.name, 1)
                                        }

                                        PillSwitch {
                                            checked: sectionRow.modelData.on
                                            onToggled: center.setSectionVisible(sectionRow.modelData.name, checked)
                                        }
                                    }
                                }
                            }

                            // ── QUICK TOGGLES ────────────────────
                            SectionCard {
                                title: qsTr("Quick toggles")

                                Repeater {
                                    model: ["nightLight", "theme", "microphone", "dnd"]

                                    delegate: RowLayout {
                                        id: quickKind

                                        required property string modelData

                                        Layout.fillWidth: true
                                        spacing: 8

                                        Text {
                                            Layout.fillWidth: true
                                            text: modelData === "nightLight" ? qsTr("Night Light")
                                                : modelData === "microphone" ? qsTr("Microphone")
                                                : modelData === "dnd" ? qsTr("Do Not Disturb")
                                                : qsTr("Theme")
                                            color: center.settings.popupTextColor
                                            font: center.settings.popupSmallFont
                                        }

                                        PillSwitch {
                                            checked: center.effQuickToggles.indexOf(quickKind.modelData) !== -1
                                            onToggled: {
                                                custom.quickToggles = center.toggleInList(center.effQuickToggles, quickKind.modelData, checked)
                                                center.scheduleSave()
                                            }
                                        }
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Text {
                                        Layout.fillWidth: true
                                        text: qsTr("Tiles per row")
                                        color: center.settings.popupTextColor
                                        font: center.settings.popupSmallFont
                                    }

                                    Repeater {
                                        model: [2, 3, 4]

                                        delegate: Chip {
                                            required property int modelData

                                            text: `${modelData}`
                                            on: center.effToggleColumns === modelData

                                            onClicked: {
                                                custom.toggleColumns = modelData
                                                center.scheduleSave()
                                            }
                                        }
                                    }
                                }
                            }

                            // ── SOUND & DISPLAY ──────────────────
                            SectionCard {
                                title: qsTr("Sound & display")

                                Repeater {
                                    model: ["brightness", "volume"]

                                    delegate: RowLayout {
                                        id: sliderKind

                                        required property string modelData

                                        Layout.fillWidth: true
                                        spacing: 8

                                        Text {
                                            Layout.fillWidth: true
                                            text: modelData === "brightness" ? qsTr("Brightness") : qsTr("Volume")
                                            color: center.settings.popupTextColor
                                            font: center.settings.popupSmallFont
                                        }

                                        PillSwitch {
                                            checked: center.effSliders.indexOf(sliderKind.modelData) !== -1
                                            onToggled: {
                                                custom.sliders = center.toggleInList(center.effSliders, sliderKind.modelData, checked)
                                                center.scheduleSave()
                                            }
                                        }
                                    }
                                }
                            }

                            // ── STYLE ────────────────────────────
                            SectionCard {
                                title: qsTr("Style")

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 10

                                    Text {
                                        Layout.fillWidth: true
                                        text: qsTr("Wallpaper accent")
                                        color: center.settings.popupSecondaryTextColor
                                        font: center.settings.popupSmallFont
                                    }

                                    Rectangle {
                                        Layout.preferredWidth: 48
                                        Layout.preferredHeight: 26
                                        radius: 13
                                        color: center.settings.accentColor
                                        border.width: 1
                                        border.color: Qt.alpha(center.settings.textOnAccentColor, 0.35)
                                        Behavior on color { ColorAnimation { duration: 260 } }
                                    }

                                    Text {
                                        text: qsTr("Auto")
                                        color: center.settings.popupTertiaryTextColor
                                        font: center.settings.popupMetaFont
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Text {
                                        Layout.fillWidth: true
                                        text: qsTr("Everything back to config.yaml's defaults")
                                        color: center.settings.popupTertiaryTextColor
                                        font: center.settings.popupMetaFont
                                        wrapMode: Text.Wrap
                                    }

                                    Chip {
                                        text: qsTr("Reset")
                                        onClicked: {
                                            center.resetCustom()
                                        }
                                    }
                                }
                            }
                        }
                    }

                }

                // The little dropdown menus the header and sliders raise
                SourceMenu {
                    id: screenMenu

                    Instantiator {
                        model: screenBrightness.displays

                        delegate: SourceItem {
                            required property int monitor
                            required property string name
                            required property string subtitle

                            text: `${name} · ${subtitle}`
                            current: center.brightnessScreen !== "" ? subtitle === center.brightnessScreen : monitor === screenBrightness.monitor
                            onTriggered: center.brightnessScreen = monitor === screenBrightness.monitor ? "" : subtitle
                        }

                        onObjectAdded: (index, object) => screenMenu.insertItem(index, object as SourceItem)
                        onObjectRemoved: (index, object) => screenMenu.removeItem(object as SourceItem)
                    }
                }

                SourceMenu {
                    id: speakerMenu

                    Instantiator {
                        model: speakers.devices

                        delegate: SourceItem {
                            required property var modelData

                            text: modelData.name
                            current: modelData.current
                            onTriggered: speakers.setDevice(modelData.id)
                        }

                        onObjectAdded: (index, object) => speakerMenu.insertItem(index, object as SourceItem)
                        onObjectRemoved: (index, object) => speakerMenu.removeItem(object as SourceItem)
                    }
                }

                WidgetMenu {
                    id: powerMenu

                    MenuItem {
                        text: qsTr("Lock")
                        onTriggered: { drawer.close(); session.run("lock") }
                    }

                    MenuItem {
                        text: qsTr("Sleep")
                        onTriggered: { drawer.close(); session.run("sleep") }
                    }

                    MenuItem {
                        text: qsTr("Sign out")
                        onTriggered: { drawer.close(); session.run("signout") }
                    }

                    MenuSeparator {}

                    MenuItem {
                        text: qsTr("Restart")
                        onTriggered: { drawer.close(); session.run("restart") }
                    }

                    MenuItem {
                        text: qsTr("Shut down")
                        onTriggered: { drawer.close(); session.run("shutdown") }
                    }
                }
            }
        }
    }
}
