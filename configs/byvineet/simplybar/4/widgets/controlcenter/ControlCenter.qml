pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Shapes
import Yasb
import Yasb.Bar
import Yasb.Themes
import "../../layouts"
import "../bus"

// Minimal Quick Settings Control Center.
//
// A compact, high-contrast floating panel for Wi-Fi, Bluetooth, Volume,
// Brightness, Night Light, Theme, Microphone, Do Not Disturb and notifications.
// Network and Bluetooth device management remain in-panel custom pages.
// The panel uses the shared theme accent and stays above other windows.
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
        property string hotkey: ControlBus.controlCenterHotkey
        // "priority" or "alarms"
        property string dndMode: ControlBus.controlCenterDndMode
        // Source picker button at the end of brightness and volume sliders
        property bool sourceSelector: ControlBus.controlCenterSourceSelector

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
        property int popupWidth: ControlBus.controlCenterWidth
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
        property color onAccentColor: theme.colors.textOnAccent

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
        // popup tokens, so panels and popouts everywhere resolve the same
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.weight: theme.popup.font.weight
        popupFont.letterSpacing: theme.bar.font.letterSpacing
        popupFont.pixelSize: 13
        property font popupSmallFont
        popupSmallFont.family: theme.popup.font.family
        popupSmallFont.weight: theme.popup.font.weight
        popupSmallFont.letterSpacing: theme.bar.font.letterSpacing
        popupSmallFont.pixelSize: 12
        property font popupMetaFont
        popupMetaFont.family: theme.popup.font.family
        popupMetaFont.weight: theme.popup.font.weight
        popupMetaFont.letterSpacing: theme.bar.font.letterSpacing
        popupMetaFont.pixelSize: 10
        property font popupTitleFont
        popupTitleFont.family: theme.popup.font.family
        popupTitleFont.letterSpacing: theme.bar.font.letterSpacing
        popupTitleFont.pixelSize: 15
        popupTitleFont.weight: Font.DemiBold
        property font popupCardTitleFont
        popupCardTitleFont.family: theme.popup.font.family
        popupCardTitleFont.letterSpacing: theme.bar.font.letterSpacing
        popupCardTitleFont.pixelSize: 13
        popupCardTitleFont.weight: Font.DemiBold
        property font popupBigFont
        popupBigFont.family: theme.popup.font.family
        popupBigFont.letterSpacing: theme.bar.font.letterSpacing
        popupBigFont.pixelSize: 26
        popupBigFont.weight: Font.DemiBold

        property font popupIconFont
        popupIconFont.family: theme.popup.iconFont.family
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

    component Glyph: SbGlyph {
        theme: center.theme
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
            layer.enabled: thumbnailImage.status === Image.Ready
        }
    }

    component IconButton: SbIconButton {
        theme: center.theme
        cornerRadius: center.settings.pillRadius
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

        Behavior on color { ColorAnimation { duration: 80 } }
        Behavior on border.color { ColorAnimation { duration: 80 } }
        Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

        Glyph {
            anchors.centerIn: parent
            text: tog.glyph
            color: tog.on ? center.settings.onAccentColor : center.settings.popupSecondaryTextColor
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

    component SectionCard: Rectangle {
        id: sectionCard

        default property alias content: sectionColumn.data
        property string title: ""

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

        Behavior on color { ColorAnimation { duration: 80 } }
        Behavior on border.color { ColorAnimation { duration: 80 } }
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

    // Small action buttons used by the Power confirmation panel. Keep this
    // component local to ControlCenter.qml so it is available in this QML scope.
    component PowerActionButton: Rectangle {
        id: powerActionButton

        property string text: ""
        property bool primary: false
        signal clicked()

        implicitWidth: Math.max(76, powerActionLabel.implicitWidth + 24)
        implicitHeight: 32
        radius: 9
        color: primary
            ? (powerActionMouse.pressed
                ? Qt.darker(center.settings.accentColor, 1.10)
                : powerActionMouse.containsMouse
                    ? Qt.alpha(center.settings.accentColor, 0.92)
                    : center.settings.accentColor)
            : (powerActionMouse.pressed
                ? center.settings.popupPressedColor
                : powerActionMouse.containsMouse
                    ? center.settings.popupHoverColor
                    : center.settings.mainRaisedColor)
        border.width: primary ? 0 : 1
        border.color: center.settings.mainBorderColor

        Accessible.role: Accessible.Button
        Accessible.name: powerActionButton.text
        Accessible.onPressAction: powerActionButton.clicked()

        Behavior on color { ColorAnimation { duration: 140 } }
        Behavior on scale { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }

        Text {
            id: powerActionLabel
            anchors.centerIn: parent
            text: powerActionButton.text
            textFormat: Text.PlainText
            color: powerActionButton.primary
                ? center.settings.onAccentColor
                : center.settings.popupTextColor
            font.family: center.settings.popupFont.family
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }

        MouseArea {
            id: powerActionMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: powerActionButton.scale = 0.97
            onReleased: powerActionButton.scale = 1
            onCanceled: powerActionButton.scale = 1
            onClicked: powerActionButton.clicked()
        }
    }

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
                    ? Qt.alpha(center.settings.onAccentColor, 0.18)
                    : center.settings.mainRaisedColor
                border.width: connRow.on ? 0 : 1
                border.color: connRow.on ? "transparent" : center.settings.mainBorderColor

                Glyph {
                    anchors.centerIn: parent
                    text: connRow.glyph
                    color: connRow.on ? center.settings.onAccentColor : center.settings.mainMutedColor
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
                        color: connRow.on ? center.settings.onAccentColor : center.settings.popupTextColor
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
                    color: connRow.on ? Qt.alpha(center.settings.onAccentColor, 0.82) : center.settings.popupSecondaryTextColor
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
                color: sw.checked ? center.settings.onAccentColor : center.settings.popupTextColor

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
        Accessible.role: Accessible.Slider
        Accessible.name: level.label !== "" ? level.label : level.tip
        Accessible.description: level.description !== ""
            ? `${level.description}, ${Math.round(Math.max(0, Math.min(100, level.value)))} percent`
            : `${Math.round(Math.max(0, Math.min(100, level.value)))} percent`
        Accessible.onIncreaseAction: {
            if (level.active)
                level.moved(Math.min(100, level.value + 1))
        }
        Accessible.onDecreaseAction: {
            if (level.active)
                level.moved(Math.max(0, level.value - 1))
        }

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
                            color: Qt.alpha(center.settings.onAccentColor, 0.85)
                        }
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        text: `${Math.max(0, Math.min(100, level.value))}%`
                        color: level.value >= 84 && !level.dimmed
                            ? center.settings.onAccentColor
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

    // The page shown in the sidebar: main controls, device lists or Power.
    property string page: "main"
    property string pendingPowerAction: ""

    property string brightnessScreen: ""
    property int utilitiesPage: 0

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
    readonly property real maxPanelHeight: Math.max(420,
        bar.height - settings.sidebarTopClearance - 2 * settings.sidebarPadding)
    readonly property real panelHeight: ControlBus.controlCenterHeight <= 0
        ? Math.min(660, Math.max(500, maxPanelHeight))
        : Math.max(360, Math.min(maxPanelHeight, ControlBus.controlCenterHeight))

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

    readonly property bool effectiveWifiOn: ControlBus.wifiPendingState !== -1
        ? (ControlBus.wifiPendingState === 1)
        : wifi.enabled
    readonly property bool effectiveBtOn: ControlBus.btPendingState !== -1
        ? (ControlBus.btPendingState === 1)
        : bluetooth.radioOn

    function setWifiEnabled(next: bool) {
        ControlBus.setWifiPending(next)
        wifi.setEnabled(next)
        if (next) {
            ControlBus.requestWifiRefresh()
        }
    }

    function setBtEnabled(next: bool) {
        ControlBus.setBtPending(next)
        bluetooth.setRadio(next)
        if (next) {
            ControlBus.requestBtRefresh()
        }
    }

    function toggleWifiRadio() {
        setWifiEnabled(!effectiveWifiOn)
    }

    function toggleBtRadio() {
        setBtEnabled(!effectiveBtOn)
    }

    readonly property var notifGroups: {
        const list = notifCenter.notifications || []
        const muted = ControlBus.controlCenterMutedApps || []
        const cap = ControlBus.controlCenterMaxNotifs > 0 ? ControlBus.controlCenterMaxNotifs : 9999
        const byApp = {}
        const order = []
        let shownCount = 0
        for (let i = 0; i < list.length && shownCount < cap; i++) {
            const n = list[i]
            if (!n)
                continue
            const appId = n.appId || n.appName || "system"
            const appName = n.appName || appId
            if (muted.includes(String(appId).toLowerCase()) || muted.includes(String(appName).toLowerCase()))
                continue
            if (!byApp[appId]) {
                byApp[appId] = {
                    appId: appId,
                    appName: appName,
                    icon: n.icon || n.logo || "",
                    items: []
                }
                order.push(byApp[appId])
            }
            byApp[appId].items.push(n)
            shownCount++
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

    // Countdown and stopwatch live in the FocusTimers singleton: saved to
    // disk, and the same on every screen
    readonly property var countdown: FocusTimers.countdown
    readonly property var stopwatch: FocusTimers.stopwatch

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

    Connections {
        target: FocusTimers
        // One toast, however many screens show the panel
        function onCountdownFinished(minutes: int) {
            if (FocusTimers.widgets[0] === center)
                center.sendToast(qsTr("Timer finished"), qsTr("Your %1-minute timer is complete.").arg(minutes))
        }
    }

    // Keep the bar's timer badge in step
    Connections {
        target: center.countdown
        function onSecondsLeftChanged() { center.syncBusTimer() }
        function onRunningChanged() { center.syncBusTimer() }
        function onPausedChanged() { center.syncBusTimer() }
        function onDoneChanged() { center.syncBusTimer() }
    }

    Connections {
        target: center.stopwatch
        function onShownChanged() { center.syncBusTimer() }
        function onRunningChanged() { center.syncBusTimer() }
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
        if (ControlBus.wifiPendingState === 1 || wifi.enabled)
            return icons.wifi
        return icons.networkOffline
    }

    function wifiSubtitle(): string {
        if (!wifi.available)
            return qsTr("Unavailable")
        if (ControlBus.wifiPendingState === 1)
            return qsTr("Turning on…")
        if (ControlBus.wifiPendingState === 0)
            return qsTr("Turning off…")
        if (!wifi.enabled)
            return qsTr("Wi-Fi is off")
        const primary = network.primary
        if (primary.kind === "wifi")
            return primary.ssid !== "" ? primary.ssid : qsTr("Connected")
        if (wifi.scanning || wifi.connecting || ControlBus.wifiBurstTimer.running)
            return qsTr("Connecting…")
        return qsTr("Not connected")
    }

    function bluetoothSubtitle(): string {
        if (ControlBus.btPendingState === 1)
            return qsTr("Turning on…")
        if (ControlBus.btPendingState === 0)
            return qsTr("Turning off…")
        if (!bluetooth.radioOn)
            return qsTr("Bluetooth is off")
        const connected = bluetooth.connected || []
        return connected.length > 0 ? connected[0] : qsTr("No devices connected")
    }

    function findDisplay(monitorKey: string): var {
        for (let i = 0; i < displayRepeater.count; ++i) {
            const item = displayRepeater.itemAt(i)
            if (item && String(item.monitor) === monitorKey)
                return item
        }
        return null
    }

    function selectedBrightness(): int {
        if (center.brightnessScreen === "")
            return screenBrightness.brightness
        const display = findDisplay(center.brightnessScreen)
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

    function requestPowerAction(action: string): void {
        // Lock and Sleep are reversible session actions. Signing out or
        // powering down can interrupt work, so ask for one extra confirmation.
        if (["signout", "restart", "shutdown"].indexOf(action) !== -1) {
            pendingPowerAction = action
            return
        }
        drawer.close()
        session.run(action)
    }

    function powerActionTitle(action: string): string {
        switch (action) {
        case "signout": return qsTr("Sign out")
        case "restart": return qsTr("Restart")
        case "shutdown": return qsTr("Shut down")
        default: return qsTr("Power action")
        }
    }

    function powerActionMessage(action: string): string {
        switch (action) {
        case "signout": return qsTr("You'll be signed out of this Windows session. Save your work first.")
        case "restart": return qsTr("Windows will close open apps and restart this PC. Save your work first.")
        case "shutdown": return qsTr("Windows will close open apps and turn off this PC. Save your work first.")
        default: return ""
        }
    }

    function confirmPowerAction(): void {
        const action = pendingPowerAction
        pendingPowerAction = ""
        if (!action)
            return
        drawer.close()
        session.run(action)
    }

    // The whole edge opens the panel; nothing is drawn there. The trigger zone
    // starts below the top bar's thickness so the corner wheel zones keep working.
    implicitWidth: bar.width
    implicitHeight: bar.height

    // How far down the screen the strip's trigger zone starts
    property int hoverTopMargin: settings.sidebarTopClearance
    readonly property bool isWindowHost: ControlBus.primaryWindowHost === center

    Component.onCompleted: {
        ControlBus.registerWindowHost(center)
        ControlBus.registerMonitors(network, wifi, bluetooth, speakers)
        PomodoroTimer.attach(center)
        FocusTimers.attach(center)
        syncBusTimer()
        ControlBus.registerTheme(center.theme)
        if (ControlBus.matugenPalette)
            ControlBus.applyAppearanceToTheme(center.theme)
        if (center.isWindowHost && ControlBus.isFirstLaunch && !ControlBus.onboardingOpen)
            Qt.callLater(() => {
                if (center.isWindowHost && !ControlBus.onboardingOpen) {
                    center.onboardingRequested = true
                    if (onboardingLoader.item)
                        onboardingLoader.item.openWizard()
                }
            })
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
        ControlBus.unregisterWindowHost(center)
        ControlBus.unregisterTheme(center.theme)
        ControlBus.unregisterMonitors(network, wifi, bluetooth, speakers)
        PomodoroTimer.detach(center)
        FocusTimers.detach(center)
    }

    // THE SERVICES
    NetworkConnections { id: network }
    property bool _lastWifiEnabled: false
    property bool _lastBtRadioOn: false

    WifiNetworks {
        id: wifi
        watching: true
        onStateChanged: {
            ControlBus.clearWifiPendingIfMatched(enabled)
            if (enabled && !center._lastWifiEnabled)
                ControlBus.wifiBurstTimer.startBurst()
            center._lastWifiEnabled = enabled
            if (!connecting && error === "")
                center.wifiPasswordSsid = ""
        }
    }
    BluetoothMonitor {
        id: bluetooth
        watching: true
        onStateChanged: {
            ControlBus.clearBtPendingIfMatched(radioOn)
            if (radioOn && !center._lastBtRadioOn)
                ControlBus.btBurstTimer.startBurst()
            center._lastBtRadioOn = radioOn
        }
    }
    AudioOutput { id: speakers }
    DoNotDisturb { id: dnd }
    AudioInput { id: microphone }
    DisplayBrightness { id: screenBrightness; window: center.Window.window }

    Repeater {
        id: displayRepeater
        model: screenBrightness.displays
        delegate: Item {
            required property int monitor
            required property string name
            required property string subtitle
            required property int brightness
            visible: false
            width: 0
            height: 0
        }
    }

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
        if (center.brightnessScreen !== "") {
            const selected = center.findDisplay(center.brightnessScreen)
            return selected ? (selected.name || selected.subtitle || qsTr("Display")) : qsTr("Display")
        }
        const primary = center.findDisplay(String(screenBrightness.monitor))
            || (displayRepeater.count > 0 ? displayRepeater.itemAt(0) : null)
        if (primary)
            return primary.name || primary.subtitle || qsTr("Display")
        return qsTr("Display")
    }
    BatteryMonitor { id: battery }
    PowerSession { id: session }
    User { id: userProfile }
    WindowsTheme { id: winTheme }
    NotificationCenter { id: notifCenter }
    property bool clearingAllNotifs: false

    SequentialAnimation {
        id: clearAllNotifsAnim
        PauseAnimation {
            duration: 190 + Math.min(Math.max(0, center.notifGroups.length - 1), 4) * 35
        }
        ScriptAction {
            script: {
                if (typeof notifCenter.clearAll === "function") {
                    notifCenter.clearAll()
                } else {
                    const groups = center.notifGroups || []
                    for (let i = 0; i < groups.length; i++) {
                        if (groups[i] && groups[i].appId)
                            notifCenter.clearApp(groups[i].appId)
                    }
                }
                center.clearingAllNotifs = false
            }
        }
    }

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

    // Per-app audio session mixer
    readonly property bool hasNativeAppMixer: typeof speakers.refreshApps === "function" && speakers.apps !== undefined
    property bool mixerExpanded: false
    property bool appSliderDragging: false

    ListModel { id: appAudioModel }

    Connections {
        target: speakers
        function onAppsChanged(): void {
            if (center.hasNativeAppMixer && !center.appSliderDragging)
                center.syncAppAudioModel(speakers.apps)
        }
    }

    function formatAppName(raw: string): string {
        const clean = String(raw || "").trim()
        if (!clean)
            return qsTr("App")
        return clean.charAt(0).toUpperCase() + clean.slice(1)
    }

    function refreshAppMixer(): void {
        if (hasNativeAppMixer && !appSliderDragging)
            speakers.refreshApps()
    }

    function syncAppAudioModel(list): void {
        const arr = list ? Array.from(list) : []
        let sameOrder = (appAudioModel.count === arr.length)
        if (sameOrder) {
            for (let i = 0; i < arr.length; ++i) {
                const keyOrPid = arr[i].key !== undefined ? Number(arr[i].key) : Number(arr[i].pid)
                if (appAudioModel.get(i).appKey !== keyOrPid) {
                    sameOrder = false
                    break
                }
            }
        }
        if (sameOrder) {
            for (let i = 0; i < arr.length; ++i) {
                const item = arr[i]
                const cur = appAudioModel.get(i)
                const v = Math.max(0, Math.min(100, Number(item.volume) || 0))
                const m = Boolean(item.muted)
                const n = String(item.name || "")
                const ic = String(item.icon || "")
                if (cur.volume !== v) appAudioModel.setProperty(i, "volume", v)
                if (cur.muted !== m) appAudioModel.setProperty(i, "muted", m)
                if (cur.name !== n) appAudioModel.setProperty(i, "name", n)
                if (cur.icon !== ic) appAudioModel.setProperty(i, "icon", ic)
            }
            return
        }
        appAudioModel.clear()
        for (let i = 0; i < arr.length; ++i) {
            const item = arr[i]
            const keyOrPid = item.key !== undefined ? Number(item.key) : Number(item.pid)
            appAudioModel.append({
                appKey: keyOrPid,
                pid: Number(item.pid || 0),
                name: String(item.name || ""),
                volume: Math.max(0, Math.min(100, Number(item.volume) || 0)),
                muted: Boolean(item.muted),
                icon: String(item.icon || "")
            })
        }
    }

    function setAppVolume(appKey: int, vol: int): void {
        const clamped = Math.max(0, Math.min(100, Math.round(vol)))
        for (let i = 0; i < appAudioModel.count; ++i) {
            if (appAudioModel.get(i).appKey === appKey) {
                if (appAudioModel.get(i).volume === clamped)
                    return
                appAudioModel.setProperty(i, "volume", clamped)
                break
            }
        }
        if (hasNativeAppMixer)
            speakers.setAppVolume(appKey, clamped)
    }

    function toggleAppMute(appKey: int): void {
        let nextMute = false
        for (let i = 0; i < appAudioModel.count; ++i) {
            if (appAudioModel.get(i).appKey === appKey) {
                nextMute = !appAudioModel.get(i).muted
                appAudioModel.setProperty(i, "muted", nextMute)
                break
            }
        }
        if (hasNativeAppMixer)
            speakers.setAppMuted(appKey, nextMute)
    }

    Timer {
        id: mixerPollTimer
        interval: 2500
        repeat: true
        running: drawer.shown && center.mixerExpanded
        onTriggered: center.refreshAppMixer()
    }

    Hotkey {
        keys: ControlBus.controlCenterEnabled ? ControlBus.controlCenterHotkey.trim() : ""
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
            if (drawer.shown)
                ControlBus.setTargetScreen(center.Screen)
            if (drawer.shown) {
                session.refresh()
                nightLightReader.run()
                if (!countdown.running && !countdown.paused && !countdown.done)
                    countdown.reset()
            } else {
                speakerMenu.close()
                screenMenu.close()
                page = "main"
                center.pendingPowerAction = ""
                center.wifiPasswordSsid = ""
                center.wifiFilter = ""
                center.btFilter = ""
                center.mixerExpanded = false
            }
        }
    }

    // anywhere on it grows the panel out of the edge; a click pins it open
    Item {
        anchors.left: parent.left
        anchors.right: parent.right
        y: center.hoverTopMargin
        height: Math.max(0, parent.height - center.hoverTopMargin)
        visible: ControlBus.edgeTriggerActive(ControlBus.controlCenterEdgeScreen, center.Screen)

        // Subtle right-edge peek pill so the 2px trigger is discoverable
        Rectangle {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: 2
            height: zoneHover.hovered || drawer.shown ? 56 : 36
            radius: 1
            color: (zoneHover.hovered || drawer.shown) ? center.settings.accentColor : center.settings.popupTextColor
            opacity: (zoneHover.hovered || drawer.shown) ? 0.90 : 0.24
            Behavior on height { NumberAnimation { duration: ControlBus.motionHoverDuration; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: ControlBus.motionHoverDuration; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: ControlBus.motionHoverDuration } }
        }

        // Hover opens the panel without taking the keyboard; it stays while the
        // pointer rests on the strip (drawer.keepOpen) or on the panel itself
        HoverHandler {
            id: zoneHover
            onHoveredChanged: if (hovered && ControlBus.controlCenterOpenOnHover) drawer.open(false)
        }

        // A click pins the panel for typing; a click while pinned closes it
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: center.toggleDrawer()
        }
    }

    property bool onboardingRequested: false
    property bool settingsRequested: false
    property string pendingSettingsPage: ""

    Loader {
        id: onboardingLoader
        active: center.isWindowHost && center.onboardingRequested
        sourceComponent: OnboardingWindow {
            theme: center.theme
        }
        onLoaded: {
            if (item && !ControlBus.onboardingOpen)
                item.openWizard()
        }
    }

    Loader {
        id: settingsLoader
        active: center.isWindowHost && center.settingsRequested
        sourceComponent: SettingsWindow {
            theme: center.theme
        }
        onLoaded: {
            if (item && center.pendingSettingsPage.length > 0) {
                item.openPage(center.pendingSettingsPage)
                center.pendingSettingsPage = ""
            }
        }
    }

    Connections {
        target: ControlBus
        function onOpenOnboardingRequested() {
            if (!center.isWindowHost || ControlBus.onboardingOpen)
                return
            if (!center.onboardingRequested)
                center.onboardingRequested = true
            else if (onboardingLoader.item)
                onboardingLoader.item.openWizard()
        }
        function onOpenSettingsRequested(page) {
            if (!center.isWindowHost)
                return
            const targetPage = page || "general"
            if (!center.settingsRequested) {
                center.pendingSettingsPage = targetPage
                center.settingsRequested = true
            } else if (settingsLoader.item) {
                settingsLoader.item.openPage(targetPage)
            }
        }
    }

    IslandDrawer {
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
        stayVisibleOnFocusLoss: ControlBus.controlCenterStayOpen
        keepOpen: zoneHover.hovered || speakerMenu.visible || screenMenu.visible

        Item {
            id: surface

            implicitWidth: center.settings.popupWidth
            implicitHeight: center.panelHeight
            palette.active.accent: center.settings.accentColor
            palette.inactive.accent: center.settings.accentColor

            // THE PAGES
            // The panel's content cross-fades and slides between the main
            // stack and the Wi-Fi and Bluetooth pages, which open inside
            // the panel instead of a popup of their own.
            Item {
                id: pageHost

                anchors.fill: parent

                // MAIN PAGE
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

                    // THE SCROLLING STACK
                    // The sections stack in the order the settings ask
                    // for (the built-in order); when they outgrow the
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

                            // User profile header + Settings + Power
                            RowLayout {
                                Layout.fillWidth: true
                                Layout.leftMargin: 3
                                Layout.rightMargin: 3
                                Layout.topMargin: 6
                                spacing: 9

                                readonly property bool showUser: ControlBus.controlCenterShowUserCard
                                    && (ControlBus.controlCenterShowUserAvatar
                                        || ControlBus.controlCenterShowUserName
                                        || ControlBus.controlCenterShowUserEmail)

                                Rectangle {
                                    visible: ControlBus.controlCenterShowUserCard && ControlBus.controlCenterShowUserAvatar
                                    Layout.preferredWidth: 36
                                    Layout.preferredHeight: 36
                                    radius: 18
                                    color: Qt.alpha(center.settings.accentColor, 0.14)
                                    border.width: 1
                                    border.color: center.settings.mainBorderColor

                                    CircularThumbnail {
                                        id: userAvatarThumb
                                        anchors.fill: parent
                                        anchors.margins: 1
                                        source: userProfile.picture || ""
                                    }

                                    SbGlyph {
                                        theme: center.theme
                                        anchors.centerIn: parent
                                        visible: !userAvatarThumb.ready
                                        text: "person"
                                        color: center.settings.accentColor
                                        font.pixelSize: 18
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    visible: parent.showUser && (ControlBus.controlCenterShowUserName || ControlBus.controlCenterShowUserEmail)
                                    spacing: 1

                                    Text {
                                        Layout.fillWidth: true
                                        visible: ControlBus.controlCenterShowUserName
                                        text: userProfile.name || qsTr("User")
                                        textFormat: Text.PlainText
                                        color: center.settings.popupTextColor
                                        font: center.settings.popupCardTitleFont
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        visible: ControlBus.controlCenterShowUserEmail && text !== ""
                                        text: userProfile.email || userProfile.accountType || ""
                                        textFormat: Text.PlainText
                                        color: center.settings.popupSecondaryTextColor
                                        font.family: center.settings.popupFont.family
                                        font.pixelSize: 11
                                        elide: Text.ElideRight
                                    }
                                }

                                Item {
                                    Layout.fillWidth: true
                                    visible: !parent.showUser || (!ControlBus.controlCenterShowUserName && !ControlBus.controlCenterShowUserEmail)
                                }

                                IconButton {
                                    glyph: center.settings.icons.settings
                                    iconSize: 15
                                    boxSize: 28
                                    cornerRadius: 14
                                    tip: qsTr("Settings")
                                    onClicked: {
                                        drawer.close()
                                        ControlBus.openSettingsOn("general", center.Screen)
                                    }
                                }

                                IconButton {
                                    id: headerPower
                                    glyph: center.settings.icons.power
                                    iconSize: 15
                                    boxSize: 28
                                    cornerRadius: 14
                                    tip: qsTr("Power")
                                    onClicked: {
                                        center.pendingPowerAction = ""
                                        center.showPage("power")
                                    }
                                }
                            }

                            // The panel is intentionally limited to daily-use controls.
                            Repeater {
                                model: ["connectivity", "sliders", "toggles", "utilities", "notifications"]

                                delegate: ColumnLayout {
                                    id: sectionDelegate
                                    required property string modelData
                                    required property int index
                                    Layout.fillWidth: true
                                    visible: sectionDelegate.modelData !== "toggles" || ControlBus.controlCenterQuickTiles.length > 0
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
                                            onClicked: {
                                                if (!center.clearingAllNotifs && notifCenter.notifications.length > 0) {
                                                    center.clearingAllNotifs = true
                                                    clearAllNotifsAnim.restart()
                                                }
                                            }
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

                    // CONNECTIONS — paired radio cards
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

                    Component {
                        id: togglesSection

                        SectionCard {

                            GridLayout {
                                Layout.fillWidth: true
                                columns: Math.max(1, Math.min(5, ControlBus.controlCenterQuickTiles.length))
                                columnSpacing: 10
                                rowSpacing: 12

                                Repeater {
                                    model: ControlBus.controlCenterQuickTiles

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

                    // SOUND & DISPLAY — paired wallpaper-accent sliders
                    Component {
                        id: slidersSection

                        SectionCard {
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 10

                                LevelRow {
                                    glyph: center.settings.icons.brightness
                                    tip: qsTr("Brightness")
                                    label: qsTr("Brightness")
                                    description: screenBrightness.displays.count > 1 ? center.currentBrightnessName : ""
                                    value: center.selectedBrightness()
                                    active: screenBrightness.available
                                    onMoved: value => {
                                        if (center.brightnessScreen === "") {
                                            screenBrightness.setBrightness(value)
                                        } else {
                                            const display = center.findDisplay(center.brightnessScreen)
                                            if (display)
                                                screenBrightness.setDisplayBrightness(display.monitor, value)
                                        }
                                    }
                                    selectable: screenBrightness.displays.count > 1
                                    selectorTip: qsTr("Choose display")
                                    onSelectorClicked: button => center.toggleMenu(screenMenu, button)
                                }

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

                                // Per-app volume mixer
                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 34
                                    radius: center.settings.pillRadius
                                    color: center.mixerExpanded
                                        ? Qt.alpha(center.settings.accentColor, center.theme.dark ? 0.14 : 0.10)
                                        : (mixerHeaderArea.containsMouse ? center.settings.controlHoverColor : center.settings.mainRaisedColor)
                                    border.width: 1
                                    border.color: center.mixerExpanded
                                        ? Qt.alpha(center.settings.accentColor, 0.35)
                                        : center.settings.mainBorderColor

                                    Behavior on color { ColorAnimation { duration: ControlBus.motionHoverDuration } }
                                    Behavior on border.color { ColorAnimation { duration: ControlBus.motionHoverDuration } }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 12
                                        anchors.rightMargin: 10
                                        spacing: 8

                                        Glyph {
                                            text: "tune"
                                            color: center.mixerExpanded ? center.settings.accentColor : center.settings.popupSecondaryTextColor
                                            font.pixelSize: 15
                                            Behavior on color { ColorAnimation { duration: ControlBus.motionHoverDuration } }
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: qsTr("App Volume Mixer")
                                            color: center.settings.popupTextColor
                                            font.family: center.settings.popupFont.family
                                            font.pixelSize: 12
                                            font.weight: Font.Medium
                                        }

                                        Rectangle {
                                            visible: appAudioModel.count > 0
                                            implicitWidth: countLabel.implicitWidth + 12
                                            implicitHeight: 18
                                            radius: 9
                                            color: Qt.alpha(center.settings.accentColor, center.theme.dark ? 0.20 : 0.14)

                                            Text {
                                                id: countLabel
                                                anchors.centerIn: parent
                                                text: String(appAudioModel.count)
                                                color: center.settings.accentColor
                                                font.family: center.settings.popupFont.family
                                                font.pixelSize: 10
                                                font.weight: Font.DemiBold
                                            }
                                        }

                                        Glyph {
                                            text: center.settings.icons.chevron
                                            color: center.settings.popupTertiaryTextColor
                                            font.pixelSize: 16
                                            rotation: center.mixerExpanded ? 90 : 0
                                            Behavior on rotation {
                                                NumberAnimation {
                                                    duration: ControlBus.motionSpatialDuration
                                                    easing.type: Easing.BezierSpline
                                                    easing.bezierCurve: ControlBus.motionSpatialCurve
                                                }
                                            }
                                        }
                                    }

                                    MouseArea {
                                        id: mixerHeaderArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            center.mixerExpanded = !center.mixerExpanded
                                            if (center.mixerExpanded)
                                                center.refreshAppMixer()
                                        }
                                    }
                                }

                                Item {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: center.mixerExpanded ? mixerContent.implicitHeight : 0
                                    visible: Layout.preferredHeight > 0.5
                                    opacity: center.mixerExpanded ? 1 : 0
                                    clip: true

                                    Behavior on Layout.preferredHeight {
                                        NumberAnimation {
                                            duration: ControlBus.motionSpatialDuration
                                            easing.type: Easing.BezierSpline
                                            easing.bezierCurve: ControlBus.motionSpatialCurve
                                        }
                                    }
                                    Behavior on opacity {
                                        NumberAnimation { duration: ControlBus.motionFadeDuration; easing.type: Easing.OutCubic }
                                    }

                                    ColumnLayout {
                                        id: mixerContent
                                        width: parent.width
                                        spacing: 8

                                        Text {
                                            Layout.fillWidth: true
                                            Layout.topMargin: 4
                                            Layout.bottomMargin: 4
                                            visible: appAudioModel.count === 0
                                            text: qsTr("No active audio apps")
                                            color: center.settings.popupTertiaryTextColor
                                            font.family: center.settings.popupFont.family
                                            font.pixelSize: 11
                                            horizontalAlignment: Text.AlignHCenter
                                        }

                                        Repeater {
                                            model: appAudioModel
                                            delegate: RowLayout {
                                                id: appRow
                                                required property int appKey
                                                required property int pid
                                                required property string name
                                                required property int volume
                                                required property bool muted
                                                required property string icon
                                                readonly property int vol: Math.max(0, Math.min(100, appRow.volume))
                                                readonly property bool isMuted: appRow.muted
                                                Layout.fillWidth: true
                                                spacing: 10

                                                Rectangle {
                                                    Layout.preferredWidth: 34
                                                    Layout.preferredHeight: 34
                                                    radius: 17
                                                    color: !appRow.isMuted
                                                        ? Qt.alpha(center.settings.accentColor, center.theme.dark ? 0.18 : 0.14)
                                                        : center.settings.mainRaisedColor
                                                    border.width: 1
                                                    border.color: !appRow.isMuted
                                                        ? Qt.alpha(center.settings.accentColor, 0.32)
                                                        : center.settings.mainBorderColor

                                                    Behavior on color { ColorAnimation { duration: ControlBus.motionHoverDuration } }

                                                    Image {
                                                        anchors.centerIn: parent
                                                        width: 18
                                                        height: 18
                                                        visible: appRow.icon !== "" && !appRow.isMuted && status === Image.Ready
                                                        source: appRow.icon
                                                        smooth: true
                                                        mipmap: true
                                                    }

                                                    IconButton {
                                                        anchors.fill: parent
                                                        glyph: (appRow.icon !== "" && !appRow.isMuted)
                                                            ? ""
                                                            : (appRow.isMuted ? center.settings.icons.volumeMuted : center.settings.icons.volume2)
                                                        iconSize: 16
                                                        boxSize: 34
                                                        cornerRadius: 17
                                                        tip: appRow.isMuted ? qsTr("Unmute app") : qsTr("Mute app")
                                                        iconColor: appRow.isMuted
                                                            ? center.settings.popupTertiaryTextColor
                                                            : center.settings.accentColor
                                                        onClicked: center.toggleAppMute(appRow.appKey)
                                                    }
                                                }

                                                Item {
                                                    id: appTrack
                                                    Layout.fillWidth: true
                                                    Layout.preferredHeight: 34

                                                    Rectangle {
                                                        anchors.fill: parent
                                                        radius: 17
                                                        color: center.settings.mainTrackColor
                                                        border.width: 1
                                                        border.color: center.settings.mainBorderColor
                                                        clip: true

                                                        Rectangle {
                                                            id: appFill
                                                            anchors.left: parent.left
                                                            anchors.top: parent.top
                                                            anchors.bottom: parent.bottom
                                                            readonly property real clamped: appRow.vol / 100
                                                            width: clamped <= 0 ? 0 : Math.min(parent.width, Math.max(parent.height * 0.55, parent.width * clamped))
                                                            radius: 17
                                                            color: appRow.isMuted
                                                                ? center.settings.popupTertiaryTextColor
                                                                : center.settings.accentColor

                                                            Behavior on width {
                                                                enabled: !appSliderArea.pressed
                                                                NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
                                                            }
                                                            Behavior on color { ColorAnimation { duration: ControlBus.motionHoverDuration } }

                                                            Rectangle {
                                                                anchors.right: parent.right
                                                                anchors.rightMargin: 6
                                                                anchors.verticalCenter: parent.verticalCenter
                                                                visible: parent.width >= 20
                                                                width: 4
                                                                height: 14
                                                                radius: 2
                                                                color: Qt.alpha(center.settings.onAccentColor, 0.85)
                                                            }
                                                        }

                                                        RowLayout {
                                                            anchors.fill: parent
                                                            anchors.leftMargin: 14
                                                            anchors.rightMargin: 14
                                                            spacing: 8

                                                            Text {
                                                                Layout.fillWidth: true
                                                                text: center.formatAppName(appRow.name)
                                                                color: !appRow.isMuted && appRow.vol >= 24
                                                                    ? center.settings.onAccentColor
                                                                    : center.settings.popupTextColor
                                                                font.family: center.settings.popupFont.family
                                                                font.pixelSize: 11
                                                                font.weight: Font.DemiBold
                                                                elide: Text.ElideRight
                                                                Behavior on color { ColorAnimation { duration: ControlBus.motionHoverDuration } }
                                                            }

                                                            Text {
                                                                text: appRow.isMuted ? qsTr("Muted") : `${appRow.vol}%`
                                                                color: !appRow.isMuted && appRow.vol >= 84
                                                                    ? center.settings.onAccentColor
                                                                    : center.settings.popupSecondaryTextColor
                                                                font.family: center.settings.popupFont.family
                                                                font.pixelSize: 11
                                                                font.weight: Font.DemiBold
                                                            }
                                                        }
                                                    }

                                                    MouseArea {
                                                        id: appSliderArea
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        function pushPos(mx) {
                                                            if (width <= 0) return
                                                            const pct = Math.round(Math.max(0, Math.min(1, mx / width)) * 100)
                                                            center.setAppVolume(appRow.appKey, pct)
                                                        }
                                                        onPressed: mouse => {
                                                            center.appSliderDragging = true
                                                            pushPos(mouse.x)
                                                        }
                                                        onPositionChanged: mouse => { if (pressed) pushPos(mouse.x) }
                                                        onReleased: center.appSliderDragging = false
                                                        onCanceled: center.appSliderDragging = false
                                                        onWheel: wheel => {
                                                            wheel.accepted = true
                                                            const step = wheel.angleDelta.y > 0 ? 4 : -4
                                                            center.setAppVolume(appRow.appKey, appRow.vol + step)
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

                    // FOCUS & TIME — Pomodoro, Timer, Stopwatch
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
                                                color: tabPill.active ? center.settings.onAccentColor : center.settings.popupSecondaryTextColor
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

                                // Pomodoro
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

                                // 1: Countdown Timer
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
                                                        color: center.settings.onAccentColor
                                                        font.pixelSize: 16
                                                    }

                                                    Text {
                                                        anchors.verticalCenter: parent.verticalCenter
                                                        text: countdown.running ? qsTr("Pause") : (countdown.paused ? qsTr("Resume") : qsTr("Start Timer"))
                                                        color: center.settings.onAccentColor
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

                                // 2: Stopwatch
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
                                                        color: center.settings.onAccentColor
                                                        font.pixelSize: 16
                                                    }

                                                    Text {
                                                        anchors.verticalCenter: parent.verticalCenter
                                                        text: stopwatch.running ? qsTr("Stop") : (stopwatch.shown > 0 ? qsTr("Resume") : qsTr("Start"))
                                                        color: center.settings.onAccentColor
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

                    // NOTIFICATIONS — the centre, grouped by app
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
                                            required property int index
                                            property bool dismissing: false
                                            property real dismissProgress: 0.0
                                            property real clearAllProgress: 0.0
                                            readonly property real activeProgress: Math.max(dismissProgress, clearAllProgress)

                                            Layout.fillWidth: true
                                            implicitHeight: Math.max(0, (groupColumn.implicitHeight + 16) * (1 - activeProgress))
                                            clip: true
                                            radius: 18
                                            color: center.settings.controlColor
                                            opacity: 1 - activeProgress
                                            transform: Translate { x: appGroup.activeProgress * 36 }

                                            SequentialAnimation {
                                                id: groupClearAllAnim
                                                running: center.clearingAllNotifs && !appGroup.dismissing
                                                PauseAnimation { duration: Math.min(appGroup.index, 4) * 35 }
                                                NumberAnimation {
                                                    target: appGroup
                                                    property: "clearAllProgress"
                                                    to: 1.0
                                                    duration: 180
                                                    easing.type: Easing.OutCubic
                                                }
                                            }

                                            SequentialAnimation {
                                                id: groupDismissAnim
                                                NumberAnimation {
                                                    target: appGroup
                                                    property: "dismissProgress"
                                                    to: 1.0
                                                    duration: 180
                                                    easing.type: Easing.OutCubic
                                                }
                                                ScriptAction {
                                                    script: notifCenter.clearApp(appGroup.modelData.appId)
                                                }
                                            }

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
                                                        glyph: "notifications_off"
                                                        iconSize: 12
                                                        boxSize: 22
                                                        tip: qsTr("Mute notifications from %1").arg(appGroup.modelData.appName)
                                                        onClicked: ControlBus.muteNotifApp(appGroup.modelData.appName)
                                                    }

                                                    IconButton {
                                                        glyph: center.settings.icons.cancel
                                                        iconSize: 11
                                                        boxSize: 22
                                                        tip: qsTr("Dismiss all from %1").arg(appGroup.modelData.appName)
                                                        onClicked: {
                                                            if (!appGroup.dismissing) {
                                                                appGroup.dismissing = true
                                                                groupDismissAnim.restart()
                                                            }
                                                        }
                                                    }
                                                }

                                                Repeater {
                                                    model: appGroup.modelData.items

                                                    delegate: Rectangle {
                                                        id: notifItem

                                                        required property var modelData
                                                        property bool dismissing: false
                                                        property real dismissProgress: 0.0

                                                        Layout.fillWidth: true
                                                        implicitHeight: Math.max(0, (notifRow.implicitHeight + 12) * (1 - dismissProgress))
                                                        clip: true
                                                        radius: 10
                                                        color: notifHover.hovered ? center.settings.popupHoverColor : "transparent"
                                                        opacity: 1 - dismissProgress
                                                        transform: Translate { x: notifItem.dismissProgress * 28 }

                                                        SequentialAnimation {
                                                            id: itemDismissAnim
                                                            NumberAnimation {
                                                                target: notifItem
                                                                property: "dismissProgress"
                                                                to: 1.0
                                                                duration: 160
                                                                easing.type: Easing.OutCubic
                                                            }
                                                            ScriptAction {
                                                                script: notifCenter.dismiss(notifItem.modelData.id)
                                                            }
                                                        }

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
                                                                visible: notifLogo.status !== Image.Error && notifItem.modelData.logo !== undefined && notifItem.modelData.logo !== ""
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
                                                                onClicked: {
                                                                    if (!notifItem.dismissing) {
                                                                        notifItem.dismissing = true
                                                                        itemDismissAnim.restart()
                                                                    }
                                                                }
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

                // POWER PAGE
                // A full in-panel power surface replaces the tiny menu popup.
                PowerPage {
                    center: center
                    pageHost: pageHost
                    session: session
                    drawer: drawer
                }

                WifiPage {
                    center: center
                    pageHost: pageHost
                    wifi: wifi
                    network: network
                }

                BluetoothPage {
                    center: center
                    pageHost: pageHost
                    bluetooth: bluetooth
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
                            current: center.brightnessScreen !== "" ? String(monitor) === center.brightnessScreen : monitor === screenBrightness.monitor
                            onTriggered: center.brightnessScreen = monitor === screenBrightness.monitor ? "" : String(monitor)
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

            }
        }
    }
}
