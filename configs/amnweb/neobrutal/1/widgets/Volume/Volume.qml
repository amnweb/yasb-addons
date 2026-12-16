pragma ComponentBehavior: Bound

// A copy of YASB's Volume widget with a neo-brutalist popup. Delete this folder to get YASB's own back.

import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../BrutKit"

Item {
    id: volume

    component PopupIcons: QtObject {
        property string check
        property string open
        property string expand
        property string collapse
        property string device
    }

    component Settings: QtObject {
        required property Theme theme

        // Label placeholders: {level}, the volume as 30%, or mutedText while muted and noDeviceText without an output
        // device; {device}, the output device's name. Empty shows only the icon
        property string label: ""
        property string mutedText: "mute"
        property string noDeviceText: "No Device"
        // Percentage points per wheel step
        property int scrollStep: 2
        property bool invertWheel: false
        // Windows' default sound when a slider is let go, to hear the new level
        property bool beepOnRelease: true
        property int popupWidth: 324
        // The speaker on the bar: the first of icons at 0%, the rest spread over 1 to 100% from quietest to loudest, the
        // last also drawn faint behind; mutedIcon while muted
        property list<string> icons: ["\ue992", "\ue993", "\ue994", "\ue995"]
        property string mutedIcon: "\ue74f"
        property int iconSize: theme.bar.iconFont.pixelSize
        // Volumes of the apps playing, under the master slider; appsExpanded opens them with the popup
        property bool showApps: true
        property bool appsExpanded: false
        // Text on the bar takes the theme's colour, and labels the bar's font; parts set in font replace the bar's
        property color textColor: theme.colors.text
        property font font
        // The faint full-volume waves behind the speaker's lit ones
        property color iconTrackColor: theme.colors.textDisabled
        // Glyphs take the theme's icon font, each part unless the widget file sets it
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        // The popup: the theme's, unless set here
        property color popupColor: theme.popup.background
        property color popupBorderColor: theme.popup.border
        property real popupRadius: theme.popup.radius
        property real popupGap: theme.popup.gap
        // Text in the popup: the theme's font family, in this widget's sizes
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 13
        property font popupSmallFont
        popupSmallFont.family: theme.popup.font.family
        popupSmallFont.pixelSize: 12
        property font popupTitleFont
        popupTitleFont.family: theme.popup.font.family
        popupTitleFont.pixelSize: 16
        popupTitleFont.weight: 600
        // Popup icons; device is the speaker on each output device
        readonly property PopupIcons popupIcons: PopupIcons {
            check: "\ue73e"
            open: "\ue76c"
            expand: "\ue70d"
            collapse: "\ue70e"
            device: "\ue7f5"
        }
        property font popupIconFont
        popupIconFont.family: theme.popup.iconFont.family
        popupIconFont.weight: theme.popup.iconFont.weight
        popupIconFont.variableAxes: theme.popup.iconFont.variableAxes
        // Each device's glyph, the mark on the device in use, and the arrow of the settings link
        property int deviceIconSize: 14
        property int checkIconSize: 12
        property int footerIconSize: 10
        property int popupOpenDuration: theme.popup.openDuration
        property int popupCloseDuration: theme.popup.closeDuration
        property color popupTextColor: theme.colors.text
        property color popupSecondaryBackgroundColor: theme.colors.backgroundSecondary
        property color popupDividerColor: theme.colors.divider
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color popupTertiaryTextColor: theme.colors.textTertiary
        property color popupHoverColor: theme.colors.hover
        property color popupSelectedColor: theme.colors.selected
        property color popupCardColor: theme.colors.card
        property color popupCardBorderColor: theme.colors.cardBorder
        // Text and accent in the popup
        property color accentColor: theme.colors.accent
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: volume.theme
    }

    readonly property bool dark: theme.dark
    readonly property string edge: bar.edge

    readonly property string text: format(settings.label)

    function format(template: string): string {
        const level = !audio.available ? settings.noDeviceText : audio.muted ? settings.mutedText : `${audio.volume}%`
        return template.replace(/\{level\}/g, () => level).replace(/\{device\}/g, () => audio.deviceName)
    }

    function icon(level: int, muted: bool): string {
        if (muted)
            return settings.mutedIcon
        if (level === 0 || settings.icons.length < 2)
            return settings.icons[0] ?? ""
        return settings.icons[1 + Math.min(settings.icons.length - 2, Math.floor(level * (settings.icons.length - 1) / 100))]
    }

    function placePopup() {
        popup.place(volume, edge, settings.popupGap, "center")
    }

    function togglePopup() {
        if (popup.visible)
            popup.close()
        else {
            audio.refreshApps()
            popup.devicesOpen = false
            popup.appsOpen = settings.appsExpanded
            placePopup()
            popup.open()
        }
    }

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: audio.muted ? "Volume, muted" : `Volume ${audio.volume}%`
    Accessible.onPressAction: togglePopup()
    Keys.onReturnPressed: togglePopup()
    Keys.onSpacePressed: togglePopup()

    Component.onDestruction: popup.hide()

    AudioOutput { id: audio }

    Connections {
        target: volume.Window.window
        function onVisibleChanged() {
            if (!volume.Window.window?.visible)
                popup.hide()
        }
        function onXChanged() { if (popup.visible) volume.placePopup() }
        function onYChanged() { if (popup.visible) volume.placePopup() }
    }

    // Keep the popup anchored when its height changes
    Connections {
        target: popup
        function onHeightChanged() { if (popup.visible) volume.placePopup() }
    }

    Row {
        id: row
        height: parent.height
        spacing: 6
        Item {
            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: levelIcon.implicitWidth
            implicitHeight: levelIcon.implicitHeight

            Text {
                visible: !audio.muted
                text: volume.settings.icons[volume.settings.icons.length - 1] ?? ""
                color: volume.settings.iconTrackColor
                font: levelIcon.font
            }

            Text {
                id: levelIcon
                objectName: "icon"
                text: volume.icon(audio.volume, audio.muted)
                color: volume.settings.textColor
                font.family: volume.settings.iconFont.family
                font.weight: volume.settings.iconFont.weight
                font.variableAxes: volume.settings.iconFont.variableAxes
                font.pixelSize: volume.settings.iconSize
            }
        }

        Label {
            objectName: "label"
            anchors.verticalCenter: parent.verticalCenter
            visible: text !== ""
            text: volume.text
            textFormat: Text.PlainText
            color: volume.settings.textColor
            font: volume.settings.font
        }
        // Text {
        //     anchors.verticalCenter: parent.verticalCenter
        //     text: audio.available ? `${audio.volume}%` : "--"
        //     color: volume.settings.textColor
        //     font: volume.settings.font
        // }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton)
                volume.togglePopup()
            else
                audio.toggleMute()
        }
        onWheel: wheel => {
            const delta = wheel.angleDelta.y || wheel.angleDelta.x
            if (delta !== 0)
                audio.setVolume(audio.volume + ((delta > 0) !== volume.settings.invertWheel ? volume.settings.scrollStep : -volume.settings.scrollStep))
        }
    }

    component IconButton: Item {
        id: button

        property string glyph
        property int iconSize: 14
        property font iconFont: volume.settings.popupIconFont
        property bool checked: false
        property string tip

        signal clicked

        implicitWidth: iconSize + 12
        implicitHeight: iconSize + 12
        opacity: enabled ? 1 : 0.4
        Accessible.role: Accessible.Button
        Accessible.onPressAction: button.clicked()
        ToolTip.visible: area.containsMouse && tip !== ""
        ToolTip.delay: 500
        ToolTip.text: tip

        Rectangle {
            anchors.fill: parent
            radius: 4
            color: area.containsMouse ? volume.settings.popupHoverColor : button.checked ? volume.settings.popupSelectedColor : "transparent"
        }

        Text {
            anchors.centerIn: parent
            text: button.glyph
            color: volume.settings.popupTextColor
            opacity: button.checked || area.containsMouse ? 1 : 0.6
            font.family: button.iconFont.family
            font.weight: button.iconFont.weight
            font.variableAxes: button.iconFont.variableAxes
            font.pixelSize: button.iconSize
        }

        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            onClicked: button.clicked()
        }
    }

    readonly property Look look: Look {
        theme: volume.theme
    }

    BackdropPopup {
        id: popup
        property real reveal: 0
        property bool devicesOpen: false
        property bool appsOpen: false
        title: "Volume"
        width: volume.settings.popupWidth + volume.look.shadow
        height: cards.implicitHeight + volume.look.shadow
        anchor: volume
        font: volume.settings.popupFont
        theme: volume.theme
        backdropItem: surface
        enter: NumberAnimation { target: popup; property: "reveal"; to: 1; duration: volume.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: popup; property: "reveal"; to: 0; duration: volume.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onVisibleChanged: { if (!visible) reveal = 0 }

        Item {
            id: surface

            anchors.fill: parent
            opacity: popup.reveal
            transform: Translate { y: (1 - popup.reveal) * -10 }

            Column {
                id: cards

                width: volume.settings.popupWidth
                spacing: 14

                Card {
                    look: volume.look
                    width: parent.width
                    spacing: 12

                    Item {
                        width: parent.width
                        height: 32

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Volume"
                            font: volume.look.titleFont
                            color: volume.look.text
                        }

                        Raised {
                            anchors.right: parent.right
                            anchors.rightMargin: 3
                            visible: audio.devices.length > 1
                            look: volume.look
                            glyph: popup.devicesOpen ? volume.settings.popupIcons.collapse : volume.settings.popupIcons.expand
                            fill: popup.devicesOpen ? volume.look.accent : volume.look.face
                            Accessible.name: popup.devicesOpen ? "Hide output devices" : "Choose output device"
                            onClicked: popup.devicesOpen = !popup.devicesOpen
                        }
                    }

                    Row {
                        width: parent.width
                        spacing: 12

                        Text {
                            id: levelText

                            text: audio.muted ? "Mute" : `${audio.volume}%`
                            font: volume.look.bigFont
                            color: volume.look.text
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - levelText.width - 12
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                            text: audio.deviceName || "No output device"
                            textFormat: Text.PlainText
                            font: volume.look.smallFont
                            color: volume.look.secondary
                        }
                    }

                    RowLayout {
                        width: parent.width
                        spacing: 10

                        Raised {
                            look: volume.look
                            enabled: audio.available
                            glyph: volume.icon(audio.volume, audio.muted)
                            glyphSize: 16
                            fill: audio.muted ? volume.look.coral : volume.look.face
                            Accessible.name: audio.muted ? "Unmute" : "Mute"
                            onClicked: audio.toggleMute()
                        }

                        BrutSlider {
                            Layout.fillWidth: true
                            look: volume.look
                            from: 0
                            to: 100
                            value: audio.volume
                            enabled: audio.available
                            onMoved: audio.setVolume(Math.round(value))
                            onPressedChanged: {
                                if (!pressed && volume.settings.beepOnRelease)
                                    audio.beep()
                            }
                            Accessible.name: "Volume"
                        }
                    }

                    Column {
                        width: parent.width
                        visible: popup.devicesOpen && audio.devices.length > 1
                        spacing: 8

                        Repeater {
                            model: audio.devices

                            delegate: Raised {
                                required property var modelData

                                look: volume.look
                                width: parent.width - 3
                                glyph: modelData.current ? volume.settings.popupIcons.check : volume.settings.popupIcons.device
                                label: modelData.name
                                fill: modelData.current ? volume.look.accent : volume.look.face
                                onClicked: {
                                    audio.setDevice(modelData.id)
                                    popup.devicesOpen = false
                                }
                            }
                        }
                    }

                    Row {
                        width: parent.width - 3
                        spacing: 10

                        Raised {
                            id: appsButton

                            visible: volume.settings.showApps && audio.apps.length > 0
                            look: volume.look
                            width: (parent.width - 10) / 2
                            label: "Apps"
                            glyph: popup.appsOpen ? volume.settings.popupIcons.collapse : volume.settings.popupIcons.expand
                            fill: popup.appsOpen ? volume.look.purple : volume.look.face
                            Accessible.name: popup.appsOpen ? "Hide app volumes" : "Show app volumes"
                            onClicked: popup.appsOpen = !popup.appsOpen
                        }

                        Raised {
                            look: volume.look
                            width: appsButton.visible ? (parent.width - 10) / 2 : parent.width
                            label: "Settings"
                            glyph: volume.settings.popupIcons.open
                            Accessible.name: "Sound settings"
                            onClicked: {
                                Qt.openUrlExternally("ms-settings:sound")
                                popup.close()
                            }
                        }
                    }
                }

                Card {
                    visible: popup.appsOpen && volume.settings.showApps && audio.apps.length > 0
                    look: volume.look
                    width: parent.width
                    spacing: 12

                    Repeater {
                        model: audio.apps

                        delegate: RowLayout {
                            id: app

                            required property var modelData

                            width: parent.width
                            spacing: 10

                            Raised {
                                Layout.preferredWidth: 36
                                Layout.preferredHeight: 36
                                look: volume.look
                                image: app.modelData.icon
                                fill: app.modelData.muted ? volume.look.coral : volume.look.face
                                Accessible.name: app.modelData.muted ? `Unmute ${app.modelData.name}` : `Mute ${app.modelData.name}`
                                onClicked: audio.setAppMuted(app.modelData.key, !app.modelData.muted)
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                RowLayout {
                                    Layout.fillWidth: true

                                    Text {
                                        Layout.fillWidth: true
                                        text: app.modelData.name
                                        textFormat: Text.PlainText
                                        elide: Text.ElideRight
                                        font: volume.look.smallFont
                                        color: volume.look.text
                                    }

                                    Text {
                                        text: app.modelData.muted ? "Muted" : Math.round(appSlider.value)
                                        font: volume.look.smallFont
                                        color: volume.look.secondary
                                    }
                                }

                                BrutSlider {
                                    id: appSlider

                                    Layout.fillWidth: true
                                    look: volume.look
                                    fill: volume.look.purple
                                    from: 0
                                    to: 100
                                    value: app.modelData.volume
                                    opacity: app.modelData.muted ? 0.5 : 1
                                    onMoved: audio.setAppVolume(app.modelData.key, Math.round(value))
                                    onPressedChanged: {
                                        if (!pressed && volume.settings.beepOnRelease)
                                            audio.beep()
                                    }
                                    Accessible.name: `${app.modelData.name} volume`
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
