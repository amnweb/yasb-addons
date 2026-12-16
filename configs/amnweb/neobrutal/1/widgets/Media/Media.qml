pragma ComponentBehavior: Bound

// A copy of YASB's Media widget with a neo-brutalist popup. Delete this folder to get YASB's own back.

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
    id: media

    component PopupIcons: QtObject {
        property string volume
        property string muted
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
        property string icon: "\ue8d6"
        property int iconSize: theme.bar.iconFont.pixelSize
        property bool showArtist: true
        property bool showProgress: false
        // The title's widest size on the bar, in pixels
        property int maxLabelWidth: 220
        property int popupWidth: 280
        // The album art in the popup and its rounded corners
        property int imageSize: 160
        property int imageRadius: 12
        // The album art blurred behind the popup; artworkDim 0 shows it fully, 1 hides it
        property bool artworkBackground: true
        property real artworkDim: 0.85
        // Shuffle and repeat while they are on
        property color activeColor: theme.colors.success
        // Text on the bar takes the theme's colour, and labels the bar's font; parts set in font replace the bar's
        property color textColor: theme.colors.textOnAccent
        property font font
        // Glyphs take the theme's icon font, each part unless the widget file sets it
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        // The glyph on the play button
        property color primaryGlyphColor: theme.colors.textOnAccent
        // The popup: the theme's, unless set here
        property color popupColor: theme.popup.background
        property color popupBorderColor: theme.popup.border
        property color popupTextColor: theme.colors.text
        property real popupRadius: theme.popup.radius
        property real popupGap: theme.popup.gap
        property int popupOpenDuration: theme.popup.openDuration
        property int popupCloseDuration: theme.popup.closeDuration
        // Text in the popup: the theme's font family, in this widget's sizes
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 13
        property color popupDividerColor: theme.colors.divider
        readonly property PopupIcons popupIcons: PopupIcons {
            volume: "\ue767"
            muted: "\ue74f"
            // The player app's while it has no icon, and the album art's while there is none
            app: "\ue8d6"
            cover: "\ue8d6"
            shuffle: "\ue8b1"
            previous: "\uf8ac"
            play: "\uf5b0"
            pause: "\uf8ae"
            next: "\uf8ad"
            repeat: "\ue8ee"
            repeatOne: "\ue8ed"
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
        trackTitleFont.pixelSize: 15
        trackTitleFont.weight: 600
        property font artistFont
        artistFont.family: theme.popup.font.family
        artistFont.pixelSize: 12
        artistFont.weight: 600
        property font timeFont
        timeFont.family: theme.popup.font.family
        timeFont.pixelSize: 11
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color popupTertiaryTextColor: theme.colors.textTertiary
        property color popupHoverColor: theme.colors.hover
        // The right-click menu: the theme's, unless set here
        property color menuColor: theme.menu.background
        property color menuBorderColor: theme.menu.border
        property color accentColor: theme.colors.accent
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: media.theme
    }

    readonly property bool dark: theme.dark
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
        popup.place(media, edge, settings.popupGap, "center")
    }

    function togglePopup() {
        if (popup.visible)
            popup.close()
        else {
            audio.refreshApps()
            placePopup()
            popup.open()
        }
    }

    readonly property bool shown: !settings.hideEmpty || player.available

    implicitWidth: shown ? row.implicitWidth : 0
    implicitHeight: shown ? row.implicitHeight : 0
    visible: shown
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: player.available ? `${player.appName}: ${player.title}` : "Nothing playing"
    Accessible.onPressAction: togglePopup()
    Keys.onReturnPressed: togglePopup()
    Keys.onSpacePressed: togglePopup()

    Component.onDestruction: popup.hide()

    NowPlaying {
        id: player
        positionInterval: popup.visible ? 250 : 1000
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
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: media.togglePopup()
        onWheel: wheel => {
            const delta = wheel.angleDelta.y || wheel.angleDelta.x
            if (delta !== 0)
                player.switchSession(delta > 0 ? -1 : 1)
        }
    }

    Row {
        id: row
        height: parent.height
        spacing: 6

        Item {
            id: cover
            y: Math.round((parent.height - height) / 2)
            width: media.settings.thumbnailSize
            height: media.settings.thumbnailSize
            visible: media.settings.showThumbnail && thumbnail.status === Image.Ready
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
                source: player.thumbnail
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
            anchors.verticalCenter: parent.verticalCenter
            visible: !cover.visible
            text: media.settings.icon
            color: media.settings.textColor
            font.family: media.settings.iconFont.family
            font.weight: media.settings.iconFont.weight
            font.variableAxes: media.settings.iconFont.variableAxes
            font.pixelSize: media.settings.iconSize
        }

        Label {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, media.settings.maxLabelWidth)
            visible: player.available
            text: media.label
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: media.settings.textColor
            font: media.settings.font
        }
    }

    Rectangle {
        anchors.bottom: parent.bottom
        width: player.duration > 0 ? parent.width * Math.min(1, player.position / player.duration) : 0
        height: 2
        radius: 1
        visible: media.settings.showProgress && player.duration > 0
        color: media.settings.accentColor
    }

    component PlayerButton: Item {
        id: button

        property string glyph
        property bool active: false
        property bool primary: false

        signal clicked

        width: 40
        height: 40
        opacity: area.pressed ? 0.5 : 1
        Accessible.role: Accessible.Button
        Accessible.onPressAction: button.clicked()

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: button.primary && button.enabled ? media.settings.popupTextColor : area.containsMouse ? media.settings.popupHoverColor : "transparent"
        }

        Text {
            anchors.centerIn: parent
            text: button.glyph
            font.family: media.settings.popupIconFont.family
            font.weight: media.settings.popupIconFont.weight
            font.variableAxes: media.settings.popupIconFont.variableAxes
            font.pixelSize: button.primary ? media.settings.playIconSize : media.settings.controlIconSize
            color: button.primary && button.enabled ? media.settings.primaryGlyphColor
                : button.active ? media.settings.activeColor : media.settings.popupTextColor
            opacity: button.enabled ? 1 : 0.35
        }

        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: button.clicked()
        }
    }

    readonly property Look look: Look {
        theme: media.theme
    }

    BackdropPopup {
        id: popup
        property real reveal: 0
        title: "Now playing"
        width: media.settings.popupWidth + 40 + media.look.shadow
        height: cards.implicitHeight + media.look.shadow
        anchor: media
        font: media.settings.popupFont
        theme: media.theme
        backdropItem: surface
        enter: NumberAnimation { target: popup; property: "reveal"; to: 1; duration: media.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: popup; property: "reveal"; to: 0; duration: media.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onVisibleChanged: { if (!visible) reveal = 0 }

        Item {
            id: surface

            anchors.fill: parent
            opacity: popup.reveal
            transform: Translate { y: (1 - popup.reveal) * -10 }

            WheelHandler {
                onWheel: event => {
                    const delta = event.angleDelta.y || event.angleDelta.x
                    if (delta !== 0)
                        player.switchSession(delta > 0 ? -1 : 1)
                }
            }

            Column {
                id: cards

                width: media.settings.popupWidth + 40
                spacing: 14

                Card {
                    look: media.look
                    width: parent.width
                    spacing: 12

                    Item {
                        width: parent.width
                        height: 32

                        Raised {
                            look: media.look
                            width: Math.min(implicitWidth, parent.width - 48)
                            enabled: player.available
                            image: media.app?.icon ?? ""
                            label: player.appName || "Nothing playing"
                            onClicked: {
                                player.openApp()
                                popup.close()
                            }
                        }

                        Raised {
                            anchors.right: parent.right
                            anchors.rightMargin: 3
                            look: media.look
                            enabled: media.app !== null
                            glyph: media.app?.muted ? media.settings.popupIcons.muted : media.settings.popupIcons.volume
                            fill: media.app?.muted ? media.look.coral : media.look.face
                            Accessible.name: media.app?.muted ? `Unmute ${player.appName}` : `Mute ${player.appName}`
                            onClicked: audio.setAppMuted(media.app.key, !media.app.muted)
                        }
                    }

                    // The cover, raised like a sticker
                    Item {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: media.settings.imageSize + 40
                        height: width

                        Rectangle {
                            x: 5
                            y: 5
                            width: parent.width
                            height: parent.height
                            radius: 12
                            color: media.look.ink
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: 12
                            color: media.look.pink

                            Text {
                                anchors.centerIn: parent
                                visible: art.status !== Image.Ready
                                text: media.settings.popupIcons.cover
                                font.family: media.look.iconFont.family
                                font.pixelSize: media.settings.coverIconSize
                                color: media.look.onFill
                            }
                        }

                        Item {
                            anchors.fill: parent
                            layer.enabled: true
                            layer.effect: MultiEffect {
                                maskEnabled: true
                                maskSource: coverMask
                                maskThresholdMin: 0.5
                                maskSpreadAtMin: 1
                            }

                            Image {
                                id: art

                                anchors.fill: parent
                                source: player.thumbnail
                                sourceSize: Qt.size(width * 2, height * 2)
                                fillMode: Image.PreserveAspectCrop
                            }

                            Rectangle {
                                id: coverMask

                                anchors.fill: parent
                                radius: 12
                                visible: false
                                layer.enabled: true
                            }
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: 12
                            color: "transparent"
                            border.width: 2
                            border.color: media.look.ink
                        }
                    }

                    Column {
                        width: parent.width
                        spacing: 2

                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: player.available ? player.title || "Unknown Title" : "Nothing playing"
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            font: media.look.titleFont
                            color: media.look.text
                        }

                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: player.available ? player.artist || "Unknown Artist" : ""
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            font: media.look.smallFont
                            color: media.look.secondary
                        }
                    }

                    BrutSlider {
                        id: timeline

                        width: parent.width
                        look: media.look
                        fill: media.look.pink
                        from: 0
                        to: Math.max(player.duration, 1)
                        enabled: player.canSeek && player.duration > 0
                        onPressedChanged: {
                            if (!pressed)
                                player.seek(value)
                        }
                        Accessible.name: "Position"
                    }

                    Binding {
                        target: timeline
                        property: "value"
                        value: player.position
                        when: !timeline.pressed
                    }

                    Item {
                        width: parent.width
                        height: 14

                        Text {
                            text: media.time(player.duration > 0 ? Math.min(timeline.pressed ? timeline.value : player.position, player.duration) : 0)
                            font: media.look.smallFont
                            color: media.look.secondary
                        }

                        Text {
                            anchors.right: parent.right
                            text: media.time(player.duration)
                            font: media.look.smallFont
                            color: media.look.secondary
                        }
                    }

                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 12

                        Raised {
                            anchors.verticalCenter: parent.verticalCenter
                            look: media.look
                            implicitWidth: 38
                            implicitHeight: 38
                            glyph: media.settings.popupIcons.shuffle
                            enabled: player.canShuffle
                            fill: player.shuffle ? media.look.accent : media.look.face
                            Accessible.name: player.shuffle ? "Shuffle on" : "Shuffle"
                            onClicked: player.toggleShuffle()
                        }

                        Raised {
                            anchors.verticalCenter: parent.verticalCenter
                            look: media.look
                            implicitWidth: 42
                            implicitHeight: 42
                            glyph: media.settings.popupIcons.previous
                            glyphSize: 15
                            enabled: player.canPrevious
                            Accessible.name: "Previous"
                            onClicked: player.previous()
                        }

                        Raised {
                            look: media.look
                            implicitWidth: 54
                            implicitHeight: 54
                            radius: 14
                            fill: media.look.yellow
                            glyph: player.playing ? media.settings.popupIcons.pause : media.settings.popupIcons.play
                            glyphSize: 20
                            enabled: player.canPlayPause
                            Accessible.name: player.playing ? "Pause" : "Play"
                            onClicked: player.playPause()
                        }

                        Raised {
                            anchors.verticalCenter: parent.verticalCenter
                            look: media.look
                            implicitWidth: 42
                            implicitHeight: 42
                            glyph: media.settings.popupIcons.next
                            glyphSize: 15
                            enabled: player.canNext
                            Accessible.name: "Next"
                            onClicked: player.next()
                        }

                        Raised {
                            anchors.verticalCenter: parent.verticalCenter
                            look: media.look
                            implicitWidth: 38
                            implicitHeight: 38
                            glyph: player.repeat === "track" ? media.settings.popupIcons.repeatOne : media.settings.popupIcons.repeat
                            enabled: player.canRepeat
                            fill: player.repeat !== "none" ? media.look.accent : media.look.face
                            Accessible.name: `Repeat: ${player.repeat}`
                            onClicked: player.cycleRepeat()
                        }
                    }

                    RowLayout {
                        width: parent.width
                        visible: media.app !== null
                        spacing: 10

                        Text {
                            text: media.settings.popupIcons.volume
                            font.family: media.look.iconFont.family
                            font.pixelSize: 15
                            color: media.look.text
                        }

                        BrutSlider {
                            Layout.fillWidth: true
                            look: media.look
                            fill: media.look.green
                            from: 0
                            to: 100
                            value: media.app?.volume ?? 0
                            onMoved: audio.setAppVolume(media.app.key, Math.round(value))
                            Accessible.name: `${player.appName} volume`
                        }
                    }
                }
            }
        }
    }
}
