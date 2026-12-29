pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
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
        property string chevronDown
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

        // Countdown timer — the offered chips, in minutes
        property var timerPresets: [5, 10, 15, 25, 45, 60]
        // Offered while a countdown is under way, in minutes
        property var timerExtensions: [1, 5, 10, 30]
        // Pomodoro defaults (read by PomodoroTimer singleton)
        property int focusMinutes: 25
        property int shortBreakMinutes: 5
        property int longBreakMinutes: 15
        property int sessionsBeforeLongBreak: 4

        // The breath the scrolling stack keeps above the panel's bottom
        // edge, so nothing ever feels cut off by it
        property int scrollBottomMargin: 8
        // Keep the notification list compact; the main stack owns scrolling.
        property int notificationsMaxHeight: 220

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
            chevronDown: "keyboard_arrow_down"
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

        property int tileRadius: 18
        property int cardRadius: 20
        property int pillRadius: 14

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
        property string tipDetail: ""

        signal toggled

        implicitWidth: 54
        implicitHeight: 50
        radius: tog.on ? 16 : height / 2
        color: tog.on
            ? center.settings.accentColor
            : togArea.containsMouse
                ? center.settings.controlHoverColor
                : center.settings.mainRaisedColor
        border.width: 1
        border.color: tog.on ? Qt.alpha(center.settings.accentColor, 0.72) : center.settings.mainBorderColor
        scale: togArea.pressed ? 0.92 : togArea.containsMouse ? 1.04 : 1

        Behavior on radius { NumberAnimation { duration: ControlBus.ms(260); easing.type: Easing.OutCubic } }

        Accessible.role: Accessible.CheckBox
        Accessible.name: tog.tip
        Accessible.checked: tog.on
        Accessible.onPressAction: tog.toggled()

        Behavior on color { ColorAnimation { duration: ControlBus.ms(200) } }
        Behavior on border.color { ColorAnimation { duration: ControlBus.ms(200) } }
        Behavior on scale { NumberAnimation { duration: ControlBus.ms(240); easing.type: Easing.OutBack } }

        Glyph {
            anchors.centerIn: parent
            text: tog.glyph
            color: tog.on ? center.settings.onAccentColor : center.settings.popupSecondaryTextColor
            font.pixelSize: 20
            Behavior on color { ColorAnimation { duration: ControlBus.ms(180) } }
        }

        MouseArea {
            id: togArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: tog.toggled()
        }

        SbToolTip {
            theme: center.theme
            title: tog.tip
            detail: tog.tipDetail
            visible: togArea.containsMouse && !togArea.pressed && !ControlBus.arrangeMode
        }
    }

    component SectionCard: Rectangle {
        id: sectionCard

        default property alias content: sectionColumn.data
        property string title: ""
        property int inset: 14

        Layout.fillWidth: true
        Layout.leftMargin: 12
        Layout.rightMargin: 12
        radius: center.settings.cardRadius
        color: center.settings.popupCardColor
        border.width: 1
        border.color: center.settings.popupCardBorderColor
        implicitHeight: sectionColumn.implicitHeight + (sectionCard.title !== "" ? 56 : sectionCard.inset * 2)

        Text {
            visible: sectionCard.title !== ""
            x: 16
            y: 14
            text: sectionCard.title
            textFormat: Text.PlainText
            color: center.settings.popupTextColor
            font: center.settings.popupCardTitleFont
        }

        ColumnLayout {
            id: sectionColumn
            x: sectionCard.inset
            y: sectionCard.title !== "" ? 42 : sectionCard.inset
            width: sectionCard.width - 2 * sectionCard.inset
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
        radius: height / 2
        color: chip.on
            ? Qt.alpha(center.settings.accentColor, center.theme.dark ? 0.20 : 0.12)
            : center.settings.mainRaisedColor
        border.width: 1
        border.color: chip.on ? Qt.alpha(center.settings.accentColor, 0.32) : center.settings.mainBorderColor
        scale: chipArea.pressed ? 0.96 : 1

        Behavior on color { ColorAnimation { duration: ControlBus.ms(80) } }
        Behavior on border.color { ColorAnimation { duration: ControlBus.ms(80) } }
        Behavior on scale { NumberAnimation { duration: ControlBus.ms(110); easing.type: Easing.OutCubic } }

        Text {
            id: chipLabel
            anchors.centerIn: parent
            text: chip.text
            textFormat: Text.PlainText
            color: chip.on ? center.settings.accentColor : center.settings.popupSecondaryTextColor
            font.family: center.settings.popupFont.family
            font.pixelSize: ControlBus.fs(11)
            font.weight: chip.on ? Font.DemiBold : Font.Medium
            Behavior on color { ColorAnimation { duration: ControlBus.ms(160) } }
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
        radius: height / 2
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

        Behavior on color { ColorAnimation { duration: ControlBus.ms(140) } }
        Behavior on scale { NumberAnimation { duration: ControlBus.ms(100); easing.type: Easing.OutCubic } }

        Text {
            id: powerActionLabel
            anchors.centerIn: parent
            text: powerActionButton.text
            textFormat: Text.PlainText
            color: powerActionButton.primary
                ? center.settings.onAccentColor
                : center.settings.popupTextColor
            font.family: center.settings.popupFont.family
            font.pixelSize: ControlBus.fs(12)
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

    // Bento radio tile: the icon chip carries the on state
    component ConnectivityRow: Rectangle {
        id: connRow

        property string glyph
        property string title
        property string subtitle
        property bool on: false
        property bool canQuickToggle: true

        signal opened
        signal quickToggled
        signal menuRequested

        Layout.fillWidth: true
        radius: center.settings.cardRadius
        color: connArea.pressed ? center.settings.popupPressedColor
            : connArea.containsMouse ? center.settings.mainRaisedColor
            : center.settings.mainCardColor
        border.width: 1
        border.color: center.settings.mainBorderColor
        scale: connArea.pressed ? 0.985 : 1

        Accessible.role: Accessible.Button
        Accessible.name: `${title}, ${on ? qsTr("On") : qsTr("Off")}, ${subtitle}`
        Accessible.onPressAction: connRow.opened()

        Behavior on color { ColorAnimation { duration: ControlBus.ms(160) } }
        Behavior on scale { NumberAnimation { duration: ControlBus.ms(110); easing.type: Easing.OutCubic } }

        MouseArea {
            id: connArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: mouse => mouse.button === Qt.RightButton ? connRow.menuRequested() : connRow.opened()
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 13
            anchors.rightMargin: 10
            spacing: 12

            Rectangle {
                Layout.preferredWidth: 40
                Layout.preferredHeight: 40
                radius: 14
                color: connRow.on ? center.settings.accentColor : center.settings.mainRaisedColor

                Behavior on color { ColorAnimation { duration: ControlBus.ms(160) } }

                Glyph {
                    anchors.centerIn: parent
                    text: connRow.glyph
                    color: connRow.on ? center.settings.onAccentColor : center.settings.mainMutedColor
                    font.pixelSize: 20
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: connRow.canQuickToggle
                    cursorShape: connRow.canQuickToggle ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: connRow.quickToggled()
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    text: connRow.title
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: center.settings.popupTextColor
                    font.family: center.settings.popupFont.family
                    font.pixelSize: ControlBus.fs(13)
                    font.weight: Font.DemiBold
                }

                Text {
                    Layout.fillWidth: true
                    text: connRow.subtitle
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: center.settings.popupSecondaryTextColor
                    font.family: center.settings.popupFont.family
                    font.pixelSize: ControlBus.fs(11)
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

    // Brightness or volume level, as a tall bar or a wide one
    component LevelBar: Item {
        id: level

        property string glyph
        property string tip
        property int value: 0
        property bool active: true
        property bool dimmed: false
        property bool glyphButton: false
        property bool vertical: false

        signal moved(int value)
        signal glyphClicked

        readonly property int clamped: Math.max(0, Math.min(100, value))
        readonly property real corner: vertical ? 20 : 18
        // Length of the fill along the bar, exactly proportional to the level
        readonly property real fillLength: (vertical ? height : width) * clamped / 100

        implicitWidth: vertical ? 64 : 200
        implicitHeight: vertical ? center.radioHeight * 2 + 9 : center.compact ? 38 : 44
        Layout.fillWidth: true
        opacity: active ? 1 : 0.5

        Accessible.role: Accessible.Slider
        Accessible.name: tip
        Accessible.description: `${clamped} percent`
        Accessible.onIncreaseAction: if (active) moved(Math.min(100, clamped + 1))
        Accessible.onDecreaseAction: if (active) moved(Math.max(0, clamped - 1))

        Rectangle {
            anchors.fill: parent
            radius: level.corner
            color: center.settings.mainRaisedColor
        }

        // Icon over the empty part of the bar
        Glyph {
            x: level.vertical ? (level.width - width) / 2 : 24 - width / 2
            y: level.vertical ? level.height - 30 - height / 2 : (level.height - height) / 2
            text: level.glyph
            font.pixelSize: 20
            color: center.settings.popupTextColor
        }

        // A window onto a full-size shape: low levels stay distinct and the
        // corners still follow the track
        Item {
            y: level.vertical ? level.height - height : 0
            width: level.vertical ? level.width : level.fillLength
            height: level.vertical ? level.fillLength : level.height
            clip: true

            Behavior on width {
                enabled: !levelArea.pressed && !level.vertical
                NumberAnimation { duration: ControlBus.ms(220); easing.type: Easing.OutCubic }
            }
            Behavior on height {
                enabled: !levelArea.pressed && level.vertical
                NumberAnimation { duration: ControlBus.ms(220); easing.type: Easing.OutCubic }
            }

            Rectangle {
                y: level.vertical ? parent.height - height : 0
                width: level.width
                height: level.height
                radius: level.corner
                color: level.dimmed ? center.settings.popupTertiaryTextColor : center.settings.accentColor

                // The same icon in the on-fill colour, cut at the fill edge
                Glyph {
                    x: level.vertical ? (level.width - width) / 2 : 24 - width / 2
                    y: level.vertical ? level.height - 30 - height / 2 : (level.height - height) / 2
                    text: level.glyph
                    font.pixelSize: 20
                    color: center.settings.onAccentColor
                }
            }

            Rectangle {
                visible: !level.vertical && parent.width > 56
                anchors.right: parent.right
                anchors.rightMargin: 7
                anchors.verticalCenter: parent.verticalCenter
                width: 4
                height: levelArea.pressed ? 26 : levelArea.containsMouse ? 22 : 18
                radius: 2
                color: Qt.alpha(center.settings.onAccentColor, 0.45)
            }
        }

        SbRollingText {
            x: level.vertical ? (level.width - width) / 2 : level.width - width - 14
            y: level.vertical ? 13 : (level.height - height) / 2
            text: `${level.clamped}%`
            color: (level.vertical ? level.fillLength > level.height - 24 : level.clamped >= 86)
                ? center.settings.onAccentColor : center.settings.popupSecondaryTextColor
            font.family: center.settings.popupFont.family
            font.pixelSize: ControlBus.fs(11)
            font.weight: Font.DemiBold
        }

        MouseArea {
            id: levelArea
            anchors.fill: parent
            hoverEnabled: true
            preventStealing: true
            cursorShape: Qt.PointingHandCursor
            enabled: level.active

            function push(mouse) {
                const f = level.vertical ? 1 - mouse.y / height : mouse.x / width
                level.moved(Math.max(0, Math.min(100, Math.round(f * 100))))
            }
            onPressed: mouse => push(mouse)
            onPositionChanged: mouse => { if (pressed) push(mouse) }
            onWheel: wheel => {
                wheel.accepted = true
                level.moved(Math.max(0, Math.min(100, level.clamped + (wheel.angleDelta.y > 0 ? 2 : -2))))
            }
        }

        // Above the drag area, so the speaker icon can mute
        Item {
            x: level.vertical ? (level.width - width) / 2 : 6
            y: level.vertical ? level.height - height - 12 : (level.height - height) / 2
            width: 36
            height: 36

            MouseArea {
                id: muteArea
                anchors.fill: parent
                enabled: level.glyphButton && level.active
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: level.glyphClicked()
            }

            SbToolTip {
                theme: center.theme
                title: level.tip
                visible: muteArea.containsMouse
            }
        }
    }

    // A device name that opens its picker
    component DeviceRow: Item {
        id: device
        property string glyph
        property string name
        property bool selectable: false
        property bool expanded: false
        signal picked(Item button)

        Layout.fillWidth: true
        Layout.preferredHeight: center.compact ? 26 : 30
        Accessible.role: Accessible.Button
        Accessible.name: name
        Accessible.onPressAction: if (selectable) device.picked(device)

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 6
            spacing: 9

            Glyph { text: device.glyph; color: center.settings.popupSecondaryTextColor; font.pixelSize: 16 }
            Text {
                Layout.fillWidth: true
                text: device.name
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: center.settings.popupSecondaryTextColor
                font.family: center.settings.popupFont.family
                font.pixelSize: ControlBus.fs(12)
            }
            Glyph {
                visible: device.selectable
                text: center.settings.icons.chevronDown
                color: center.settings.popupSecondaryTextColor
                font.pixelSize: 14
                rotation: device.expanded ? 180 : 0
                Behavior on rotation { NumberAnimation { duration: ControlBus.ms(220); easing.type: Easing.OutCubic } }
            }
        }

        MouseArea {
            anchors.fill: parent
            enabled: device.selectable
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: device.picked(device)
        }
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

    // Density and tile size, chosen in Settings
    readonly property bool compact: ControlBus.prefs.ccDensity === "compact"
    readonly property int radioHeight: compact ? 64 : 77
    readonly property int tileHeight: ({ small: 42, large: 60 })[ControlBus.prefs.ccTileSize] ?? 50
    readonly property int tileColumns: ({ small: 6, large: 4 })[ControlBus.prefs.ccTileSize] ?? 5

    // Settings pages for switches Windows does not let an app flip directly
    readonly property var tileLinks: ({ snip: "ms-screenclip:", record: "ms-screenclip:?type=recording",
        cast: "ms-settings-connectabledevices:devicediscovery", airplane: "ms-settings:network-airplanemode",
        hotspot: "ms-settings:network-mobilehotspot", batterySaver: "ms-settings:batterysaver" })
    readonly property var extraTiles: ({
        mute: ["volume_off", qsTr("Mute speakers")], keepAwake: ["coffee", qsTr("Keep awake")], lock: ["lock", qsTr("Lock PC")],
        taskManager: ["monitoring", qsTr("Task Manager")], record: ["videocam", qsTr("Screen recording")], cast: ["cast", qsTr("Cast")],
        airplane: ["flight", qsTr("Airplane mode settings")], hotspot: ["wifi_tethering", qsTr("Mobile hotspot settings")],
        batterySaver: ["battery_saver", qsTr("Battery saver settings")] })

    Process { id: lockPc; command: ["rundll32.exe", "user32.dll,LockWorkStation"] }
    Process { id: taskManager; command: ["powershell", "-NoProfile", "-WindowStyle", "Hidden", "-Command", "Start-Process taskmgr"] }
    // Holds Windows awake until the named event is signalled or YASB exits
    Process {
        id: keepAwakeHolder
        command: ["powershell", "-NoProfile", "-WindowStyle", "Hidden", "-Command",
            "$e=New-Object Threading.EventWaitHandle($false,'ManualReset','SimplyBarKeepAwake');[void]$e.Reset();" +
            "$t=Add-Type -PassThru -Name Awake -Namespace SB -MemberDefinition '[DllImport(\"kernel32.dll\")]public static extern uint SetThreadExecutionState(uint f);';" +
            "$up=(Get-CimInstance Win32_Process -Filter \"ProcessId=$PID\").ParentProcessId;" +
            "[void]$t::SetThreadExecutionState([uint32]'0x80000003');" +
            "while(-not $e.WaitOne(5000)){if(-not (Get-Process -Id $up -EA 0)){break}}"]
        onFinished: ControlBus.keepAwake = false
        onFailed: ControlBus.keepAwake = false
    }
    Process {
        id: keepAwakeStopper
        command: ["powershell", "-NoProfile", "-WindowStyle", "Hidden", "-Command",
            "try{[void][Threading.EventWaitHandle]::OpenExisting('SimplyBarKeepAwake').Set()}catch{}"]
    }
    readonly property var headerActions: ({
        arrange: ["drag_indicator", qsTr("Arrange")], settings: [settings.icons.settings, qsTr("Settings")],
        power: [settings.icons.power, qsTr("Power")], lock: ["lock", qsTr("Lock PC")], snip: ["screenshot_region", qsTr("Snipping Tool")],
        theme: [settings.icons.palette, qsTr("Dark or light")], mute: ["volume_off", qsTr("Mute")], taskManager: ["monitoring", qsTr("Task Manager")] })
    function runHeader(id: string): void {
        if (id === "arrange") {
            ControlBus.arrangeMode = !ControlBus.arrangeMode
        } else if (id === "settings") {
            ControlBus.arrangeMode = false
            drawer.close()
            ControlBus.openSettingsOn("general", center.Screen)
        } else if (id === "power") {
            center.pendingPowerAction = ""
            center.showPage("power")
        } else if (id === "theme") {
            winTheme.toggle()
        } else {
            runTile(id)
        }
    }

    function runTile(id: string): void {
        if (id === "mute") speakers.toggleMute()
        else if (id === "lock") lockPc.run()
        else if (id === "taskManager") taskManager.run()
        else if (id === "keepAwake") {
            ControlBus.keepAwake = !ControlBus.keepAwake
            if (ControlBus.keepAwake) keepAwakeHolder.run()
            else keepAwakeStopper.run()
        } else if (tileLinks[id]) center.openUrl(tileLinks[id])
    }
    property int utilitiesPage: 0

    readonly property bool verticalSliders: ControlBus.prefs.ccSliderStyle === "vertical"
    // The B layout: radio tiles sit beside the tall sliders
    readonly property bool bentoMerged: {
        const hidden = ControlBus.controlCenterHiddenSections
        return verticalSliders && ControlBus.prefs.ccSideBySide
            && hidden.indexOf("connectivity") === -1 && hidden.indexOf("sliders") === -1
    }

    // The line under the account name, chosen in Settings
    property date today: new Date()
    readonly property string headerText: {
        switch (ControlBus.prefs.ccHeaderText) {
        case "date": return Qt.locale().toString(today, "dddd, d MMMM")
        case "email": return userProfile.email || userProfile.accountType || ""
        case "custom": return ControlBus.prefs.ccHeaderCustom.trim()
        }
        return ""
    }

    Timer {
        interval: 60000
        repeat: true
        triggeredOnStart: true
        running: drawer.shown
        onTriggered: center.today = new Date()
    }

    function swText(ms: real): string {
        const total = Math.floor(ms)
        const cc = Math.floor((total % 1000) / 10)
        const secs = Math.floor(total / 1000)
        const mins = Math.floor(secs / 60)
        const s = secs % 60
        const hours = Math.floor(mins / 60)
        const m = hours > 0 ? `${hours}:${String(mins % 60).padStart(2, "0")}` : `${mins}`
        return `${m}:${s < 10 ? "0" : ""}${s}.${cc < 10 ? "0" : ""}${cc}`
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

    // Track which multi-notification app groups are expanded
    property var expandedNotifGroups: ({})

    function isNotifGroupExpanded(appId: string): bool {
        return expandedNotifGroups[String(appId)] === true
    }

    function toggleNotifGroup(appId: string): void {
        const key = String(appId)
        const next = Object.assign({}, expandedNotifGroups)
        next[key] = !next[key]
        expandedNotifGroups = next
    }

    readonly property bool ccHasTrack: ccNowPlaying.available && (ccNowPlaying.title || "").trim().length > 0

    NowPlaying {
        id: ccNowPlaying
        positionInterval: 1000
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
        // Show any actively running timer first so a paused Pomodoro never masks a running Timer/Stopwatch
        if (PomodoroTimer.running) {
            ControlBus.activeTimerKind = "pomodoro"
            ControlBus.activeTimerText = clockText(PomodoroTimer.secondsLeft)
            ControlBus.activeTimerRunning = true
        } else if (countdown.running) {
            ControlBus.activeTimerKind = "timer"
            ControlBus.activeTimerText = clockText(countdown.secondsLeft)
            ControlBus.activeTimerRunning = true
        } else if (stopwatch.running) {
            ControlBus.activeTimerKind = "stopwatch"
            ControlBus.activeTimerText = clockText(Math.floor(stopwatch.shown / 1000))
            ControlBus.activeTimerRunning = true
        } else if (PomodoroTimer.started) {
            ControlBus.activeTimerKind = "pomodoro"
            ControlBus.activeTimerText = clockText(PomodoroTimer.secondsLeft)
            ControlBus.activeTimerRunning = false
        } else if (countdown.paused || countdown.done) {
            ControlBus.activeTimerKind = "timer"
            ControlBus.activeTimerText = countdown.done ? qsTr("Done") : clockText(countdown.secondsLeft)
            ControlBus.activeTimerRunning = false
        } else if (stopwatch.shown > 0) {
            ControlBus.activeTimerKind = "stopwatch"
            ControlBus.activeTimerText = clockText(Math.floor(stopwatch.shown / 1000))
            ControlBus.activeTimerRunning = false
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
        function onCountdownFinished(seconds: int) {
            if (FocusTimers.widgets[0] === center)
                center.sendToast(qsTr("Timer finished"), qsTr("Your %1 timer is complete.").arg(center.durationText(seconds)))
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
        function onSecondsLeftChanged() { center.syncBusTimer() }
        function onStartedChanged() { center.syncBusTimer() }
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
        const hours = Math.floor(seconds / 3600)
        const minutes = Math.floor(seconds % 3600 / 60)
        const tail = String(seconds % 60).padStart(2, "0")
        return hours > 0 ? `${hours}:${String(minutes).padStart(2, "0")}:${tail}` : `${minutes}:${tail}`
    }

    function durationText(seconds: int): string {
        const parts = [
            [Math.floor(seconds / 3600), qsTr("%1 h")],
            [Math.floor(seconds % 3600 / 60), qsTr("%1 min")],
            [seconds % 60, qsTr("%1 s")]
        ]
        return parts.filter(part => part[0] > 0).map(part => part[1].arg(part[0])).join(" ")
    }

    // A hover-opened panel doesn't take the keyboard until it is pinned
    function focusInput(input: Item) {
        drawer.open(true)
        input.forceActiveFocus()
    }

    function openUrl(url: string) {
        page = "main"
        drawer.close()
        Qt.openUrlExternally(url)
    }

    function openScreenMenu(button: Item): void {
        const list = []
        for (let i = 0; i < displayRepeater.count; ++i) {
            const d = displayRepeater.itemAt(i)
            const current = center.brightnessScreen !== "" ? String(d.monitor) === center.brightnessScreen
                : d.monitor === screenBrightness.monitor
            list.push({ value: String(d.monitor), label: `${d.name} · ${d.subtitle}`, icon: center.settings.icons.monitor, checked: current })
        }
        screenMenu.actions = list
        screenMenu.openFrom(button)
    }

    function toggleDrawer() {
        if (!ControlBus.controlCenterEnabled) {
            drawer.close()
            return
        }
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
        Qt.callLater(center.syncBusTimer)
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
        interval: 2500
        repeat: true
        running: drawer.shown && center.mixerExpanded
        onTriggered: center.refreshAppMixer()
    }

    SbHotkey {
        action: "controlCenterHotkey"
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
    }

    Connections {
        target: ControlBus
        function onControlCenterEnabledChanged() {
            if (!ControlBus.controlCenterEnabled)
                drawer.close()
        }
    }

    // Keep the bus and the cleanup in step with the drawer
    Connections {
        target: drawer

        function onShownChanged() {
            ControlBus.ccOpen = drawer.shown
            if (!drawer.shown)
                ControlBus.arrangeMode = false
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
        visible: ControlBus.controlCenterEnabled && ControlBus.edgeTriggerActive(ControlBus.controlCenterEdgeScreen, center.Screen)

        // Subtle right-edge peek pill so the 2px trigger is discoverable
        Rectangle {
            visible: ControlBus.prefs.edgeHandles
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
        stayVisibleOnFocusLoss: ControlBus.controlCenterStayOpen || ControlBus.arrangeMode
        keepOpen: ControlBus.arrangeMode || zoneHover.hovered || speakerMenu.visible || screenMenu.visible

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
                            spacing: center.compact ? 5 : 8

                            // User profile header + Settings + Power
                            RowLayout {
                                Layout.fillWidth: true
                                Layout.leftMargin: 12
                                Layout.rightMargin: 12
                                Layout.topMargin: 6
                                spacing: 12

                                readonly property bool showUser: ControlBus.controlCenterShowUserCard
                                    && (ControlBus.controlCenterShowUserAvatar
                                        || ControlBus.controlCenterShowUserName
                                        || center.headerText !== "")

                                Rectangle {
                                    visible: ControlBus.controlCenterShowUserCard && ControlBus.controlCenterShowUserAvatar
                                    Layout.preferredWidth: 46
                                    Layout.preferredHeight: 46
                                    radius: 23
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
                                    visible: parent.showUser && (ControlBus.controlCenterShowUserName || center.headerText !== "")
                                    spacing: 1

                                    Text {
                                        Layout.fillWidth: true
                                        visible: ControlBus.controlCenterShowUserName
                                        text: userProfile.name || qsTr("User")
                                        textFormat: Text.PlainText
                                        color: center.settings.popupTextColor
                                        font: center.settings.popupTitleFont
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        visible: text !== ""
                                        text: center.headerText
                                        textFormat: Text.PlainText
                                        color: center.settings.popupSecondaryTextColor
                                        font.family: center.settings.popupFont.family
                                        font.pixelSize: ControlBus.fs(11)
                                        elide: Text.ElideRight
                                    }
                                }

                                Item {
                                    Layout.fillWidth: true
                                    visible: !parent.showUser || (!ControlBus.controlCenterShowUserName && center.headerText === "")
                                }

                                Row {
                                    spacing: 9

                                    Repeater {
                                        model: ControlBus.ccHeaderButtons.filter(id => center.headerActions[id] !== undefined)

                                        delegate: IconButton {
                                            required property string modelData
                                            glyph: modelData === "arrange" && ControlBus.arrangeMode ? "check" : center.headerActions[modelData][0]
                                            iconSize: 17
                                            boxSize: 34
                                            cornerRadius: 17
                                            tip: center.headerActions[modelData][1]
                                            onClicked: center.runHeader(modelData)
                                        }
                                    }
                                }
                            }

                            // The panel is intentionally limited to daily-use controls.
                            Repeater {
                                model: ControlBus.controlCenterOrder.sections

                                delegate: SbArrangeBox {
                                    id: sectionDelegate
                                    required property string modelData
                                    required property int index
                                    group: "sections"
                                    itemId: modelData
                                    header: true
                                    hideable: true
                                    title: modelData === "connectivity" ? qsTr("Connectivity")
                                        : modelData === "sliders" ? (center.bentoMerged ? qsTr("Side by side") : qsTr("Sound and display"))
                                        : modelData === "toggles" ? qsTr("Quick tiles")
                                        : modelData === "media" ? qsTr("Now playing")
                                        : modelData === "utilities" ? qsTr("Focus and time") : qsTr("Notifications")
                                    accent: center.settings.accentColor
                                    textColor: center.settings.popupTextColor
                                    actionText: modelData === "sliders" && center.bentoMerged ? qsTr("Separate") : ""
                                    onAction: ControlBus.setPref("ccSideBySide", false)

                                    // Outline of the drop that would join the two
                                    Rectangle {
                                        parent: sectionDelegate
                                        anchors.fill: parent
                                        z: 99
                                        visible: ControlBus.arrangeJoinHover
                                            && (sectionDelegate.modelData === "connectivity" || sectionDelegate.modelData === "sliders")
                                        color: "transparent"
                                        radius: center.settings.cardRadius
                                        border.width: 2
                                        border.color: center.settings.accentColor
                                    }
                                    Layout.fillWidth: true
                                    visible: (ControlBus.arrangeMode || !hiddenByUser)
                                        && !(modelData === "connectivity" && center.bentoMerged)
                                        && (modelData !== "toggles" || ControlBus.controlCenterQuickTiles.length > 0)
                                        && (modelData !== "media" || (ControlBus.prefs.ccShowMedia && (!ControlBus.prefs.ccMediaHideEmpty || center.ccHasTrack)))

                                    // Centered "Notifications" divider above notifications
                                    Item {
                                        visible: sectionDelegate.modelData === "notifications"
                                        Layout.fillWidth: true
                                        Layout.leftMargin: 16
                                        Layout.rightMargin: 16
                                        Layout.preferredHeight: 28

                                        Text {
                                            anchors.left: parent.left
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: qsTr("Notifications")
                                            textFormat: Text.PlainText
                                            color: center.settings.popupTextColor
                                            font.family: center.settings.popupFont.family
                                            font.pixelSize: ControlBus.fs(13)
                                            font.weight: Font.DemiBold
                                        }

                                        Text {
                                            readonly property bool any: notifCenter.notifications.length > 0
                                            anchors.right: parent.right
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: any ? qsTr("Clear all") : qsTr("All caught up")
                                            color: center.settings.popupSecondaryTextColor
                                            font.family: center.settings.popupFont.family
                                            font.pixelSize: ControlBus.fs(11)

                                            MouseArea {
                                                anchors.fill: parent
                                                anchors.margins: -6
                                                enabled: parent.any
                                                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                                onClicked: {
                                                    if (!center.clearingAllNotifs) {
                                                        center.clearingAllNotifs = true
                                                        clearAllNotifsAnim.restart()
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    Loader {
                                        // A loaded card's own Layout margins don't apply, so inset it here
                                        readonly property int gutter: ["toggles", "utilities", "media", "notifications"]
                                            .indexOf(sectionDelegate.modelData) !== -1 ? 12 : 0

                                        Layout.fillWidth: true
                                        Layout.leftMargin: gutter
                                        Layout.rightMargin: gutter
                                        visible: sectionDelegate.modelData !== "notifications" || center.notifGroups.length > 0

                                        sourceComponent: sectionDelegate.modelData === "connectivity" ? connectivitySection
                                            : sectionDelegate.modelData === "sliders" ? slidersSection
                                            : sectionDelegate.modelData === "utilities" ? utilitiesSection
                                            : sectionDelegate.modelData === "toggles" ? togglesSection
                                            : sectionDelegate.modelData === "media" ? mediaSection
                                            : sectionDelegate.modelData === "notifications" ? notificationsSection
                                            : null
                                    }
                                }
                            }

                            // No profile/date/battery rail: the panel ends with notifications.
                        }
                    }

                    // CONNECTIONS — bento radio tiles
                    Component {
                        id: radioTiles

                            GridLayout {
 columnSpacing: 9
 rowSpacing: 9

                                SbArrangeBox {
 group: "connectivity"; itemId: "wifi"; accent: center.settings.accentColor
 horizontal: !center.bentoMerged; Layout.fillWidth: true; Layout.preferredWidth: 1
 Layout.row: center.bentoMerged ? ControlBus.controlCenterOrder.connectivity.indexOf("wifi") : 0
 Layout.column: center.bentoMerged ? 0 : ControlBus.controlCenterOrder.connectivity.indexOf("wifi")
ConnectivityRow {
                                    id: wifiTile
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: center.bentoMerged ? center.radioHeight : center.compact ? 58 : 70
                                    Layout.preferredWidth: 1
                                    glyph: center.barNetworkIcon()
                                    title: qsTr("Wi-Fi")
                                    subtitle: center.wifiSubtitle()
                                    on: center.effectiveWifiOn
                                    canQuickToggle: wifi.available
                                    onOpened: center.showPage("wifi")
                                    onQuickToggled: center.toggleWifiRadio()
                                    onMenuRequested: wifiTileMenu.openFrom(wifiTile)

                                    SbMenu {
                                        id: wifiTileMenu
                                        theme: center.theme
                                        actions: [
                                            { value: "open", label: qsTr("View networks"), icon: center.settings.icons.wifi },
                                            { value: "toggle", label: center.effectiveWifiOn ? qsTr("Turn off") : qsTr("Turn on"), icon: "power_settings_new" },
                                            { value: "settings", label: qsTr("Network settings"), icon: center.settings.icons.settings }
                                        ]
                                        onPicked: value => value === "open" ? center.showPage("wifi")
                                            : value === "toggle" ? center.toggleWifiRadio()
                                            : center.openUrl("ms-settings:network-wifi")
                                    }
                                }
}

                                SbArrangeBox {
 group: "connectivity"; itemId: "bluetooth"; accent: center.settings.accentColor
 horizontal: !center.bentoMerged; Layout.fillWidth: true; Layout.preferredWidth: 1
 Layout.row: center.bentoMerged ? ControlBus.controlCenterOrder.connectivity.indexOf("bluetooth") : 0
 Layout.column: center.bentoMerged ? 0 : ControlBus.controlCenterOrder.connectivity.indexOf("bluetooth")
ConnectivityRow {
                                    id: btTile
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: center.bentoMerged ? center.radioHeight : center.compact ? 58 : 70
                                    Layout.preferredWidth: 1
                                    glyph: center.settings.icons.bluetooth
                                    title: qsTr("Bluetooth")
                                    subtitle: center.bluetoothSubtitle()
                                    on: center.effectiveBtOn
                                    canQuickToggle: true
                                    onOpened: center.showPage("bt")
                                    onQuickToggled: center.toggleBtRadio()
                                    onMenuRequested: btTileMenu.openFrom(btTile)

                                    SbMenu {
                                        id: btTileMenu
                                        theme: center.theme
                                        actions: [
                                            { value: "open", label: qsTr("View devices"), icon: center.settings.icons.bluetooth },
                                            { value: "toggle", label: center.effectiveBtOn ? qsTr("Turn off") : qsTr("Turn on"), icon: "power_settings_new" },
                                            { value: "settings", label: qsTr("Bluetooth settings"), icon: center.settings.icons.settings }
                                        ]
                                        onPicked: value => value === "open" ? center.showPage("bt")
                                            : value === "toggle" ? center.toggleBtRadio()
                                            : center.openUrl("ms-settings:bluetooth")
                                    }
                                }
}
                            }
                    }

                    Component {
                        id: connectivitySection

                        ColumnLayout {
                            Loader {
                                Layout.fillWidth: true
                                Layout.leftMargin: 12
                                Layout.rightMargin: 12
                                active: !center.bentoMerged
                                sourceComponent: radioTiles
                            }
                        }
                    }

                    Component {
                        id: togglesSection

                        SectionCard {
                            inset: center.compact ? 7 : 10

                            GridLayout {
                                Layout.fillWidth: true
                                columns: Math.max(1, Math.min(center.tileColumns, ControlBus.controlCenterQuickTiles.length))
                                columnSpacing: center.compact ? 7 : 10
                                rowSpacing: center.compact ? 7 : 12

                                Repeater {
                                    model: ControlBus.controlCenterQuickTiles

                                    delegate: Column {
                                        id: toggleCell
                                        spacing: 6

                                        required property string modelData
                                        objectName: "arr:tiles:" + modelData

                                        readonly property bool on: modelData === "dnd" ? dnd.active
                                            : modelData === "nightLight" ? center.nightLightOn
                                            : modelData === "microphone" ? (microphone.available && !microphone.muted)
                                            : modelData === "theme" ? winTheme.dark
                                            : modelData === "mute" ? speakers.muted
                                            : modelData === "keepAwake" ? ControlBus.keepAwake
                                            : false
                                        readonly property string glyph: modelData === "microphone" && !on
                                            ? center.settings.icons.microphoneOff
                                            : modelData === "dnd" ? center.settings.icons.dnd
                                            : modelData === "nightLight" ? center.settings.icons.nightLight
                                            : modelData === "microphone" ? center.settings.icons.microphone
                                            : modelData === "theme" ? center.settings.icons.palette
                                            : modelData === "snip" ? "screenshot_region"
                                            : center.extraTiles[modelData]?.[0] ?? ""
                                        readonly property string label: modelData === "dnd" ? qsTr("Do not disturb")
                                            : modelData === "nightLight" ? qsTr("Night Light")
                                            : modelData === "microphone" ? qsTr("Microphone")
                                            : modelData === "theme" ? qsTr("Dark theme")
                                            : modelData === "snip" ? qsTr("Snipping Tool")
                                            : center.extraTiles[modelData]?.[1] ?? modelData

                                        Layout.fillWidth: true
                                        Layout.preferredWidth: 1
                                        Layout.minimumWidth: 0

                                        Toggle {
 SbDragHandle {
  anchors.fill: parent
  target: toggleCell
  group: "tiles"
  itemId: toggleCell.modelData
  horizontal: true
  accent: center.settings.accentColor
 }
                                            width: parent.width
                                            implicitHeight: center.tileHeight
                                            glyph: toggleCell.glyph
                                            on: toggleCell.on
                                            tip: toggleCell.label
                                            tipDetail: toggleCell.modelData === "snip" ? qsTr("Capture the screen")
                                                : toggleCell.modelData === "microphone" ? (toggleCell.on ? qsTr("On") : qsTr("Muted or unavailable"))
                                                : center.tileLinks[toggleCell.modelData] || toggleCell.modelData === "lock" || toggleCell.modelData === "taskManager" ? qsTr("Open")
                                                : toggleCell.on ? qsTr("On") : qsTr("Off")

                                            onToggled: {
                                                if (toggleCell.modelData === "dnd")
                                                    dnd.toggle(center.settings.dndMode)
                                                else if (toggleCell.modelData === "nightLight")
                                                    center.toggleNightLight()
                                                else if (toggleCell.modelData === "microphone")
                                                    microphone.toggleMute()
                                                else if (toggleCell.modelData === "theme")
                                                    winTheme.toggle()
                                                else
                                                    center.runTile(toggleCell.modelData)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // SOUND & DISPLAY
                    Component {
                        id: levelSliders

                        GridLayout {
                            columnSpacing: 9
                            rowSpacing: 9

                            SbArrangeBox {
                                group: "sliders"; itemId: "brightness"; accent: center.settings.accentColor
                                horizontal: center.verticalSliders
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                Layout.row: center.verticalSliders ? 0 : ControlBus.controlCenterOrder.sliders.indexOf("brightness")
                                Layout.column: center.verticalSliders ? ControlBus.controlCenterOrder.sliders.indexOf("brightness") : 0

                                LevelBar {
                                    vertical: center.verticalSliders
                                    glyph: center.settings.icons.brightness
                                    tip: qsTr("Brightness")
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
                                }
                            }

                            SbArrangeBox {
                                group: "sliders"; itemId: "volume"; accent: center.settings.accentColor
                                horizontal: center.verticalSliders
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                Layout.row: center.verticalSliders ? 0 : ControlBus.controlCenterOrder.sliders.indexOf("volume")
                                Layout.column: center.verticalSliders ? ControlBus.controlCenterOrder.sliders.indexOf("volume") : 0

                                LevelBar {
                                    vertical: center.verticalSliders
                                    glyph: center.volumeIcon(speakers.volume, speakers.muted)
                                    tip: qsTr("Mute or unmute volume")
                                    value: speakers.volume
                                    active: speakers.available
                                    dimmed: speakers.muted
                                    glyphButton: true
                                    onMoved: value => speakers.setVolume(value)
                                    onGlyphClicked: speakers.toggleMute()
                                }
                            }
                        }
                    }

                    Component {
                        id: slidersSection

                        ColumnLayout {
                            spacing: 8

                            // Vertical: tall bars, with the radio tiles beside them
                            RowLayout {
                                visible: center.verticalSliders
                                Layout.fillWidth: true
                                Layout.leftMargin: 12
                                Layout.rightMargin: 12
                                spacing: 9

                                Loader {
                                    Layout.fillWidth: true
                                    visible: active
                                    active: center.bentoMerged
                                    sourceComponent: radioTiles
                                }
                                Loader {
                                    Layout.fillWidth: !center.bentoMerged
                                    Layout.preferredWidth: center.bentoMerged ? 137 : -1
                                    active: center.verticalSliders
                                    sourceComponent: levelSliders
                                }
                            }

                            SectionCard {
                                inset: 8

                                Loader {
                                    Layout.fillWidth: true
                                    visible: active
                                    active: !center.verticalSliders
                                    sourceComponent: levelSliders
                                }

                                DeviceRow {
                                    visible: screenBrightness.displays.count > 1
                                    glyph: center.settings.icons.monitor
                                    name: center.currentBrightnessName
                                    selectable: center.settings.sourceSelector && screenBrightness.available
                                    expanded: screenMenu.visible && screenMenu.opener === this
                                    onPicked: button => center.openScreenMenu(button)
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    DeviceRow {
                                        glyph: center.settings.icons.speakers
                                        name: center.currentSpeakerName
                                        selectable: center.settings.sourceSelector && speakers.available
                                        expanded: speakerMenu.visible
                                        onPicked: button => speakerMenu.openFrom(button)
                                    }

                                    Rectangle {
                                        Layout.preferredWidth: mixerLabel.implicitWidth + 24
                                        Layout.preferredHeight: 30
                                        radius: 15
                                        color: center.mixerExpanded ? center.settings.accentColor
                                            : mixerHeaderArea.containsMouse ? center.settings.controlHoverColor
                                            : center.settings.mainRaisedColor
                                        Accessible.role: Accessible.Button
                                        Accessible.name: qsTr("App volume mixer")

                                        Row {
                                            id: mixerLabel
                                            anchors.centerIn: parent
                                            spacing: 5
                                            readonly property color ink: center.mixerExpanded ? center.settings.onAccentColor : center.settings.popupTextColor

                                            Glyph { text: "tune"; color: mixerLabel.ink; font.pixelSize: 14; anchors.verticalCenter: parent.verticalCenter }
                                            Text {
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: qsTr("Mixer")
                                                color: mixerLabel.ink
                                                font.family: center.settings.popupFont.family
                                                font.pixelSize: ControlBus.fs(12)
                                                font.weight: Font.DemiBold
                                            }
                                            Glyph { text: center.settings.icons.chevronDown; color: mixerLabel.ink; font.pixelSize: 14; rotation: center.mixerExpanded ? 180 : 0; anchors.verticalCenter: parent.verticalCenter }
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

SbEmptyState {
 Layout.fillWidth: true
 Layout.margins: 6
 visible: appAudioModel.count === 0
 glyph: "volume_off"
 iconSize: 20
 title: qsTr("No active audio apps")
 color: center.settings.popupSecondaryTextColor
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
                                                                NumberAnimation { duration: ControlBus.ms(150); easing.type: Easing.OutCubic }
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
                                                                font.pixelSize: ControlBus.fs(11)
                                                                font.weight: Font.DemiBold
                                                                elide: Text.ElideRight
                                                                Behavior on color { ColorAnimation { duration: ControlBus.motionHoverDuration } }
                                                            }

                                                            SbRollingText {
                                                                text: appRow.isMuted ? qsTr("Muted") : `${appRow.vol}%`
                                                                color: !appRow.isMuted && appRow.vol >= 84
                                                                    ? center.settings.onAccentColor
                                                                    : center.settings.popupSecondaryTextColor
                                                                font.family: center.settings.popupFont.family
                                                                font.pixelSize: ControlBus.fs(11)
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
                                Layout.preferredHeight: 36
                                radius: 18
                                color: center.settings.mainTrackColor

                                SbSlidingHighlight {
                                    readonly property real segment: (parent.width - 12) / 3
                                    x: 3 + Math.max(0, ControlBus.controlCenterOrder.utilities.indexOf(["pomodoro", "timer", "stopwatch"][center.utilitiesPage])) * (segment + 3)
                                    y: 3
                                    width: segment
                                    height: parent.height - 6
                                    radius: height / 2
                                    color: center.settings.accentColor
                                    border.width: 0
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.margins: 3
                                    spacing: 3

                                    Repeater {
                                        model: ControlBus.controlCenterOrder.utilities.map(id => ({
                                            pomodoro: { id: id, name: qsTr("Pomodoro"), page: 0 },
                                            timer: { id: id, name: qsTr("Timer"), page: 1 },
                                            stopwatch: { id: id, name: qsTr("Stopwatch"), page: 2 }
                                        })[id])

                                        delegate: Rectangle {
                                            id: tabPill
                                            required property var modelData
                                            readonly property bool active: center.utilitiesPage === modelData.page
                                            objectName: "arr:utilities:" + modelData.id

                                            SbDragHandle {
                                                anchors.fill: parent
                                                target: tabPill
                                                group: "utilities"
                                                itemId: tabPill.modelData.id
                                                horizontal: true
                                                accent: center.settings.popupTextColor
                                            }

                                            Layout.fillWidth: true
                                            Layout.preferredWidth: 1
                                            Layout.fillHeight: true
                                            radius: height / 2
                                            color: active ? "transparent"
                                                : tabArea.containsMouse ? center.settings.popupHoverColor : "transparent"

                                            Behavior on color { ColorAnimation { duration: ControlBus.ms(150) } }

                                            Text {
                                                anchors.centerIn: parent
                                                text: tabPill.modelData.name
                                                textFormat: Text.PlainText
                                                color: tabPill.active ? center.settings.onAccentColor : center.settings.popupSecondaryTextColor
                                                font.family: center.settings.popupFont.family
                                                font.pixelSize: ControlBus.fs(11)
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
                                Layout.preferredHeight: [pomodoroView, timerView, stopwatchView][center.utilitiesPage].implicitHeight
                                Behavior on Layout.preferredHeight { NumberAnimation { duration: ControlBus.motionSpatialDuration; easing.type: Easing.OutCubic } }
                                currentIndex: center.utilitiesPage
                                interactive: false
                                clip: true

                                // Pomodoro
                                Item {

                                    PomodoroView {
                                        id: pomodoroView
                                        width: parent.width
                                        theme: center.theme
                                        settings: center.settings
                                    }
                                }

                                // 1: Countdown Timer
                                Item {
                                    ColumnLayout {
                                        id: timerView
                                        width: parent.width
                                        spacing: 8

                                        readonly property bool active: countdown.running || countdown.paused

                                        RowLayout {
                                            Layout.fillWidth: true

                                            TimeField {
                                                settings: center.settings
                                                // A finished countdown shows its length again, ready to repeat
                                                seconds: timerView.active ? countdown.secondsLeft : countdown.chosenSeconds
                                                editable: !timerView.active
                                                onEdited: value => countdown.setSeconds(value)
                                                onKeyboardNeeded: input => center.focusInput(input)
                                            }

                                            Item { Layout.fillWidth: true }

                                            TimerControls {
                                                theme: center.theme
                                                settings: center.settings
                                                running: countdown.running
                                                canStart: countdown.running || countdown.totalSeconds > 0
                                                playTip: countdown.running ? qsTr("Pause") : countdown.paused ? qsTr("Resume") : qsTr("Start timer")
                                                firstGlyph: center.settings.icons.restart
                                                firstTip: qsTr("Reset")
                                                firstEnabled: timerView.active || countdown.done
                                                lastGlyph: center.settings.icons.cancel
                                                lastTip: qsTr("Clear")
                                                lastEnabled: countdown.chosenSeconds > 0
                                                onFirst: countdown.reset()
                                                onToggle: countdown.toggle()
                                                onLast: countdown.setSeconds(0)
                                            }
                                        }

                                        Rectangle {
                                            Layout.fillWidth: true
                                            Layout.preferredHeight: 3
                                            radius: 1.5
                                            color: center.settings.mainTrackColor

                                            Rectangle {
                                                width: parent.width * (countdown.done ? 1 : timerView.active ? countdown.progress : 0)
                                                height: parent.height
                                                radius: parent.radius
                                                color: center.settings.accentColor
                                            }
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: countdown.done ? qsTr("Time’s up")
                                                : countdown.running ? qsTr("Ends at %1").arg(Qt.formatTime(new Date(Date.now() + countdown.secondsLeft * 1000), Qt.locale().timeFormat(Locale.ShortFormat)))
                                                : countdown.paused ? qsTr("Paused")
                                                : qsTr("Type a time or scroll over it")
                                            color: countdown.done ? center.settings.accentColor : center.settings.popupSecondaryTextColor
                                            font.family: center.settings.popupFont.family
                                            font.pixelSize: ControlBus.fs(11)
                                            elide: Text.ElideRight
                                        }

                                        // Presets set the length; while counting they add to it
                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 4

                                            Repeater {
                                                model: timerView.active ? center.settings.timerExtensions : center.settings.timerPresets

                                                delegate: Chip {
                                                    id: presetChip
                                                    required property int modelData
                                                    Layout.fillWidth: true
                                                    Layout.preferredWidth: 1
                                                    Layout.preferredHeight: 24
                                                    radius: 8
                                                    text: (timerView.active ? "+" : "")
                                                        + (presetChip.modelData === 60 ? qsTr("1h") : qsTr("%1m").arg(presetChip.modelData))
                                                    on: !timerView.active && countdown.chosenSeconds === presetChip.modelData * 60
                                                    onClicked: timerView.active ? countdown.addSeconds(presetChip.modelData * 60)
                                                        : countdown.setSeconds(presetChip.modelData * 60)
                                                }
                                            }
                                        }
                                    }
                                }

                                // 2: Stopwatch
                                Item {
                                    ColumnLayout {
                                        id: stopwatchView
                                        width: parent.width
                                        spacing: 8

                                        readonly property bool settable: !stopwatch.running && stopwatch.laps.length === 0

                                        RowLayout {
                                            Layout.fillWidth: true

                                            TimeField {
                                                settings: center.settings
                                                seconds: Math.floor(stopwatch.shown / 1000)
                                                editable: stopwatchView.settable
                                                onEdited: value => stopwatch.setSeconds(value)
                                                onKeyboardNeeded: input => center.focusInput(input)
                                            }

                                            Text {
                                                visible: stopwatch.shown > 0
                                                Layout.alignment: Qt.AlignBottom
                                                Layout.bottomMargin: 8
                                                text: center.swText(stopwatch.shown).slice(-3)
                                                color: center.settings.popupTertiaryTextColor
                                                font.family: center.settings.popupFont.family
                                                font.pixelSize: ControlBus.fs(14)
                                                font.features: ({ "tnum": 1 })
                                            }

                                            Item { Layout.fillWidth: true }

                                            TimerControls {
                                                theme: center.theme
                                                settings: center.settings
                                                running: stopwatch.running
                                                playTip: stopwatch.running ? qsTr("Stop") : stopwatch.shown > 0 ? qsTr("Resume") : qsTr("Start")
                                                firstGlyph: center.settings.icons.restart
                                                firstTip: qsTr("Reset")
                                                firstEnabled: stopwatch.shown > 0 || stopwatch.running
                                                lastGlyph: center.settings.icons.flag
                                                lastTip: qsTr("Lap")
                                                lastEnabled: stopwatch.running
                                                onFirst: stopwatch.reset()
                                                onToggle: stopwatch.toggle()
                                                onLast: stopwatch.lap()
                                            }
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: stopwatch.laps.length > 0
                                                ? qsTr("Lap %1: %2").arg(stopwatch.laps.length + 1).arg(center.swText(stopwatch.shown - stopwatch.laps[0].total))
                                                : stopwatch.running ? qsTr("Running")
                                                : qsTr("Type or scroll to set where it starts")
                                            color: center.settings.popupSecondaryTextColor
                                            font.family: center.settings.popupFont.family
                                            font.pixelSize: ControlBus.fs(11)
                                            font.features: ({ "tnum": 1 })
                                            elide: Text.ElideRight
                                        }

                                        // The laps — newest first
                                        ListView {
                                            Layout.fillWidth: true
                                            Layout.preferredHeight: Math.min(contentHeight, 84)
                                            visible: count > 0
                                            clip: true
                                            spacing: 3
                                            boundsBehavior: Flickable.StopAtBounds
                                            model: stopwatch.laps

                                            delegate: RowLayout {
                                                id: lapRow
                                                required property var modelData

                                                width: ListView.view.width
                                                spacing: 8

                                                Text {
                                                    Layout.fillWidth: true
                                                    text: qsTr("Lap %1").arg(lapRow.modelData.num)
                                                    color: center.settings.popupSecondaryTextColor
                                                    font: center.settings.popupMetaFont
                                                }
                                                Text {
                                                    text: `+${center.swText(lapRow.modelData.split)}`
                                                    color: center.settings.popupSecondaryTextColor
                                                    font: center.settings.popupMetaFont
                                                }
                                                Text {
                                                    Layout.preferredWidth: 72
                                                    horizontalAlignment: Text.AlignRight
                                                    text: center.swText(lapRow.modelData.total)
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

                    // NOTIFICATIONS — the centre, grouped by app
                    // COMPACT MEDIA MINI-PLAYER
                    Component {
                        id: mediaSection

                        SectionCard {
                            inset: 12

                            CcMediaPlayer {
                                Layout.fillWidth: true
                                theme: center.theme
                                media: ccNowPlaying
                                hasTrack: center.ccHasTrack
                                textColor: center.settings.popupTextColor
                                mutedColor: center.settings.popupSecondaryTextColor
                                trackColor: center.settings.mainTrackColor
                                baseAccent: center.settings.accentColor
                            }
                        }
                    }

                    Component {
                        id: notificationsSection

                        SectionCard {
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
                                            readonly property int itemCount: (modelData.items || []).length
                                            readonly property bool hasMultiple: itemCount > 1
                                            readonly property bool expanded: !hasMultiple || center.isNotifGroupExpanded(modelData.appId)

                                            Layout.fillWidth: true
                                            implicitHeight: Math.max(0, (groupColumn.implicitHeight + 16) * (1 - activeProgress))
                                            clip: true
                                            radius: 18
                                            color: center.settings.controlColor
                                            opacity: 1 - activeProgress
                                            transform: Translate { x: appGroup.activeProgress * 36 }

                                            SequentialAnimation {
                                                running: center.clearingAllNotifs && !appGroup.dismissing
                                                PauseAnimation { duration: Math.min(appGroup.index, 4) * 35 }
                                                NumberAnimation {
                                                    target: appGroup
                                                    property: "clearAllProgress"
                                                    to: 1.0
                                                    duration: ControlBus.ms(180)
                                                    easing.type: Easing.OutCubic
                                                }
                                            }

                                            SequentialAnimation {
                                                id: groupDismissAnim
                                                NumberAnimation {
                                                    target: appGroup
                                                    property: "dismissProgress"
                                                    to: 1.0
                                                    duration: ControlBus.ms(180)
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

                                                    Item {
                                                        Layout.fillWidth: true
                                                        implicitHeight: Math.max(appHeaderRow.implicitHeight, 22)

                                                        RowLayout {
                                                            id: appHeaderRow
                                                            anchors.fill: parent
                                                            spacing: 6

                                                            Text {
                                                                Layout.fillWidth: true
                                                                text: appGroup.modelData.appName
                                                                textFormat: Text.PlainText
                                                                elide: Text.ElideRight
                                                                color: center.settings.popupTextColor
                                                                font: center.settings.popupSmallFont
                                                            }

                                                            Rectangle {
                                                                visible: appGroup.hasMultiple
                                                                implicitWidth: Math.max(18, countLabel.implicitWidth + 10)
                                                                implicitHeight: 17
                                                                radius: 8.5
                                                                color: Qt.alpha(center.settings.accentColor, 0.18)

                                                                Text {
                                                                    id: countLabel
                                                                    anchors.centerIn: parent
                                                                    text: String(appGroup.itemCount)
                                                                    color: center.settings.accentColor
                                                                    font.family: center.theme.popup.font.family
                                                                    font.pixelSize: ControlBus.fs(10)
                                                                    font.weight: Font.DemiBold
                                                                }
                                                            }

                                                            Text {
                                                                visible: appGroup.hasMultiple
                                                                text: "expand_more"
                                                                font.family: center.theme.popup.iconFont.family
                                                                font.pixelSize: 15
                                                                color: center.settings.popupSecondaryTextColor
                                                                rotation: appGroup.expanded ? 0 : -90
                                                                Behavior on rotation { NumberAnimation { duration: ControlBus.ms(160); easing.type: Easing.OutCubic } }
                                                            }
                                                        }

                                                        MouseArea {
                                                            anchors.fill: parent
                                                            enabled: appGroup.hasMultiple
                                                            cursorShape: appGroup.hasMultiple ? Qt.PointingHandCursor : Qt.ArrowCursor
                                                            onClicked: center.toggleNotifGroup(appGroup.modelData.appId)
                                                        }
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
                                                    model: appGroup.expanded ? appGroup.modelData.items : appGroup.modelData.items.slice(0, 1)

                                                    delegate: Rectangle {
                                                        id: notifItem

                                                        required property var modelData
                                                        property bool dismissing: false
                                                        property real dismissProgress: 0.0

                                                        Layout.fillWidth: true
                                                        implicitHeight: Math.max(0, (notifRow.implicitHeight + 12) * (1 - dismissProgress))
                                                        clip: true
                                                        radius: 16
                                                        color: notifHover.hovered ? center.settings.controlHoverColor : center.settings.mainRaisedColor
                                                        Behavior on color { ColorAnimation { duration: ControlBus.ms(180) } }
                                                        opacity: 1 - dismissProgress
                                                        transform: Translate { x: notifItem.dismissProgress * 28 }

                                                        SequentialAnimation {
                                                            id: itemDismissAnim
                                                            NumberAnimation {
                                                                target: notifItem
                                                                property: "dismissProgress"
                                                                to: 1.0
                                                                duration: ControlBus.ms(160)
                                                                easing.type: Easing.OutCubic
                                                            }
                                                            ScriptAction {
                                                                script: notifCenter.dismiss(notifItem.modelData.id)
                                                            }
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

                                                Rectangle {
                                                    visible: appGroup.hasMultiple && !appGroup.expanded
                                                    Layout.fillWidth: true
                                                    implicitHeight: 24
                                                    radius: 8
                                                    color: moreHover.hovered ? center.settings.popupHoverColor : Qt.alpha(center.settings.popupTextColor, 0.04)

                                                    Text {
                                                        anchors.centerIn: parent
                                                        text: qsTr("Show %1 more").arg(appGroup.itemCount - 1)
                                                        color: center.settings.popupSecondaryTextColor
                                                        font.family: center.theme.popup.font.family
                                                        font.pixelSize: ControlBus.fs(11)
                                                        font.weight: Font.Medium
                                                    }

                                                    HoverHandler { id: moreHover }
                                                    MouseArea {
                                                        anchors.fill: parent
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: center.toggleNotifGroup(appGroup.modelData.appId)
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
                SbMenu {
                    id: screenMenu
                    theme: center.theme
                    alignLeft: true
                    menuWidth: 288
                    onPicked: value => center.brightnessScreen = value === String(screenBrightness.monitor) ? "" : value
                }

                SbMenu {
                    id: speakerMenu
                    theme: center.theme
                    alignLeft: true
                    menuWidth: 288
                    actions: Array.from(speakers.devices || []).map((d, i) => ({
                        value: String(i), label: d.name, icon: center.settings.icons.speakers, checked: d.current
                    }))
                    onPicked: value => speakers.setDevice(speakers.devices[Number(value)].id)
                }

            }
        }
    }
}
