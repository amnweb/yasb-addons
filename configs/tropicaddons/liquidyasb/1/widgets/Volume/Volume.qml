pragma ComponentBehavior: Bound

import "../_optical/PrismStrings.js" as Strings
import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../_optical" as Glass

Item {
    id: volume
    FontLoader { id: roundedFont; source: Qt.resolvedUrl("../../assets/MaterialSymbolsRounded.ttf") }
    readonly property bool useRounded: roundedFont.status === FontLoader.Ready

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
        property string mutedText: Strings.tr("Muted")
        property string noDeviceText: Strings.tr("No Device")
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
        popupTitleFont.pixelSize: 20
        popupTitleFont.weight: 600
        // Popup icons; device is the speaker on each output device
        readonly property PopupIcons popupIcons: PopupIcons {
            check: volume.useRounded ? "\ue668" : "\ue73e"
            open: volume.useRounded ? "\ue89e" : "\ue76c"
            expand: volume.useRounded ? "\ue5cf" : "\ue70d"
            collapse: volume.useRounded ? "\ue5ce" : "\ue70e"
            device: volume.useRounded ? "\ue32d" : "\ue7f5"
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
    readonly property bool reducedMotion: bar?.reducedMotion === true || Qt.styleHints.accessibility?.motionPreference === 1 || Environment.value("PRISM_REDUCED_MOTION") === "1"
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: volume.theme
        popupWidth: 350
        iconFont.family: volume.useRounded ? roundedFont.name : theme.bar.iconFont.family
        iconSize: volume.useRounded ? 17 : 15
        icons: volume.useRounded ? ["\ue04e", "\ue04d", "\ue050", "\ue050"] : ["\ue992", "\ue993", "\ue994", "\ue995"]
        mutedIcon: volume.useRounded ? "\ue04f" : "\ue74f"
        popupIconFont.family: volume.useRounded ? roundedFont.name : theme.popup.iconFont.family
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
            popup.devicesOpen = true
            popup.appsOpen = settings.appsExpanded
            placePopup()
            popup.open()
        }
    }

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: audio.muted ? Strings.tr("Volume, muted") : Strings.tr("Volume %1%").arg(audio.volume)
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

    component IconButton: Glass.GlassAction { systemReducedMotion: volume.reducedMotion; 
        id: button
        property string glyph
        property int iconSize: 14
        property font iconFont: volume.settings.popupIconFont
        property string tip
        opticalKind: "volume-icon"
        opticalCornerRadius: Math.min(8,height/2,width/2)
        quiet: true
        padding: 0; leftPadding: 0; rightPadding: 0; topPadding: 0; bottomPadding: 0
        implicitWidth: Math.max(32,iconSize + 12)
        implicitHeight: Math.max(32,iconSize + 12)
        opacity: enabled ? 1 : 0.4
        selectedFill: volume.settings.popupSelectedColor
        ToolTip.visible: hovered && tip !== ""
        ToolTip.delay: 500
        ToolTip.text: tip
        contentItem: Text {
            text: button.glyph
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            color: volume.settings.popupTextColor
            opacity: button.checked || button.hovered ? 1 : 0.65
            font.family: button.iconFont.family
            font.weight: button.iconFont.weight
            font.variableAxes: button.iconFont.variableAxes
            font.pixelSize: button.iconSize
        }
    }

    BackdropPopup {
        id: popup
        property real reveal: 0
        property bool devicesOpen: true
        property bool appsOpen: false
        title: Strings.tr("Volume")
        width: volume.settings.popupWidth
        height: Math.min(popupContent.implicitHeight, viewport.limit)
        anchor: volume
        font: volume.settings.popupFont
        theme: volume.theme
        backdropItem: surface
        enter: NumberAnimation { target: popup; property: "reveal"; to: 1; duration: volume.reducedMotion ? 0 : volume.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: popup; property: "reveal"; to: 0; duration: volume.reducedMotion ? 0 : volume.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onVisibleChanged: { if (!visible) reveal = 0 }

        Rectangle {
            id: surface
            Glass.PopupLight { systemReducedMotion: volume.reducedMotion; }
            anchors.fill: parent
            radius: volume.settings.popupRadius
            color: volume.settings.popupColor
            border.width: 1
            border.color: volume.settings.popupBorderColor
            // The sliders draw with the palette's accent
            // Active and inactive only, so disabled controls keep the style's dimmed colours
            palette.active.accent: volume.settings.accentColor
            palette.inactive.accent: volume.settings.accentColor
            opacity: popup.reveal
            scale: 0.90 + popup.reveal * 0.10
            transformOrigin: volume.edge === "bottom" ? Item.Bottom : Item.Top

            Glass.PopupViewport {
                id: viewport
                trigger: volume
                gap: volume.settings.popupGap
                contentHeight: popupContent.implicitHeight
                ColumnLayout {
                    id: popupContent
                    width: parent.width
                    spacing: 0

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 16
                        Layout.rightMargin: 16
                        Layout.topMargin: 12
                        Layout.bottomMargin: 8
                        spacing: 4

                        Text {
                            Layout.fillWidth: true
                            text: audio.devices.length > 1 ? Strings.tr("Audio output") : (audio.deviceName || Strings.tr("No audio device"))
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            color: volume.settings.popupTextColor
                            font: volume.settings.popupTitleFont
                        }
                        IconButton {
                            visible: false
                            glyph: popup.devicesOpen ? volume.settings.popupIcons.collapse : volume.settings.popupIcons.expand
                            iconSize: 12
                            checked: popup.devicesOpen
                            tip: Strings.tr("Output devices")
                            onClicked: popup.devicesOpen = !popup.devicesOpen
                            Accessible.name: popup.devicesOpen ? Strings.tr("Hide output devices") : Strings.tr("Choose output device")
                        }
                    }
                    // The header's bottom line
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.bottomMargin: 8
                        implicitHeight: 1
                        color: volume.settings.popupDividerColor
                    }

                    Column {
                        Layout.fillWidth: true
                        Layout.leftMargin: 12
                        Layout.rightMargin: 12
                        Layout.bottomMargin: 8
                        visible: audio.devices.length > 1
                        spacing: 5

                        Repeater {
                            model: audio.devices
                            delegate: Rectangle {
                                id: device
                                property bool opticalHover: true
                                property string opticalKind: "volume-device"
                                property real opticalCornerRadius: radius

                                required property var modelData

                                width: parent.width
                                height: 38
                                radius: 11
                                color: modelData.current ? volume.settings.popupSelectedColor : volume.settings.popupCardColor
                                Accessible.role: Accessible.RadioButton
                                Accessible.name: modelData.name
                                Accessible.checked: modelData.current
                                function selectDevice() {
                                    audio.setDevice(modelData.id)
                                    popup.devicesOpen = true
                                }
                                activeFocusOnTab: true
                                border.width: activeFocus ? 2 : 0
                                border.color: Qt.alpha(volume.settings.popupTextColor,0.55)
                                Accessible.onPressAction: selectDevice()
                                Keys.onPressed: event => {
                                    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                                        event.accepted = true
                                        if (!event.isAutoRepeat) device.selectDevice()
                                    }
                                }

                                Text {
                                    x: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: volume.useRounded && /headphone|headset|kulakl|earbud/i.test(String(device.modelData.name)) ? "\uf01f" : volume.settings.popupIcons.device
                                    color: volume.settings.popupTextColor
                                    opacity: device.modelData.current ? 1 : 0.75
                                    font.family: volume.settings.popupIconFont.family
                                    font.weight: volume.settings.popupIconFont.weight
                                    font.variableAxes: volume.settings.popupIconFont.variableAxes
                                    font.pixelSize: volume.settings.deviceIconSize
                                }

                                Text {
                                    x: 36
                                    width: parent.width - 72
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: device.modelData.name
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    color: device.modelData.current ? volume.settings.popupTextColor : volume.settings.popupSecondaryTextColor
                                    font: volume.settings.popupFont
                                }

                                Text {
                                    anchors.right: parent.right
                                    anchors.rightMargin: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: device.modelData.current
                                    text: volume.settings.popupIcons.check
                                    color: volume.settings.accentColor
                                    font.family: volume.settings.popupIconFont.family
                                    font.weight: volume.settings.popupIconFont.weight
                                    font.variableAxes: volume.settings.popupIconFont.variableAxes
                                    font.pixelSize: volume.settings.checkIconSize
                                }

                                MouseArea {
                                    id: deviceArea
                                    property Item opticalOwner: device
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: { device.forceActiveFocus(Qt.MouseFocusReason); device.selectDevice() }
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 12
                        Layout.rightMargin: 12
                        Layout.topMargin: 4
                        Layout.bottomMargin: 12
                        spacing: 4

                        IconButton {
                            glyph: volume.icon(audio.volume, audio.muted)
                            iconSize: 16
                            // The bar's speaker icon, so the bar's icon font
                            iconFont: volume.settings.iconFont
                            enabled: audio.available
                            tip: audio.muted ? Strings.tr("Unmute") : Strings.tr("Mute")
                            onClicked: audio.toggleMute()
                            Accessible.name: audio.muted ? Strings.tr("Unmute") : Strings.tr("Mute")
                        }
                        Glass.GlassSlider { systemReducedMotion: volume.reducedMotion; 
                            accent: volume.theme.colors.accent
                            darkSurface: volume.theme.dark
                            Layout.fillWidth: true
                            Layout.preferredHeight: 32
                            focusPolicy: Qt.StrongFocus
                            from: 0
                            to: 100
                            value: audio.volume
                            enabled: audio.available
                            onMoved: audio.setVolume(Math.round(value))
                            onPressedChanged: {
                                if (!pressed && volume.settings.beepOnRelease)
                                    audio.beep()
                            }
                            Accessible.name: Strings.tr("Volume")
                        }
                        Text {
                            Layout.preferredWidth: 38
                            horizontalAlignment: Text.AlignRight
                            text: audio.available ? Math.round(audio.volume)+"%" : "—"
                            color: volume.settings.popupTextColor
                            font: volume.settings.popupFont
                        }
                        IconButton {
                            visible: volume.settings.showApps && audio.apps.length > 0
                            glyph: popup.appsOpen ? volume.settings.popupIcons.collapse : volume.settings.popupIcons.expand
                            iconSize: 12
                            checked: popup.appsOpen
                            tip: Strings.tr("App volumes")
                            onClicked: popup.appsOpen = !popup.appsOpen
                            Accessible.name: popup.appsOpen ? Strings.tr("Hide app volumes") : Strings.tr("Show app volumes")
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.leftMargin: 12
                        Layout.rightMargin: 12
                        Layout.bottomMargin: 12
                        visible: popup.appsOpen && volume.settings.showApps && audio.apps.length > 0
                        implicitHeight: apps.implicitHeight + 12
                        radius: 8
                        color: volume.settings.popupCardColor
                        border.width: 1
                        border.color: volume.settings.popupCardBorderColor

                        Column {
                            id: apps
                            x: 12
                            y: 6
                            width: parent.width - 24

                            Repeater {
                                model: audio.apps
                                delegate: RowLayout {
                                    id: app

                                    required property var modelData

                                    width: apps.width
                                    spacing: 8

                                    Rectangle {
                                        id: muteTarget
                                        Layout.preferredWidth: 36
                                        Layout.preferredHeight: 36
                                        radius: 6
                                        property bool opticalHover: true
                                        property string opticalKind: "volume-app-icon"
                                        property real opticalCornerRadius: radius
                                        color: "transparent"
                                        Accessible.role: Accessible.Button
                                        Accessible.name: app.modelData.muted ? Strings.tr("Unmute %1").arg(app.modelData.name) : Strings.tr("Mute %1").arg(app.modelData.name)
                                        function toggleAppMute() { audio.setAppMuted(app.modelData.key, !app.modelData.muted) }
                                        activeFocusOnTab: true
                                        border.width: activeFocus ? 2 : 0
                                        border.color: Qt.alpha(volume.settings.popupTextColor,0.55)
                                        Accessible.onPressAction: toggleAppMute()
                                        Keys.onPressed: event => {
                                            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                                                event.accepted = true
                                                if (!event.isAutoRepeat) muteTarget.toggleAppMute()
                                            }
                                        }
                                        ToolTip.visible: iconArea.containsMouse
                                        ToolTip.delay: 500
                                        ToolTip.text: app.modelData.muted ? Strings.tr("Unmute") : Strings.tr("Mute")

                                        Image {
                                            anchors.centerIn: parent
                                            width: 20
                                            height: 20
                                            source: app.modelData.icon
                                            sourceSize: Qt.size(40, 40)
                                            opacity: app.modelData.muted ? 0.5 : 1
                                            layer.enabled: app.modelData.muted
                                            layer.effect: MultiEffect {
                                                saturation: -1
                                            }
                                        }

                                        MouseArea {
                                            id: iconArea
                                            property Item opticalOwner: parent
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: { muteTarget.forceActiveFocus(Qt.MouseFocusReason); muteTarget.toggleAppMute() }
                                        }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 0

                                        RowLayout {
                                            Layout.fillWidth: true
                                            Layout.topMargin: 6

                                            Text {
                                                Layout.fillWidth: true
                                                text: app.modelData.name
                                                textFormat: Text.PlainText
                                                elide: Text.ElideRight
                                                color: app.modelData.muted ? volume.settings.popupTertiaryTextColor : volume.settings.popupSecondaryTextColor
                                                font: volume.settings.popupSmallFont
                                            }
                                            Text {
                                                text: app.modelData.muted ? Strings.tr("Muted") : Math.round(appSlider.value)+"%"
                                                color: volume.settings.popupTertiaryTextColor
                                                font: volume.settings.popupSmallFont
                                            }
                                        }
                                        Glass.GlassSlider { systemReducedMotion: volume.reducedMotion; 
                                            accent: volume.theme.colors.accent
                                            darkSurface: volume.theme.dark
                                            id: appSlider
                                            Layout.fillWidth: true
                                            Layout.preferredHeight: 32
                                            focusPolicy: Qt.StrongFocus
                                            from: 0
                                            to: 100
                                            value: app.modelData.volume
                                            opacity: app.modelData.muted ? 0.5 : 1
                                            onMoved: audio.setAppVolume(app.modelData.key, Math.round(value))
                                            onPressedChanged: {
                                                if (!pressed && volume.settings.beepOnRelease)
                                                    audio.beep()
                                            }
                                            Accessible.name: Strings.tr("Volume of %1").arg(app.modelData.name)
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.leftMargin: 1
                        Layout.rightMargin: 1
                        Layout.bottomMargin: 1
                        implicitHeight: 40
                        property bool opticalHover: true
                        property string opticalKind: "volume-footer"
                        property bool opticalBottomOnly: true
                        property real opticalCornerRadius: bottomLeftRadius
                        bottomLeftRadius: volume.settings.popupRadius - 1
                        bottomRightRadius: volume.settings.popupRadius - 1
                        color: volume.settings.popupSecondaryBackgroundColor
                        Accessible.role: Accessible.Link
                        Accessible.name: Strings.tr("Sound settings")
                        function openSoundSettings() {
                            Qt.openUrlExternally("ms-settings:sound")
                            popup.close()
                        }
                        activeFocusOnTab: true
                        border.width: activeFocus ? 2 : 0
                        border.color: Qt.alpha(volume.settings.popupTextColor,0.55)
                        Accessible.onPressAction: openSoundSettings()
                        Keys.onPressed: event => {
                            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                                event.accepted = true
                                if (!event.isAutoRepeat) footerArea.parent.openSoundSettings()
                            }
                        }

                        Rectangle {
                            width: parent.width
                            height: 1
                            color: volume.settings.popupDividerColor
                        }

                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 15
                            anchors.verticalCenter: parent.verticalCenter
                            text: Strings.tr("Sound settings")
                            color: footerArea.containsMouse ? volume.settings.popupTextColor : volume.settings.popupSecondaryTextColor
                            font: volume.settings.popupSmallFont
                        }

                        Text {
                            anchors.right: parent.right
                            anchors.rightMargin: 14
                            anchors.verticalCenter: parent.verticalCenter
                            text: volume.settings.popupIcons.open
                            color: volume.settings.popupTextColor
                            opacity: footerArea.containsMouse ? 1 : 0.75
                            font.family: volume.settings.popupIconFont.family
                            font.weight: volume.settings.popupIconFont.weight
                            font.variableAxes: volume.settings.popupIconFont.variableAxes
                            font.pixelSize: volume.settings.footerIconSize
                        }

                        MouseArea {
                            id: footerArea
                            property Item opticalOwner: parent
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: parent.openSoundSettings()
                        }
                    }
                }
            }
        }
    }
}



