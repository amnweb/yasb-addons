pragma ComponentBehavior: Bound

import QtQuick
import "../../themes" as Themes
import "../../layouts" as Layouts
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Shapes
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../../components"
import "../../themes/ColorSchemes"

Item {
    id: media

    component PopupIcons: QtObject {
        property string app
        property string cover
        property string shuffle
        property string previous
        property string play
        property string pause
        property string next
        property string repeat
        property string repeatOne
    }

    component Settings: QtObject {
        required property Theme theme

        property bool hideEmpty: true
        // The album art on the bar, in a circle; the icon glyph, in iconFont, shows while there is none
        property bool showThumbnail: true
        property int thumbnailSize: 20
        property string icon: "\ue405"
        property int iconSize: theme.bar.iconFont.pixelSize
        property bool showArtist: false
        property bool showProgressRing: false
        property bool showProgress: false
        property int maxLabelWidth: 150
        property int popupWidth: 256
        property int imageSize: 236
        property int imageRadius: 20
        // Shuffle and repeat while they are on
        property color activeColor: theme.colors.success
        property color textColor: theme.colors.text
        property font font
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        property color primaryGlyphColor: theme.colors.textOnAccent
        property color popupColor: theme.popup.background
        property color popupTextColor: theme.colors.text
        property color popupCardColor: theme.colors.card
        property color tonalColor: Qt.tint(popupCardColor, Qt.alpha(accentColor, 0.13))
        property color buttonHoverColor: Qt.tint(popupColor, Qt.alpha(popupTextColor, 0.15))
        property real popupRadius: 24
        property real popupGap: theme.popup.gap
        property int popupOpenDuration: theme.popup.openDuration
        property int popupCloseDuration: theme.popup.closeDuration
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 13
        readonly property PopupIcons popupIcons: PopupIcons {
            // The player app's while it has no icon, and the album art's while there is none
            app: "\ue405"
            cover: "\ue405"
            shuffle: "\ue043"
            previous: "\ue045"
            play: "\ue037"
            pause: "\ue034"
            next: "\ue044"
            repeat: "\ue040"
            repeatOne: "\ue041"
        }
        property font popupIconFont
        popupIconFont.family: theme.popup.iconFont.family
        popupIconFont.weight: theme.popup.iconFont.weight
        popupIconFont.variableAxes: theme.popup.iconFont.variableAxes
        // Glyphs: the play button's, the other buttons', the player app's when it has no icon, and the one shown
        // without a cover
        property int playIconSize: 20
        property int controlIconSize: 16
        property int appIconSize: 16
        property int coverIconSize: 40
        // The track's title and artist, and the times beside the timeline
        property font trackTitleFont
        trackTitleFont.family: theme.popup.font.family
        trackTitleFont.pixelSize: 20
        trackTitleFont.weight: Font.Normal
        readonly property font lyricFont: Qt.font({ family: popupFont.family, pixelSize: 16 })
        readonly property font currentLyricFont: Qt.font({
            family: popupFont.family, pixelSize: 18, weight: Font.DemiBold
        })
        property font artistFont
        artistFont.family: theme.popup.font.family
        artistFont.pixelSize: 13
        artistFont.weight: Font.Normal
        property font timeFont
        timeFont.family: theme.popup.font.family
        timeFont.pixelSize: 11
        timeFont.weight: Font.Medium
        timeFont.features: ({ "tnum": 1 })
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color popupTertiaryTextColor: theme.colors.textTertiary
        property color popupHoverColor: theme.colors.controlHover
        property color progressTrackColor: theme.colors.controlPressed
        property color lyricUpcomingColor: Qt.tint(popupColor, Qt.alpha(lyricWordColor, 0.84))
        property color lyricWordColor: theme.colors.accent
        property color accentColor: theme.colors.accent
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: media.theme
        hideEmpty: true
        showThumbnail: true
        thumbnailSize: 13
        showArtist: true
        showProgressRing: true
        showProgress: false
        maxLabelWidth: 102
        iconSize: 18
        textColor: theme.colors.accent
    }

    readonly property string edge: bar.edge
    readonly property string label: player.title && media.settings.showArtist && player.artist
        ? `${player.title} - ${player.artist}` : player.title || player.appName
    readonly property var app: audio.apps.find(entry => (player.appId !== "" && entry.appId === player.appId)
        || (player.process !== "" && entry.process.toLowerCase() === player.process.toLowerCase())) ?? null

    function time(seconds: real): string {
        const total = Math.max(0, Math.floor(seconds))
        const pad = value => String(value).padStart(2, "0")
        const hours = Math.floor(total / 3600)
        const minutes = Math.floor(total % 3600 / 60)
        return hours > 0 ? `${hours}:${pad(minutes)}:${pad(total % 60)}` : `${minutes}:${pad(total % 60)}`
    }

    function placePopup() {
        if (!popup.manuallyPositioned)
            popup.place(media, edge, settings.popupGap, "center")
    }

    function openPopup() {
        audio.refreshApps()
        placePopup()
        popup.open()
    }

    function togglePopup() {
        if (popup.visible)
            popup.close()
        else
            openPopup()
    }

    readonly property bool shown: !settings.hideEmpty || player.available

    implicitWidth: shown ? row.implicitWidth : 0
    implicitHeight: shown ? row.implicitHeight + sideLabel.implicitHeight : 0
    // Move the media control toward the tray without changing slot spacing.
    transform: Translate { x: media.bar.vertical ? 0 : 2 }
    visible: shown
    onVisibleChanged: if (!visible) popup.hide()
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: player.available ? `${player.appName}: ${player.title}` : ColorSchemes.translate("media.nothingPlaying")
    Accessible.onPressAction: togglePopup()
    Keys.onReturnPressed: togglePopup()
    Keys.onSpacePressed: togglePopup()

    Component.onDestruction: popup.hide()

    readonly property NowPlaying player: (bar as Layouts.TopBarServices)?.mediaPlayer ?? localPlayer.createObject(media)
    Component {
        id: localPlayer
        NowPlaying {}
    }

    Binding {
        target: media.player
        property: "positionInterval"
        value: popup.visible ? 250 : 1000
    }

    LyricsController {
        id: lyrics
        player: media.player
        active: popup.visible && popup.showLyrics
        onFollowRequested: Qt.callLater(() => lyricsList?.followPosition())
        onResetRequested: lyricsList?.resetFollow()
    }

    AudioOutput { id: audio }

    Connections {
        target: media.Window.window
        function onVisibleChanged() {
            if (!media.Window.window?.visible)
                popup.hide()
        }
        function onXChanged() { if (popup.visible) media.placePopup() }
        function onYChanged() { if (popup.visible) media.placePopup() }
    }

    MouseArea {
        id: mediaArea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: media.togglePopup()
        onWheel: wheel => {
            const delta = wheel.angleDelta.y || wheel.angleDelta.x
            if (delta !== 0)
                player.switchSession(delta > 0 ? -1 : 1)
        }
    }

    BarInfoToolTip {
        bar: media.bar
        anchorItem: trackLabel
        maximumWidth: 208
        hoverRequested: mediaArea.containsMouse && !mediaArea.pressed && !popup.visible && player.available && text !== ""
        text: player.title || player.appName
        detail: player.title ? player.artist : ""
        extraContent: player.duration > 0 ? trackProgress : null

        Component {
            id: trackProgress

            RowLayout {
                id: previewTimeline

                readonly property real position: Math.max(0, Math.min(player.position, player.duration))
                readonly property real fraction: player.duration > 0 ? position / player.duration : 0

                spacing: 6

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 56
                    Layout.preferredHeight: 4
                    radius: height / 2
                    color: media.settings.progressTrackColor

                    Rectangle {
                        width: parent.width * previewTimeline.fraction
                        height: parent.height
                        radius: height / 2
                        color: media.settings.accentColor
                    }
                }

                Label {
                    text: `${media.time(previewTimeline.position)} / ${media.time(player.duration)}`
                    font: media.settings.timeFont
                    color: media.settings.popupSecondaryTextColor
                }
            }
        }
    }

    Row {
        id: row
        anchors.horizontalCenter: media.bar.vertical ? parent.horizontalCenter : undefined
        height: parent.height - sideLabel.implicitHeight
        spacing: 6

        Item {
            y: Math.round((parent.height - height) / 2) + (cover.visible ? 1 : 0)
            width: media.settings.showProgressRing ? media.settings.thumbnailSize + 5
                : media.settings.showThumbnail ? media.settings.thumbnailSize : media.settings.iconSize
            height: width
            Accessible.ignored: true

            BarIconHover {
                id: mediaHover
                theme: media.theme
                baseColor: media.settings.textColor
                hovered: mediaArea.containsMouse
            }

            Shape {
                id: progressRing
                readonly property real progress: visible && player.duration > 0
                    ? Math.min(1, Math.max(0, player.position / player.duration)) : 0

                anchors.fill: parent
                visible: media.settings.showProgressRing
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    fillColor: "transparent"
                    strokeColor: Qt.alpha(mediaHover.color, 0.24)
                    strokeWidth: 1.5
                    PathAngleArc {
                        centerX: progressRing.width / 2
                        centerY: progressRing.height / 2
                        radiusX: centerX - 1
                        radiusY: radiusX
                        startAngle: -90
                        sweepAngle: 360
                    }
                }

                ShapePath {
                    fillColor: "transparent"
                    strokeColor: progressRing.progress > 0 ? mediaHover.color : "transparent"
                    strokeWidth: 1.5
                    capStyle: ShapePath.RoundCap
                    PathAngleArc {
                        centerX: progressRing.width / 2
                        centerY: progressRing.height / 2
                        radiusX: centerX - 1
                        radiusY: radiusX
                        startAngle: -90
                        sweepAngle: 360 * progressRing.progress
                    }
                }
            }

            Item {
                id: cover
                anchors.centerIn: parent
                width: media.settings.thumbnailSize
                height: width
                visible: thumbnail.status === Image.Ready
                opacity: mediaArea.containsMouse ? 0.78 : 1

                Behavior on opacity { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

                layer.enabled: visible
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: coverCircle
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1
                }

                Image {
                    id: thumbnail
                    anchors.fill: parent
                    source: media.settings.showThumbnail && media.shown ? player.thumbnail : ""
                    sourceSize: Qt.size(media.settings.thumbnailSize * 2, media.settings.thumbnailSize * 2)
                    fillMode: Image.PreserveAspectCrop
                }

                Rectangle {
                    id: coverCircle
                    anchors.fill: parent
                    radius: width / 2
                    visible: false
                    layer.enabled: true
                }
            }

            Text {
                anchors.centerIn: parent
                visible: !cover.visible
                text: media.settings.icon
                color: mediaHover.color
                font.family: media.settings.iconFont.family
                font.weight: media.settings.iconFont.weight
                font.variableAxes: media.settings.iconFont.variableAxes
                font.pixelSize: media.settings.iconSize
            }
        }

        Label {
            id: trackLabel

            anchors.verticalCenter: parent.verticalCenter
            visible: player.available && media.bar.widgetText.Media && !media.bar.vertical && !media.bar.compactLabels
            text: titleMetrics.elidedText === media.label ? media.label
                : titleMetrics.elidedText.replace(/\s*(?:\u2026|\.{3})$/, "")
            textFormat: Text.PlainText
            color: mediaHover.color
            font: media.settings.font

            TextMetrics {
                id: titleMetrics
                font: trackLabel.font
                text: media.label
                elide: Text.ElideRight
                elideWidth: media.settings.maxLabelWidth
            }
        }
    }

    SideBarLabel {
        id: sideLabel
        text: media.bar.vertical && media.bar.widgetText.Media && player.available ? media.label : ""
        sideways: true
        labelFont: media.settings.font
        ink: mediaHover.color
    }

    Rectangle {
        anchors.bottom: parent.bottom
        width: player.duration > 0 ? parent.width * Math.min(1, player.position / player.duration) : 0
        height: 2
        radius: 1
        visible: media.settings.showProgress && player.duration > 0
        color: media.settings.accentColor
    }

    component PlayerButton: Button {
        id: button

        property string glyph
        property bool active: false
        property bool primary: false
        property bool utility: false
        property bool selected: false
        property bool groupStart: false
        property bool groupEnd: false

        implicitWidth: utility ? actions.segmentWidth : implicitHeight
        implicitHeight: primary ? 52 : utility ? 34 : 44
        leftPadding: 0
        rightPadding: 0
        topPadding: 0
        bottomPadding: 0
        opacity: enabled ? 1 : 0.42
        HoverHandler { cursorShape: button.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor }

        background: Rectangle {
            radius: button.primary && player.playing ? 16 : height / 2
            topLeftRadius: button.utility && !button.groupStart ? 5 : radius
            bottomLeftRadius: topLeftRadius
            topRightRadius: button.utility && !button.groupEnd ? 5 : radius
            bottomRightRadius: topRightRadius
            Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            color: button.primary ? Qt.tint(media.settings.accentColor,
                Qt.alpha(media.settings.primaryGlyphColor, button.down ? 0.14 : button.hovered ? 0.08 : 0))
                : button.hovered || button.down ? media.settings.buttonHoverColor
                : button.utility ? media.settings.tonalColor
                : "transparent"
            border.width: button.visualFocus ? 2 : 0
            border.color: button.primary ? media.settings.primaryGlyphColor : media.settings.accentColor
            scale: button.down ? 0.92 : 1
            Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
        }

        contentItem: Text {
            text: button.glyph
            renderType: Text.NativeRendering
            font.family: media.settings.popupIconFont.family
            font.weight: media.settings.popupIconFont.weight
            font.variableAxes: !button.utility
                ? Object.assign({}, media.settings.popupIconFont.variableAxes, { "FILL": 1 })
                : media.settings.popupIconFont.variableAxes
            font.pixelSize: button.primary ? media.settings.playIconSize + 8
                : media.settings.controlIconSize + (button.utility ? 5 : 12)
            color: button.primary ? media.settings.primaryGlyphColor
                : button.active ? media.settings.activeColor
                : button.selected ? media.settings.accentColor
                : button.utility ? media.settings.popupSecondaryTextColor : media.settings.popupTextColor
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }

    HoverHandler { id: triggerHover }

    MovableBackdropPopup {
        id: popup
        dragHandle: panelHeading
        Component.onCompleted: Qt.callLater(() => (media.bar as Layouts.PopupWatchingBar)?.watchPopup(popup, () => media.openPopup(),
            () => triggerHover.hovered, () => panelHover.hovered, null))
        property real reveal: 0
        property bool volumeShown: false
        property bool volumePinned: false
        property bool showLyrics: false
        property real requestedVolume: -1
        property int sentVolume: -1
        readonly property string volumeTarget: media.app ? `${media.app.key}:${media.app.pid}` : ""
        readonly property real appVolume: requestedVolume >= 0 ? requestedVolume : media.app?.volume ?? 0
        readonly property bool volumeHovered: volumeButton.hovered || volumeBoxHover.hovered
        readonly property int availableHeight: Math.max(0, media.Screen.desktopAvailableHeight - media.height - 16)
        readonly property int artworkSize: Math.min(media.settings.imageSize, width - 32,
            Math.max(80, height - 326 - (trackTitle.lineCount > 1 ? 26 : 0)))

        function adjustVolume(wheel: var) {
            const pixels = wheel.pixelDelta.y || wheel.pixelDelta.x
            const angle = wheel.angleDelta.y || wheel.angleDelta.x
            const delta = pixels ? pixels / 10 : angle / 40
            if (delta)
                queueVolume(appVolume + delta)
            wheel.accepted = delta !== 0
        }

        function queueVolume(value: real) {
            if (!media.app)
                return
            requestedVolume = Math.max(0, Math.min(100, value))
            if (!volumeFlush.running)
                volumeFlush.start()
        }

        function flushVolume() {
            if (requestedVolume < 0 || !media.app)
                return
            const level = Math.round(requestedVolume)
            if (level !== sentVolume) {
                sentVolume = level
                audio.setAppVolume(media.app.key, level)
            }
        }

        function clearVolume() {
            volumeFlush?.stop()
            requestedVolume = -1
            sentVolume = -1
        }

        onVolumeTargetChanged: {
            clearVolume()
            volumePinned = false
            volumeShown = false
        }
        title: ColorSchemes.translate("media.nowPlaying")
        width: Math.min(media.settings.popupWidth, media.Screen.width - 16)
        height: Math.min(486, availableHeight)
        onHeightChanged: { if (visible) media.placePopup() }
        anchor: media
        font: media.settings.popupFont
        theme: media.theme
        backdropItem: surface
        enter: NumberAnimation { target: popup; property: "reveal"; to: 1; duration: media.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: popup; property: "reveal"; to: 0; duration: media.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onVisibleChanged: {
            if (!visible) {
                reveal = 0
                volumeShown = false
                volumePinned = false
                volumeTimer.stop()
                if (volumeFlush.running)
                    flushVolume()
                clearVolume()
                showLyrics = false
            }
        }
        onVolumeHoveredChanged: { if (visible && !volumePinned) volumeTimer.restart() }

        Rectangle {
            id: surface
            HoverHandler { id: panelHover }
            anchors.fill: parent
            radius: (media.theme as Themes.FelidbarTheme)?.popupCornerRadius ?? media.settings.popupRadius
            border.width: (media.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
            border.color: media.theme.popup.border
            color: ColorSchemes.popupSurface(media.settings.popupColor)
            // Active and inactive only, so disabled controls keep the style's dimmed colours
            palette.active.accent: media.settings.accentColor
            palette.inactive.accent: media.settings.accentColor
            opacity: popup.reveal
            scale: 0.85 + popup.reveal * 0.15
            transformOrigin: media.edge === "bottom" ? Item.Bottom : Item.Top

            WheelHandler {
                enabled: !popup.showLyrics && !popup.volumeHovered && !popup.volumeShown
                onWheel: event => {
                    const delta = event.angleDelta.y || event.angleDelta.x
                    if (delta !== 0)
                        player.switchSession(delta > 0 ? -1 : 1)
                }
            }

            Timer {
                id: volumeFlush
                interval: 24
                onTriggered: popup.flushVolume()
            }

            Timer {
                id: volumeTimer
                interval: popup.volumeHovered ? 150 : 350
                onTriggered: popup.volumeShown = popup.volumeHovered && media.app !== null
            }

            ColumnLayout {
                anchors.fill: parent
                spacing: 0

                Item {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16
                    Layout.rightMargin: 16
                    Layout.topMargin: 15
                    implicitHeight: popup.showLyrics ? 46 : 26
                    z: 1

                    Item {
                        id: panelHeading
                        x: popup.showLyrics ? sourceButton.width : 0
                        width: parent.width - sourceButton.width
                        height: parent.height

                        Row {
                            id: headingBars
                            visible: !popup.showLyrics
                            anchors.left: parent.left
                            anchors.leftMargin: 3
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2
                            Repeater {
                                model: [7, 15, 10, 5]
                                Rectangle {
                                    required property int modelData
                                    width: 2.5
                                    height: modelData
                                    radius: 1.25
                                    anchors.verticalCenter: parent.verticalCenter
                                    color: media.settings.popupSecondaryTextColor
                                }
                            }
                        }

                        Column {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.horizontalCenterOffset: (popup.showLyrics ? -1 : 1) * sourceButton.width / 2
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - sourceButton.width - 12
                            spacing: 2
                            Text {
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                text: popup.showLyrics ? player.title || ColorSchemes.translate("media.unknownTitle")
                                    : ColorSchemes.translate(player.playing ? "media.nowPlayingHeading" : "media.pausedHeading")
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                font.family: media.settings.popupFont.family
                                font.pixelSize: popup.showLyrics ? 17 : 11
                                font.weight: Font.DemiBold
                                font.letterSpacing: popup.showLyrics ? 0 : 0.3
                                color: media.settings.popupTextColor
                            }
                            Text {
                                visible: popup.showLyrics && text.length > 0
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                text: player.artist
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                font: media.settings.artistFont
                                color: media.settings.popupSecondaryTextColor
                            }
                        }
                    }

                    Button {
                        id: sourceButton
                        x: popup.showLyrics ? 0 : parent.width - width
                        height: popup.showLyrics ? 34 : 26
                        width: height
                        enabled: popup.showLyrics || player.available
                        padding: 0
                        hoverEnabled: true
                        Accessible.name: popup.showLyrics ? ColorSchemes.translate("media.backToCoverArt") : player.appName
                        ToolTip.visible: hovered && Accessible.name !== ""
                        ToolTip.delay: 500
                        ToolTip.text: Accessible.name
                        onClicked: {
                            if (popup.showLyrics) {
                                popup.showLyrics = false
                                lyricsButton.forceActiveFocus(focusReason)
                                return
                            }
                            player.openApp()
                            popup.close()
                        }

                        background: Rectangle {
                            radius: popup.showLyrics ? 13 : 10
                            color: sourceButton.hovered || sourceButton.down ? media.settings.popupHoverColor
                                : popup.showLyrics ? media.settings.tonalColor : "transparent"
                            border.width: sourceButton.visualFocus ? 2 : 0
                            border.color: media.settings.accentColor
                        }

                        contentItem: Item {
                            Image {
                                id: appIcon
                                anchors.centerIn: parent
                                width: 19
                                height: width
                                source: popup.visible && !popup.showLyrics ? media.app?.icon ?? "" : ""
                                sourceSize: Qt.size(32, 32)
                            }
                            Text {
                                anchors.centerIn: parent
                                visible: appIcon.status !== Image.Ready
                                text: popup.showLyrics ? "\ue5c4" : media.settings.popupIcons.app
                                color: media.settings.accentColor
                                font.family: media.settings.popupIconFont.family
                                font.weight: media.settings.popupIconFont.weight
                                font.variableAxes: media.settings.popupIconFont.variableAxes
                                font.pixelSize: popup.showLyrics ? 23 : media.settings.appIconSize
                            }
                        }
                    }
                }
                Item {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 26
                    Layout.preferredWidth: popup.artworkSize
                    Layout.preferredHeight: Layout.preferredWidth
                    visible: !popup.showLyrics
                    layer.enabled: visible
                    layer.effect: MultiEffect {
                        maskEnabled: true
                        maskSource: coverMask
                        maskThresholdMin: 0.5
                        maskSpreadAtMin: 1
                    }

                    Rectangle {
                        anchors.fill: parent
                        visible: art.status !== Image.Ready
                        color: media.settings.tonalColor

                        Text {
                            anchors.centerIn: parent
                            text: media.settings.popupIcons.cover
                            color: media.settings.popupTextColor
                            font.family: media.settings.popupIconFont.family
                            font.weight: media.settings.popupIconFont.weight
                            font.variableAxes: media.settings.popupIconFont.variableAxes
                            font.pixelSize: media.settings.coverIconSize
                            opacity: 0.5
                        }
                    }

                    Image {
                        id: art
                        anchors.fill: parent
                        source: popup.visible && !popup.showLyrics ? player.thumbnail : ""
                        sourceSize: Qt.size(media.settings.imageSize * 2, media.settings.imageSize * 2)
                        fillMode: Image.PreserveAspectCrop
                    }

                    Rectangle {
                        id: coverMask
                        anchors.fill: parent
                        radius: media.settings.imageRadius
                        visible: false
                        layer.enabled: true
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: player.available
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            player.openApp()
                            popup.close()
                        }
                    }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.leftMargin: 12
                    Layout.rightMargin: 12
                    Layout.topMargin: 12
                    Layout.bottomMargin: 12
                    Layout.fillHeight: true
                    visible: popup.showLyrics

                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 4

                        Text {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            visible: lyrics.state !== "ready"
                            text: lyrics.state === "loading" ? ColorSchemes.translate("media.lookingForLyrics")
                                : lyrics.state === "instrumental" ? ColorSchemes.translate("media.instrumentalTrack")
                                : lyrics.state === "missing" ? ColorSchemes.translate("media.noLyricsFoundForThisTrack")
                                : lyrics.state === "error" ? ColorSchemes.translate("media.couldNotLoadLyrics")
                                : ColorSchemes.translate("media.theTrackNeedsATitleAnd")
                            color: media.settings.popupSecondaryTextColor
                            font: media.settings.popupFont
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            wrapMode: Text.WordWrap
                        }

                        Button {
                            Layout.alignment: Qt.AlignHCenter
                            visible: lyrics.state === "error"
                            text: ColorSchemes.translate("media.tryAgain")
                            onClicked: lyrics.refresh()
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            visible: lyrics.state === "ready"

                            LyricsView {
                                id: lyricsList
                                anchors.fill: parent
                                controller: lyrics
                                settings: media.settings
                            }

                            Rectangle {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                height: 14
                                gradient: Gradient {
                                    GradientStop { position: 0; color: surface.color }
                                    GradientStop { position: 1; color: Qt.alpha(surface.color, 0) }
                                }
                            }

                            Rectangle {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                height: 14
                                gradient: Gradient {
                                    GradientStop { position: 0; color: Qt.alpha(surface.color, 0) }
                                    GradientStop { position: 1; color: surface.color }
                                }
                            }
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: lyrics.wordTimed ? ColorSchemes.translate("media.wordSyncedLrclib")
                                : lyrics.synced ? ColorSchemes.translate("media.estimatedTimingLrclib") : "LRCLIB"
                            font.family: media.settings.timeFont.family
                            font.pixelSize: 10
                            color: media.settings.popupTertiaryTextColor
                        }
                    }
                }

                Text {
                    id: trackTitle
                    Layout.topMargin: 13
                    Layout.fillWidth: true
                    Layout.leftMargin: 16
                    Layout.rightMargin: 16
                    visible: !popup.showLyrics
                    horizontalAlignment: Text.AlignHCenter
                    text: player.available ? player.title || ColorSchemes.translate("media.unknownTitle") : ColorSchemes.translate("media.nothingPlaying")
                    textFormat: Text.PlainText
                    wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    color: media.settings.popupTextColor
                    font: media.settings.trackTitleFont
                }

                Text {
                    Layout.fillWidth: true
                    Layout.topMargin: 2
                    Layout.leftMargin: 16
                    Layout.rightMargin: 16
                    visible: !popup.showLyrics
                    horizontalAlignment: Text.AlignHCenter
                    text: player.available ? player.artist || ColorSchemes.translate("media.unknownArtist") : ""
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: media.settings.popupSecondaryTextColor
                    font: media.settings.artistFont
                }

                Item {
                    visible: !popup.showLyrics
                    Layout.fillHeight: true
                    Layout.minimumHeight: 6
                    Layout.preferredHeight: 8
                }

                Row {
                    id: actions
                    readonly property int segmentWidth: player.canRepeat && player.canShuffle ? 52 : 71
                    Layout.alignment: Qt.AlignHCenter
                    visible: !popup.showLyrics
                    spacing: 4

                    PlayerButton {
                        id: volumeButton

                        utility: true
                        groupStart: true
                        enabled: media.app !== null
                        selected: popup.volumeShown
                        glyph: media.app?.muted ? "\ue04f" : "\ue050"
                        Accessible.name: ColorSchemes.translate("common.volume")
                        Accessible.expanded: popup.volumeShown
                        Accessible.description: ColorSchemes.translate("media.rightClickToMuteOrUnmute")
                        onClicked: {
                            volumeTimer.stop()
                            popup.volumePinned = !popup.volumePinned
                            popup.volumeShown = popup.volumePinned
                        }

                        TapHandler {
                            acceptedButtons: Qt.RightButton
                            onTapped: {
                                if (media.app)
                                    audio.setAppMuted(media.app.key, !media.app.muted)
                            }
                        }

                        WheelHandler {
                            enabled: volumeButton.enabled
                            target: null
                            blocking: true
                            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                            onWheel: event => popup.adjustVolume(event)
                        }
                    }

                    PlayerButton {
                        utility: true
                        glyph: player.repeat === "track" ? media.settings.popupIcons.repeatOne : media.settings.popupIcons.repeat
                        visible: player.canRepeat
                        active: player.repeat !== "none"
                        onClicked: player.cycleRepeat()
                        Accessible.name: player.repeat === "none" ? ColorSchemes.translate("media.repeatOff")
                        : player.repeat === "track" ? ColorSchemes.translate("media.repeatTrack") : ColorSchemes.translate("media.repeatPlaylist")
                    }
                    PlayerButton {
                        utility: true
                        glyph: media.settings.popupIcons.shuffle
                        visible: player.canShuffle
                        active: player.shuffle
                        onClicked: player.toggleShuffle()
                        Accessible.name: player.shuffle ? ColorSchemes.translate("media.shuffleOn") : ColorSchemes.translate("media.shuffle")
                    }
                    PlayerButton {
                        id: lyricsButton
                        utility: true
                        groupEnd: true
                        glyph: "\uec0b"
                        Accessible.name: ColorSchemes.translate("media.showLyrics")
                        onClicked: {
                            volumeTimer.stop()
                            popup.volumePinned = false
                            popup.volumeShown = false
                            popup.showLyrics = true
                            sourceButton.forceActiveFocus(focusReason)
                        }
                    }
                }

                RowLayout {
                    visible: !popup.showLyrics
                    Layout.fillWidth: true
                    Layout.topMargin: 6
                    Layout.leftMargin: 18
                    Layout.rightMargin: 18

                    Text {
                        text: media.time(player.duration > 0 ? Math.min(timeline.pressed ? timeline.value : player.position, player.duration) : 0)
                        color: media.settings.popupSecondaryTextColor
                        font: media.settings.timeFont
                    }
                    Item {
                        Layout.fillWidth: true
                    }
                    Text {
                        text: media.time(player.duration)
                        color: media.settings.popupSecondaryTextColor
                        font: media.settings.timeFont
                    }
                }

                Slider {
                    id: timeline
                    visible: !popup.showLyrics
                    property real pendingSeek: -1
                    Layout.fillWidth: true
                    Layout.topMargin: 1
                    Layout.leftMargin: 12
                    Layout.rightMargin: 12
                    implicitHeight: 22
                    padding: 0
                    from: 0
                    to: Math.max(player.duration, 1)
                    enabled: player.canSeek && player.duration > 0
                    onPressedChanged: {
                        if (pressed)
                            return
                        if (enabled && pendingSeek >= 0)
                            player.seek(pendingSeek)
                        pendingSeek = -1
                    }
                    onMoved: {
                        if (pressed)
                            pendingSeek = value
                        else
                            player.seek(value)
                    }
                    Accessible.name: ColorSchemes.translate("media.trackPosition")
                    background: Canvas {
                        id: progressTrack

                        readonly property real knobCenter: 6 + (width - 12) * timeline.visualPosition
                        readonly property bool wavy: player.playing
                        onWavyChanged: requestPaint()
                        y: (timeline.height - height) / 2
                        width: timeline.width
                        height: 14
                        onKnobCenterChanged: requestPaint()
                        onWidthChanged: requestPaint()

                        onPaint: {
                            const pen = getContext("2d")
                            const centerY = height / 2
                            const start = 6
                            const end = width - 6
                            const waveEnd = knobCenter - 7
                            const remainingStart = knobCenter + 7
                            pen.clearRect(0, 0, width, height)
                            pen.lineCap = "round"
                            pen.lineWidth = 4

                            if (remainingStart < end) {
                                pen.strokeStyle = media.settings.progressTrackColor
                                pen.beginPath()
                                pen.moveTo(remainingStart, centerY)
                                pen.lineTo(end, centerY)
                                pen.stroke()
                            }

                            if (waveEnd > start) {
                                pen.strokeStyle = media.settings.accentColor
                                pen.beginPath()
                                pen.moveTo(start, centerY)
                                if (wavy) {
                                    pen.lineWidth = 3
                                    for (let x = start + 1; x < waveEnd; ++x) {
                                        const amplitude = Math.min(2.7, (x - start) / 2, (waveEnd - x) / 2)
                                        pen.lineTo(x, centerY + Math.sin((x - start) * Math.PI / 8) * amplitude)
                                    }
                                }
                                pen.lineTo(waveEnd, centerY)
                                pen.stroke()
                            }
                        }

                        Connections {
                            target: media.settings
                            function onAccentColorChanged() { progressTrack.requestPaint() }
                            function onProgressTrackColorChanged() { progressTrack.requestPaint() }
                        }
                    }
                    handle: Item {
                        x: timeline.visualPosition * (timeline.width - 12)
                        y: (timeline.height - height) / 2
                        width: 12
                        height: 19

                        Rectangle {
                            anchors.centerIn: parent
                            width: timeline.pressed ? 5 : 4
                            height: parent.height - 3
                            radius: width / 2
                            color: timeline.enabled ? media.settings.accentColor : media.settings.progressTrackColor
                            border.width: timeline.visualFocus ? 1 : 0
                            border.color: media.settings.primaryGlyphColor
                        }
                    }
                }
                Binding {
                    target: timeline
                    property: "value"
                    value: popup.visible ? player.position : 0
                    when: !timeline.pressed
                }

                Row {
                    visible: !popup.showLyrics
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 11
                    Layout.bottomMargin: 22
                    spacing: 25

                    PlayerButton {
                        anchors.verticalCenter: parent.verticalCenter
                        glyph: media.settings.popupIcons.previous
                        enabled: player.canPrevious
                        onClicked: player.previous()
                        Accessible.name: ColorSchemes.translate("media.previous")
                    }
                    PlayerButton {
                        anchors.verticalCenter: parent.verticalCenter
                        primary: true
                        glyph: player.playing ? media.settings.popupIcons.pause : media.settings.popupIcons.play
                        enabled: player.canPlayPause
                        onClicked: player.playPause()
                        Accessible.name: player.playing ? ColorSchemes.translate("common.pause") : ColorSchemes.translate("common.play")
                    }
                    PlayerButton {
                        anchors.verticalCenter: parent.verticalCenter
                        glyph: media.settings.popupIcons.next
                        enabled: player.canNext
                        onClicked: player.next()
                        Accessible.name: ColorSchemes.translate("media.next")
                    }
                }
            }

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: actions.y - height - 3
                width: Math.min(204, parent.width - 32)
                height: 32
                radius: height / 2
                color: media.settings.popupCardColor
                visible: !popup.showLyrics && popup.volumeShown && media.app !== null

                HoverHandler { id: volumeBoxHover }

                WheelHandler {
                    target: null
                    blocking: true
                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                    onWheel: event => popup.adjustVolume(event)
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 12
                    spacing: 6

                    Slider {
                        id: volumeSlider

                        Layout.fillWidth: true
                        implicitHeight: 24
                        padding: 0
                        from: 0
                        to: 100
                        onMoved: popup.queueVolume(value)
                        Accessible.name: ColorSchemes.translate("common.volumeFor").arg(player.appName)

                        background: Rectangle {
                            x: 3
                            y: (volumeSlider.height - height) / 2
                            width: volumeSlider.width - 6
                            height: 4
                            radius: height / 2
                            color: media.settings.progressTrackColor
                            Rectangle {
                                width: volumeSlider.position * parent.width
                                height: parent.height
                                radius: height / 2
                                color: media.settings.accentColor
                                opacity: media.app?.muted ? 0.42 : 1
                                Behavior on width {
                                    enabled: !volumeSlider.pressed
                                    NumberAnimation { duration: 90; easing.type: Easing.OutCubic }
                                }
                            }
                        }

                        handle: Rectangle {
                            x: volumeSlider.visualPosition * (volumeSlider.width - width)
                            y: (volumeSlider.height - height) / 2
                            width: 6
                            height: 14
                            radius: width / 2
                            color: media.settings.accentColor
                            scale: volumeSlider.pressed ? 1.15 : 1
                            Behavior on x {
                                enabled: !volumeSlider.pressed
                                NumberAnimation { duration: 90; easing.type: Easing.OutCubic }
                            }
                        }

                        Binding {
                            target: volumeSlider
                            property: "value"
                            value: popup.appVolume
                            when: !volumeSlider.pressed
                        }
                    }

                    Text {
                        Layout.preferredWidth: Math.max(volumeLabelWidth.advanceWidth, implicitWidth)
                        horizontalAlignment: Text.AlignRight
                        text: media.app?.muted ? ColorSchemes.translate("common.muted") : ColorSchemes.translate("format.percent").arg(Math.round(volumeSlider.value))
                        color: media.settings.accentColor
                        font: media.settings.timeFont

                        TextMetrics {
                            id: volumeLabelWidth
                            font: media.settings.timeFont
                            text: "100%"
                        }
                    }
                }
            }
        }
    }
}
