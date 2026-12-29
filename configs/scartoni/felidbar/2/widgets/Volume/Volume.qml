pragma ComponentBehavior: Bound

import QtQuick
import "../../themes" as Themes
import "../../layouts" as Layouts
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Themes
import "../../components"
import "../../components/Audio"
import "../../themes/ColorSchemes"

Item {
    id: volume

    component Settings: QtObject {
        required property Theme theme

        // Label placeholders: {level}, the volume as 30%, or mutedText while muted and noDeviceText without an output
        // device; {device}, the output device's name. Empty shows only the icon
        property string label: ""
        property string mutedText: "mudo"
        property string noDeviceText: ColorSchemes.translate("volume.noDevice")
        // Percentage points per wheel step
        property int scrollStep: 2
        property bool invertWheel: false
        // Windows' default sound when a slider is let go, to hear the new level
        property bool beepOnRelease: true
        property int popupWidth: 364
        // The first icon represents 0%; the rest range from quietest to loudest.
        property list<string> icons: ["\ue04e", "\ue04d", "\ue050"]
        property string mutedIcon: "\ue04f"
        property int iconSize: 24
        // Volumes of the apps playing, under the master slider; appsExpanded opens them with the popup
        property bool showApps: true
        property bool appsExpanded: false
        property color textColor: theme.colors.text
        property font font
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        property color popupColor: theme.popup.background
        property real popupRadius: 26
        property real popupGap: theme.popup.gap
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 13
        property font popupSmallFont
        popupSmallFont.family: theme.popup.font.family
        popupSmallFont.pixelSize: 12
        property font popupTitleFont
        popupTitleFont.family: theme.popup.font.family
        popupTitleFont.pixelSize: 22
        popupTitleFont.weight: Font.DemiBold
        property font popupIconFont
        popupIconFont.family: theme.popup.iconFont.family
        popupIconFont.weight: theme.popup.iconFont.weight
        popupIconFont.variableAxes: theme.popup.iconFont.variableAxes
        property int popupOpenDuration: theme.popup.openDuration
        property int popupCloseDuration: theme.popup.closeDuration
        property color popupTextColor: theme.colors.text
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color popupHoverColor: theme.colors.controlHover
        property color popupCardColor: theme.colors.card
        // Text and accent in the popup
        property color accentColor: theme.colors.accent
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: volume.theme
        label: "{level}"
        mutedText: "mudo"
        noDeviceText: ColorSchemes.translate("volume.noDevice")
        scrollStep: 2
        showApps: true
        appsExpanded: true
        textColor: theme.colors.accent
    }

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
        if (!popup.manuallyPositioned)
            popup.placeOnMonitor(volume, settings.popupGap, "center")
    }

    function togglePopup() {
        if (popup.visible)
            popup.close()
        else {
            if (settings.showApps)
                audio.refreshApps()
            contentLoader.active = true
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
    Accessible.name: audio.muted ? ColorSchemes.translate("volume.volumeMuted") : ColorSchemes.translate("volume.percentLabel").arg(audio.volume)
    Accessible.expanded: popup.visible
    Accessible.onPressAction: togglePopup()
    Keys.onReturnPressed: togglePopup()
    Keys.onEnterPressed: togglePopup()
    Keys.onSpacePressed: togglePopup()

    Component.onDestruction: popup.hide()

    readonly property AudioOutput audio: SharedOutput

    Connections {
        target: audio
        function onAvailableChanged() { masterWheel.reset() }
    }

    AudioWheelLevel {
        id: masterWheel
        actual: audio.volume
        deviceName: audio.deviceName
        onCommit: value => audio.setVolume(value)
    }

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
        spacing: 4

        Item {
            anchors.verticalCenter: parent.verticalCenter
            // Keep the same inset on both sides of the visible glyph, even when the waves change.
            readonly property int glyphInset: 2
            width: speakerMetrics.tightBoundingRect.width + 2 * glyphInset
            height: speakerIcon.implicitHeight

            TextMetrics {
                id: speakerMetrics
                font: speakerIcon.font
                text: speakerIcon.text
            }

            Text {
                id: speakerIcon
                objectName: "icon"
                x: parent.glyphInset - speakerMetrics.tightBoundingRect.x
                text: volume.icon(audio.volume, audio.muted)
                color: speakerHover.color
                font.family: volume.settings.iconFont.family
                font.weight: volume.settings.iconFont.weight
                font.variableAxes: volume.settings.iconFont.variableAxes
                font.pixelSize: audio.muted ? Math.min(volume.settings.iconSize, volume.theme.bar.iconFont.pixelSize)
                    : volume.settings.iconSize

                BarIconHover {
                    id: speakerHover
                    theme: volume.theme
                    baseColor: volume.settings.textColor
                    hovered: volumeArea.containsMouse
                }
            }
        }

        Label {
            objectName: "label"
            anchors.verticalCenter: parent.verticalCenter
            visible: volume.bar.widgetText.Volume && text !== ""
            text: volume.text
            textFormat: Text.PlainText
            color: speakerHover.color
            font: volume.settings.font
        }
    }

    MouseArea {
        id: volumeArea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton)
                volume.togglePopup()
            else
                audio.toggleMute()
        }
        VolumeWheel {
            enabled: audio.available
            onAdjust: delta => masterWheel.adjust(delta)
        }
    }

    BarInfoToolTip {
        bar: volume.bar
        anchorItem: volume
        hoverRequested: volumeArea.containsMouse && !volumeArea.pressed && !popup.visible
        tonalDetail: true
        badgeTone: audio.muted ? volume.theme.colors.warning : volume.theme.colors.accent
        text: audio.available ? audio.deviceName || ColorSchemes.translate("volume.chooseOutput")
            : ColorSchemes.translate("volume.noOutputDevice")
        detail: !audio.available ? "" : audio.muted ? ColorSchemes.translate("volume.volumeMuted")
            : ColorSchemes.translate("volume.percentLabel").arg(audio.volume)
    }

    component VolumeWheel: AudioWheel {
        step: volume.settings.invertWheel ? -volume.settings.scrollStep : volume.settings.scrollStep
    }

    component VolumeButton: Button {
        id: control

        property bool emphasized: false
        property bool leadingText: false
        property bool wrapLabel: false
        property color surfaceColor: volume.settings.popupCardColor
        property string prefix: ""
        property string suffix: ""
        property string hint: ""

        implicitHeight: wrapLabel ? Math.max(34, buttonLabel.contentHeight + 12) : 34
        leftPadding: 12
        rightPadding: 12
        topPadding: 0
        bottomPadding: 0
        font: volume.settings.popupFont

        contentItem: RowLayout {
            spacing: 8

            Text {
                Layout.alignment: Qt.AlignVCenter
                visible: control.prefix !== ""
                text: control.prefix
                font.family: volume.settings.popupIconFont.family
                font.weight: volume.settings.popupIconFont.weight
                font.variableAxes: volume.settings.popupIconFont.variableAxes
                font.pixelSize: 17
                color: control.enabled ? volume.settings.accentColor : volume.theme.colors.textDisabled
                Accessible.ignored: true
            }

            Text {
                id: buttonLabel

                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: control.text
                textFormat: Text.PlainText
                font: control.font
                wrapMode: control.wrapLabel ? Text.Wrap : Text.NoWrap
                maximumLineCount: control.wrapLabel ? 2 : 1
                elide: Text.ElideRight
                horizontalAlignment: control.leadingText ? Text.AlignLeft : Text.AlignHCenter
                color: !control.enabled ? volume.theme.colors.textDisabled
                    : volume.settings.popupTextColor
            }

            Text {
                Layout.alignment: Qt.AlignVCenter
                visible: control.suffix !== ""
                text: control.suffix
                font.family: volume.settings.popupIconFont.family
                font.weight: volume.settings.popupIconFont.weight
                font.variableAxes: volume.settings.popupIconFont.variableAxes
                font.pixelSize: 16
                color: !control.enabled ? volume.theme.colors.textDisabled
                    : control.emphasized ? volume.settings.accentColor : volume.settings.popupSecondaryTextColor
                Accessible.ignored: true
            }
        }

        background: Rectangle {
            radius: height / 2
            color: !control.enabled ? control.surfaceColor
                : control.down ? volume.theme.colors.controlPressed
                : control.hovered ? volume.settings.popupHoverColor
                : control.emphasized ? Qt.tint(control.surfaceColor, Qt.alpha(volume.settings.accentColor, 0.08))
                : control.surfaceColor
            border.width: control.visualFocus ? 1 : 0
            border.color: volume.settings.accentColor
        }

        HoverHandler { enabled: control.enabled; cursorShape: Qt.PointingHandCursor }
        VolumeHint {
            anchorItem: control
            requested: control.hovered && text !== "" && !control.down && popup.visible
            text: control.hint || (control.wrapLabel && buttonLabel?.truncated ? control.text : "")
        }
    }

    component VolumeHint: BarInfoToolTip {
        id: hint
        bar: volume.bar
        insidePopup: true
        delay: 500
        contentItem: Label {
            text: hint.text
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            color: volume.theme.colors.text
            font: volume.settings.popupFont
        }
    }

    component FelidSlider: Slider {
        id: slider

        property bool muted: false
        property int trackHeight: 6
        signal wheelAdjusted(real delta)
        readonly property color levelColor: !enabled ? volume.theme.colors.textDisabled
            : muted ? volume.settings.popupSecondaryTextColor : volume.settings.accentColor

        from: 0
        to: 100
        stepSize: 1
        wheelEnabled: false
        leftPadding: 1
        rightPadding: 1
        topPadding: 0
        bottomPadding: 0
        implicitHeight: 28

        background: Item {
            id: track

            x: slider.leftPadding
            y: (slider.height - height) / 2
            width: slider.availableWidth
            height: slider.trackHeight

            readonly property real handleStart: slider.handle.x - x
            readonly property real handleEnd: handleStart + slider.handle.width

            Rectangle {
                anchors.left: slider.mirrored ? undefined : parent.left
                anchors.right: slider.mirrored ? parent.right : undefined
                width: Math.max(0, (slider.mirrored ? track.width - track.handleEnd : track.handleStart) - 3)
                height: track.height
                radius: height / 2
                color: slider.levelColor
            }

            Rectangle {
                anchors.left: slider.mirrored ? parent.left : undefined
                anchors.right: slider.mirrored ? undefined : parent.right
                width: Math.max(0, (slider.mirrored ? track.handleStart : track.width - track.handleEnd) - 3)
                height: track.height
                radius: height / 2
                color: Qt.alpha(slider.levelColor, 0.25)
            }
        }

        handle: Rectangle {
            x: slider.leftPadding + slider.visualPosition * (slider.availableWidth - width)
            y: (slider.height - height) / 2
            width: slider.pressed ? 3 : 4
            height: Math.min(slider.height - 2, slider.hovered ? 24 : 20)
            radius: width / 2
            color: slider.levelColor

            Rectangle {
                anchors.fill: parent
                anchors.margins: -4
                radius: 6
                visible: slider.visualFocus
                color: "transparent"
                border.color: volume.settings.accentColor
            }
        }

        HoverHandler { enabled: slider.enabled; cursorShape: Qt.PointingHandCursor }
        VolumeWheel {
            enabled: slider.enabled && !slider.pressed
            onAdjust: delta => slider.wheelAdjusted(delta)
        }
    }

    HoverHandler { id: triggerHover }

    MovableBackdropPopup {
        id: popup
        readonly property VolumeView view: contentLoader.item as VolumeView
        dragHandle: null
        Component.onCompleted: Qt.callLater(() => (volume.bar as Layouts.PopupWatchingBar)?.watchPopup(popup, () => volume.togglePopup(),
            () => triggerHover.hovered, () => panelHover.hovered, null))

        property real reveal: 0
        property bool devicesOpen: false
        property bool appsOpen: false

        title: ColorSchemes.translate("common.volume")
        width: Math.min(volume.settings.popupWidth, volume.Screen.width - 16)
        height: Math.min((view?.contentHeight ?? 0) + 28, Math.max(1, popup.monitorHeight
            - volume.bar.height - volume.settings.popupGap - 8))
        anchor: volume
        font: volume.settings.popupFont
        theme: volume.theme
        backdropItem: surface
        enter: NumberAnimation { target: popup; property: "reveal"; to: 1; duration: volume.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: popup; property: "reveal"; to: 0; duration: volume.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onVisibleChanged: {
            if (!visible) {
                reveal = 0
                if (view)
                    view.contentY = 0
            }
        }

        PanelSurface {
            id: surface

            anchors.fill: parent
            radius: (volume.theme as Themes.FelidbarTheme)?.popupCornerRadius ?? volume.settings.popupRadius
            border.width: (volume.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
            border.color: volume.theme.popup.border
            color: ColorSchemes.popupSurface(volume.settings.popupColor)
            progress: popup.reveal
            HoverHandler { id: panelHover }

            PanelContentLoader {
                id: contentLoader
                anchors.fill: parent
                anchors.margins: 14
                panelVisible: popup.visible
                sourceComponent: VolumeView {}
            }

            component VolumeView: Flickable {
                id: scroll
                readonly property alias heading: panelHeading
                contentHeight: popupContent.implicitHeight
                contentWidth: width
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                flickableDirection: Flickable.VerticalFlick
                ScrollBar.vertical: ThemedScrollBar { ink: volume.settings.popupSecondaryTextColor }

                ColumnLayout {
                    id: popupContent

                    width: scroll.width - (scroll.contentHeight > scroll.height ? 9 : 0)
                    spacing: 7

                    Text {
                        id: panelHeading
                        Layout.fillWidth: true
                        Layout.leftMargin: 4
                        text: ColorSchemes.translate("common.volume")
                        color: volume.settings.accentColor
                        font: volume.settings.popupTitleFont
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: masterContent.implicitHeight + 20
                        radius: 20
                        color: Qt.tint(volume.settings.popupCardColor, Qt.alpha(volume.settings.accentColor, 0.08))

                        ColumnLayout {
                            id: masterContent
                            x: 12
                            y: 10
                            width: parent.width - 24
                            spacing: 4

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                ColumnLayout {
                                    spacing: 2

                                    Text {
                                        text: ColorSchemes.translate("volume.systemVolume")
                                        color: volume.settings.popupTextColor
                                        font: volume.settings.popupFont
                                    }

                                    Text {
                                        visible: !audio.available || audio.muted
                                        text: audio.available ? ColorSchemes.translate("common.muted") : ColorSchemes.translate("volume.noOutputDevice")
                                        color: volume.settings.popupSecondaryTextColor
                                        font: volume.settings.popupSmallFont
                                    }
                                }

                                Item { Layout.fillWidth: true }

                                Text {
                                    text: audio.available ? ColorSchemes.translate("format.percent").arg(Math.round(masterSlider.value)) : "—"
                                    color: audio.available && !audio.muted ? volume.settings.accentColor
                                        : volume.settings.popupSecondaryTextColor
                                    font.family: volume.settings.popupTitleFont.family
                                    font.pixelSize: 32
                                    font.weight: Font.DemiBold
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10

                                VolumeButton {
                                    id: masterMute
                                    objectName: "mute"
                                    Layout.preferredWidth: 34
                                    enabled: audio.available
                                    emphasized: audio.muted
                                    surfaceColor: volume.settings.popupColor
                                    leftPadding: 0
                                    rightPadding: 0
                                    Accessible.name: audio.muted ? ColorSchemes.translate("volume.unmuteSystemSound") : ColorSchemes.translate("volume.muteSystemSound")
                                    hint: audio.muted ? ColorSchemes.translate("common.unmute") : ColorSchemes.translate("volume.mute")
                                    onClicked: audio.toggleMute()

                                    VolumeWheel {
                                        enabled: masterMute.enabled
                                        onAdjust: delta => masterWheel.adjust(delta)
                                    }

                                    contentItem: Text {
                                        text: volume.icon(Math.round(masterSlider.value), audio.muted)
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                        color: masterMute.enabled ? volume.settings.accentColor : volume.theme.colors.textDisabled
                                        font.family: volume.settings.iconFont.family
                                        font.pixelSize: 17
                                    }
                                }

                                FelidSlider {
                                    id: masterSlider
                                    objectName: "masterVolume"
                                    Layout.fillWidth: true
                                    value: masterWheel.displayLevel
                                    enabled: audio.available
                                    muted: audio.muted
                                    onWheelAdjusted: delta => masterWheel.adjust(delta)
                                    onMoved: {
                                        const level = Math.round(value)
                                        masterWheel.reset()
                                        audio.setVolume(level)
                                    }
                                    onPressedChanged: {
                                        if (!pressed && enabled && volume.settings.beepOnRelease)
                                            audio.beep()
                                    }
                                    Accessible.name: ColorSchemes.translate("volume.systemVolume")
                                }
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4
                        Layout.topMargin: 2
                        text: ColorSchemes.translate("volume.audioOutput")
                        color: volume.settings.popupSecondaryTextColor
                        font: volume.settings.popupFont
                    }

                    VolumeButton {
                        Layout.fillWidth: true
                        visible: audio.devices.length > 1
                        text: audio.deviceName || ColorSchemes.translate("volume.chooseOutput")
                        leadingText: true
                        wrapLabel: true
                        emphasized: popup.devicesOpen
                        suffix: popup.devicesOpen ? "\ue5ce" : "\ue5cf"
                        Accessible.name: ColorSchemes.translate("volume.chooseAudioOutput").arg(text)
                        Accessible.expanded: popup.devicesOpen
                        onClicked: popup.devicesOpen = !popup.devicesOpen
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        visible: audio.devices.length <= 1
                        implicitHeight: Math.max(34, singleOutput.contentHeight + 12)
                        radius: height / 2
                        color: volume.settings.popupCardColor

                        Text {
                            id: singleOutput

                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            verticalAlignment: Text.AlignVCenter
                            text: audio.deviceName || ColorSchemes.translate("volume.noOutputDevice")
                            textFormat: Text.PlainText
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                            color: audio.available ? volume.settings.popupTextColor : volume.settings.popupSecondaryTextColor
                            font: volume.settings.popupFont

                            HoverHandler { id: singleOutputHover }
                            VolumeHint {
                                anchorItem: singleOutput
                                requested: singleOutputHover.hovered && singleOutput.truncated && popup.visible
                                text: singleOutput.text
                            }
                        }
                    }

                    Column {
                        Layout.fillWidth: true
                        visible: popup.devicesOpen && audio.devices.length > 1
                        spacing: 3

                        Repeater {
                            model: popup.visible && popup.devicesOpen ? audio.devices : []

                            delegate: VolumeButton {
                                required property var modelData

                                width: parent.width
                                text: modelData.name
                                leadingText: true
                                wrapLabel: true
                                emphasized: modelData.current
                                suffix: modelData.current ? "\ue668" : ""
                                Accessible.role: Accessible.RadioButton
                                Accessible.checked: modelData.current
                                onClicked: {
                                    if (!modelData.current) {
                                        masterWheel.reset()
                                        audio.setDevice(modelData.id)
                                    }
                                    popup.devicesOpen = false
                                }
                            }
                        }
                    }

                    VolumeButton {
                        Layout.fillWidth: true
                        Layout.topMargin: 2
                        visible: volume.settings.showApps
                        enabled: audio.apps.length > 0
                        text: ColorSchemes.translate("volume.appVolumeMixer")
                        leadingText: true
                        emphasized: popup.appsOpen && enabled
                        suffix: popup.appsOpen && enabled ? "\ue5ce" : enabled ? "\ue5cf" : ""
                        Accessible.expanded: popup.appsOpen && enabled
                        onClicked: popup.appsOpen = !popup.appsOpen
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4
                        visible: volume.settings.showApps && audio.apps.length === 0
                        text: ColorSchemes.translate("volume.noAppsWithAnAudioSession")
                        wrapMode: Text.Wrap
                        color: volume.settings.popupSecondaryTextColor
                        font: volume.settings.popupSmallFont
                    }

                    Flickable {
                        id: mixerScroll

                        Layout.fillWidth: true
                        Layout.preferredHeight: {
                            const budget = Math.min(208, Math.floor(popup.monitorHeight * 0.25))
                            if (contentHeight <= budget || audio.apps.length === 0)
                                return contentHeight

                            // Fit whole cards at the top and bottom of the scroll range.
                            const gap = mixerRows.spacing
                            const rowStride = (contentHeight + gap) / audio.apps.length
                            return Math.max(1, Math.floor((budget + gap) / rowStride)) * rowStride - gap
                        }
                        visible: volume.settings.showApps && popup.appsOpen && audio.apps.length > 0
                        contentWidth: width
                        contentHeight: mixerRows.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        flickableDirection: Flickable.VerticalFlick
                        interactive: contentHeight > height
                        onVisibleChanged: { if (!visible) contentY = 0 }
                        ScrollBar.vertical: ThemedScrollBar { ink: volume.settings.popupSecondaryTextColor }

                        Column {
                            id: mixerRows

                            width: mixerScroll.width - (mixerScroll.interactive ? 10 : 0)
                            spacing: 4

                            Repeater {
                                model: popup.visible && popup.appsOpen && volume.settings.showApps ? audio.apps : []

                                delegate: Rectangle {
                                    id: app
                                    required property var modelData
                                    property real requestedVolume: modelData.volume

                                    function setLevel(level: real) {
                                        const previous = Math.round(requestedVolume)
                                        requestedVolume = Math.max(0, Math.min(100, level))
                                        const rounded = Math.round(requestedVolume)
                                        if (rounded !== previous)
                                            audio.setAppVolume(modelData.key, rounded)
                                    }

                                    width: mixerRows.width
                                    height: appControls.implicitHeight + 8
                                    radius: 16
                                    color: volume.settings.popupCardColor

                                    RowLayout {
                                        id: appControls
                                        x: 8
                                        y: 4
                                        width: parent.width - 18
                                        spacing: 6

                                        VolumeButton {
                                            Layout.preferredWidth: 32
                                            implicitHeight: 32
                                            leftPadding: 0
                                            rightPadding: 0
                                            surfaceColor: volume.settings.popupColor
                                            emphasized: app.modelData.muted
                                            Accessible.name: app.modelData.muted ? ColorSchemes.translate("volume.unmute").arg(app.modelData.name)
                                                : ColorSchemes.translate("volume.muteDevice").arg(app.modelData.name)
                                            hint: app.modelData.muted ? ColorSchemes.translate("common.unmute") : ColorSchemes.translate("volume.mute")
                                            onClicked: audio.setAppMuted(app.modelData.key, !app.modelData.muted)

                                            VolumeWheel {
                                                onAdjust: delta => app.setLevel(app.requestedVolume + delta)
                                            }

                                            contentItem: Item {
                                                Image {
                                                    id: appIcon
                                                    anchors.centerIn: parent
                                                    width: 22
                                                    height: 22
                                                    source: app.modelData.icon
                                                    sourceSize: Qt.size(40, 40)
                                                    fillMode: Image.PreserveAspectFit
                                                    opacity: app.modelData.muted ? 0.45 : 1
                                                }

                                                Text {
                                                    anchors.centerIn: parent
                                                    visible: appIcon.status !== Image.Ready
                                                    text: volume.icon(Math.round(app.requestedVolume), app.modelData.muted)
                                                    color: volume.settings.accentColor
                                                    font.family: volume.settings.iconFont.family
                                                    font.pixelSize: 15
                                                }
                                            }
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            Layout.minimumWidth: 0
                                            spacing: 0

                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: 6

                                                Text {
                                                    id: appName

                                                    Layout.fillWidth: true
                                                    Layout.minimumWidth: 0
                                                    text: app.modelData.name
                                                    textFormat: Text.PlainText
                                                    elide: Text.ElideRight
                                                    color: volume.settings.popupTextColor
                                                    font: volume.settings.popupFont

                                                    HoverHandler { id: appNameHover }
                                                    VolumeHint {
                                                        anchorItem: appName
                                                        requested: appNameHover.hovered && appName.truncated && popup.visible
                                                        text: appName.text
                                                    }
                                                }

                                                Text {
                                                    visible: app.modelData.muted
                                                    text: ColorSchemes.translate("common.muted")
                                                    color: volume.settings.popupSecondaryTextColor
                                                    font: volume.settings.popupSmallFont
                                                }

                                                Text {
                                                    text: ColorSchemes.translate("format.percent").arg(Math.round(app.requestedVolume))
                                                    color: volume.settings.popupTextColor
                                                    font: volume.settings.popupFont
                                                }
                                            }

                                            FelidSlider {
                                                Layout.fillWidth: true
                                                implicitHeight: 20
                                                trackHeight: 5
                                                value: Math.round(app.requestedVolume)
                                                muted: app.modelData.muted
                                                Accessible.name: ColorSchemes.translate("common.volumeFor").arg(app.modelData.name)
                                                onWheelAdjusted: delta => app.setLevel(app.requestedVolume + delta)
                                                onMoved: app.setLevel(Math.round(value))
                                                onPressedChanged: {
                                                    if (!pressed && volume.settings.beepOnRelease)
                                                        audio.beep()
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    VolumeButton {
                        Layout.fillWidth: true
                        Layout.topMargin: 2
                        text: ColorSchemes.translate("common.soundSettings")
                        prefix: "\ue8b8"
                        emphasized: true
                        suffix: "\ue89e"
                        onClicked: {
                            Qt.openUrlExternally("ms-settings:sound")
                            popup.close()
                        }
                    }
                }
            }
        }
    }
}
