pragma ComponentBehavior: Bound

import "../_optical/LiquidStrings.js" as Strings
import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../_optical" as Glass

// What is playing: a small record that turns with the music, with a ring that fills as the track goes. It never moves:
// under the pointer a capsule with its controls comes out to its left, and with the track's name there is always one.
// The record stands half over the end of it. A click opens the panel with the rest.
Item {
    id: media
    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property bool reducedMotion: bar?.reducedMotion === true || Qt.styleHints.accessibility?.motionPreference === 1 || Environment.value("LIQUIDYASB_REDUCED_MOTION") === "1"
    // A self-contained capsule keeps the text readable over the wallpaper.
    readonly property bool standsAlone: true
    readonly property var player: bar.mediaSession
    readonly property int disc: 24
    readonly property bool named: bar.prefs?.trackName === true && !bar.vertical
    readonly property int apart: bar.vertical ? 0 : 6
    readonly property int maxTitle: Math.max(62, Math.min(140, Math.floor(bar.width * 0.085)))
    // At the left end of the bar what is beside it gives way to the right, so there the capsule is on that side
    readonly property bool mirrored: bar.places?.left?.includes("Media") === true
    // How wide the capsule is, up to the middle of the record: for the name if that is asked for, else only while it is open
    readonly property int half: disc/2
    readonly property int open: controls.width + half
    readonly property int resting: named ? Math.max(open, Math.min(maxTitle, Math.ceil(nameSize.advanceWidth) + 1) + 40 + half) : 0
    readonly property int capsule: Math.round(resting + Math.max(0, open - resting)*opened)
    readonly property int out: Math.max(0, capsule - half)
    TextMetrics { id: nameSize; font: trackName.font; text: trackName.text }
    // The colour of the cover, light enough to be seen on the dark glass
    property color coverInk: theme.colors.text

    // It comes up to speed and runs out, as a record does. A turn takes eight seconds.
    property real angle: 0
    property real speed: 0
    // The Control Center shows it too, also when it is not on the bar
    property bool watched: false
    readonly property bool spins: player.displayPlaying && !reducedMotion
    Timer {
        id: turning
        interval: panel.visible ? 33 : 50
        repeat: true
        running: (media.visible || media.watched) && media.Window.window?.visible === true && (media.spins || media.speed > 0)
        onTriggered: {
            if (media.reducedMotion) { media.speed = 0; return }
            const goal = media.spins ? 45 : 0, next = media.speed + (goal-media.speed)*Math.min(1, interval/280)
            media.speed = !media.spins && next < 1 ? 0 : next
            media.angle = (media.angle + media.speed*interval/1000) % 360
        }
    }

    onReducedMotionChanged: if (reducedMotion) speed = 0

    function time(seconds: real): string {
        const total = Math.max(0, Math.floor(seconds)), pad = value => String(value).padStart(2, "0")
        const hours = Math.floor(total / 3600), minutes = Math.floor(total % 3600 / 60)
        return hours > 0 ? `${hours}:${pad(minutes)}:${pad(total % 60)}` : `${minutes}:${pad(total % 60)}`
    }

    // Paused it grows pale, and half a minute later it is gone until something plays again
    property bool gone: false
    readonly property bool needed: player.displayPlaying || handy || panel.visible || options.visible
    onNeededChanged: if (needed) gone = false
    Timer { interval: 30000; running: player.available && !media.needed && !media.gone; onTriggered: media.gone = true }
    readonly property real presence: presenceGlide.value
    Glass.Glide { id: presenceGlide; goal: media.gone ? 0 : media.needed ? 1 : 0.5; on: !media.reducedMotion; duration: 400; curve: Easing.OutCubic }
    Binding { target: media.player; property: "ringed"; value: media.visible && media.Window.window?.visible === true }

    visible: player.available && (!gone || presence > 0.01)
    // Whole pixels, so what is beside it does not tremble while it opens
    implicitWidth: visible ? disc + 2*apart + out : 0
    implicitHeight: disc
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: `${Strings.tr("Now playing")}: ${[player.trackTitle, player.trackArtist].filter(text => text).join(", ")}`
    Accessible.onPressAction: panel.toggle()
    Keys.onReturnPressed: panel.toggle()
    Keys.onSpacePressed: panel.toggle()
    Component.onDestruction: { panel.hide(); options.hide() }

    Binding { target: media.bar; property: "mediaPanelOpen"; value: panel.visible }
    Connections {
        target: media.player
        function onIdentityChanged() { media.gone = false }
        function onDisplayPlayingChanged() { if (media.player.displayPlaying) keepLater.restart() }
        function onConnectedChanged() { if (!media.player.connected) { panel.hide(); options.hide(); media.handy = false } }
    }
    // The middle button pauses, the right one has the choices
    function press(button: int) {
        if (button === Qt.LeftButton) panel.toggle()
        else if (button === Qt.MiddleButton) player.togglePlayback()
        else options.toggle()
    }
    // The wheel over the record is the volume of what plays. What is not in Windows' list of apps has none.
    property int turned: 0
    function turn(delta: int) {
        if ((turned > 0) !== (delta > 0)) turned = 0
        turned += delta
        const steps = turned > 0 ? Math.floor(turned/120) : Math.ceil(turned/120)
        if (steps === 0 || !player.available) return
        turned -= steps*120
        const now = bar.widgetItem?.("Volume")?.turnApp(player.appId, player.process, steps*5)
        if (now) loudness.tell(now.level)
    }

    // The last nine covers, small, for the wall behind the record. The widgets of all screens share them.
    readonly property var covers: shelf.value
    readonly property bool walled: bar.prefs?.coverWall !== false
    function clearCovers() { keepLater.stop(); shelf.set([]) }
    DataFolder { id: folder }
    Glass.SavedData {
        id: shelf
        path: folder.file("covers.json")
        clean: read => Array.isArray(read) ? read.filter((cover, at) => typeof cover === "string" && /^data:image\/(jpeg|png);base64,/.test(cover) && cover.length < 60000 && read.indexOf(cover) === at).slice(0, 9) : []
    }
    // One that is only skipped past is not kept
    Timer { id: keepLater; interval: 1500; onTriggered: if (media.walled && player.displayPlaying && shelf.leads()) keeper.keep() }
    Canvas {
        id: keeper
        width: 112; height: 112
        canvasSize: Qt.size(112, 112)
        opacity: 0
        renderStrategy: Canvas.Immediate
        property string source
        function keep() {
            const picture = player.picture
            if (!picture || source === picture) return
            // One that is at hand already is not announced by imageLoaded
            if (!isImageLoaded(picture)) loadImage(picture)
            if (isImageLoaded(picture)) requestPaint()
        }
        onImageLoaded: requestPaint()
        onPaint: {
            const picture = player.picture
            if (!picture || source === picture || !media.walled || !isImageLoaded(picture)) return
            const c = getContext("2d"), w = 112*Math.max(1, record.shape), h = 112*Math.max(1, 1/record.shape)
            c.reset()
            // Shrunk at once it would be jagged: the mean of sixteen, a quarter of a dot apart
            for (let i = 0; i < 16; ++i) {
                c.globalAlpha = 1/(i+1)
                c.drawImage(picture, (112-w)/2 + (i%4-1.5)/4, (112-h)/2 + (Math.floor(i/4)-1.5)/4, w, h)
            }
            source = picture
            const small = toDataURL("image/jpeg")
            unloadImage(picture)
            if (shelf.value[0] !== small) Qt.callLater(() => shelf.set([small].concat(shelf.value)))
        }
    }

    HoverHandler { id: over; onHoveredChanged: if (hovered) { closeLater.stop(); media.handy = !media.bar.vertical } else closeLater.restart() }
    // The pointer may leave for a moment on its way to a button
    property bool handy: false
    Timer { id: closeLater; interval: 220; onTriggered: media.handy = false }
    readonly property real opened: openGlide.value
    Glass.Glide { id: openGlide; goal: media.handy ? 1 : 0; on: !media.reducedMotion; duration: 190; curve: Easing.OutCubic }
    MouseArea {
        anchors.fill: parent
        // Under the buttons, which are themselves behind the record
        z: -2
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: mouse => media.press(mouse.button)
    }

    // The cover's average colour, read once for each cover
    Canvas {
        id: sample
        readonly property string picture: player.picture
        width: 8; height: 8
        opacity: 0
        renderStrategy: Canvas.Immediate
        property string loaded
        onPictureChanged: { keepLater.restart(); if (loaded !== picture) { if (loaded) unloadImage(loaded); loaded = picture } media.coverInk = media.theme.colors.text; if (picture) { if (!isImageLoaded(picture)) loadImage(picture); if (isImageLoaded(picture)) requestPaint() } }
        Component.onCompleted: if (picture) { loaded = picture; loadImage(picture); if (isImageLoaded(picture)) requestPaint() }
        onImageLoaded: requestPaint()
        onPaint: {
            if (!picture || !isImageLoaded(picture)) return
            const c = getContext("2d")
            c.reset()
            c.drawImage(picture, 0, 0, 8, 8)
            const dots = c.getImageData(0, 0, 8, 8).data
            let red = 0, green = 0, blue = 0, all = 0
            // Colourful dots count more than grey ones
            for (let i = 0; i < dots.length; i += 4) {
                const most = Math.max(dots[i], dots[i+1], dots[i+2]), weight = 8 + most - Math.min(dots[i], dots[i+1], dots[i+2])
                red += dots[i]*weight; green += dots[i+1]*weight; blue += dots[i+2]*weight; all += weight*255
            }
            const mean = Qt.rgba(red/all, green/all, blue/all, 1)
            media.coverInk = mean.hsvHue < 0 ? media.theme.colors.text : Qt.hsva(mean.hsvHue, Math.min(0.55, mean.hsvSaturation), 1, 1)
        }
    }

    Rectangle {
        // Behind the name or the buttons. The record stands beside it, on nothing.
        z: -3
        anchors.verticalCenter: parent.verticalCenter
        visible: media.out > 0
        opacity: media.presence
        x: media.mirrored ? seat.x + media.half : seat.x + media.half - width
        width: media.capsule
        height: 26; radius: Math.min(13, width/2)
        color: Qt.alpha("#0d1522", Math.max(media.bar.prefs.highContrast ? 0.83 : 0.57, media.bar.capsuleShade ?? 0))
        border.width: 1; border.color: Qt.alpha(media.coverInk, 0.28)
    }
    // Where the record lies, also while it is on its way
    Item { id: seat; anchors.verticalCenter: parent.verticalCenter; x: media.mirrored ? media.apart : media.apart + media.out; width: media.disc; height: media.disc }
    Vinyl {
        id: record
        // There is only one: while the panel shows it, its place on the bar is empty
        opacity: panel.visible && !panel.film && (!panel.flying || panel.shown > 0.7) ? 0 : media.presence
        // Once it is out of sight it stands still, so the bar is not drawn again for it
        readonly property real way: panel.flying ? Math.min(0.7, panel.shown) : 0
        scale: panel.flying ? (media.disc + (big.width - media.disc)*way)/media.disc : 1
        transform: Translate { x: record.way ? panel.goX*record.way : 0; y: record.way ? panel.goY*record.way : 0 }
        anchors.verticalCenter: parent.verticalCenter
        x: seat.x
        width: media.disc; height: media.disc
        progress: player.trackDuration > 0 ? Math.max(0, Math.min(1, player.trackPosition/player.trackDuration)) : -1
        picture: player.picture
        playing: player.displayPlaying
        angle: media.angle
        glow: media.coverInk
        reducedMotion: media.reducedMotion
        // The buttons slide past behind it, and a click on the record is never one of theirs
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton; onClicked: mouse => media.press(mouse.button); onWheel: wheel => media.turn(wheel.angleDelta.y) }
        // While its wheel is turned it says how loud the app is
        Rectangle { anchors.fill: parent; radius: width/2; color: "#0b0b0c"; opacity: loudness.shown ? 0.86 : 0; visible: opacity > 0 }
        Glass.WheelFigure { id: loudness; anchors.centerIn: parent; theme: media.theme; bare: true }
    }
    component Transport: MouseArea {
        id: transport
        property string glyph
        property string tip
        width: 25; height: media.height
        hoverEnabled: true
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        Accessible.role: Accessible.Button
        Accessible.name: tip
        Accessible.onPressAction: clicked(null)
        Glass.Symbol {
            anchors.centerIn: parent
            text: transport.glyph
            size: 19
            color: media.theme.colors.text
            // There is no glass behind it, so it keeps an edge of its own on a bright wallpaper
            style: Text.Outline
            styleColor: Qt.rgba(0, 0, 0, 0.3)
            opacity: !transport.enabled ? 0.3 : transport.containsMouse ? 1 : 0.78
            scale: transport.pressed ? 0.84 : 1
            Behavior on scale { enabled: !media.reducedMotion; NumberAnimation { duration: 90 } }
        }
    }
    Item {
        x: media.mirrored ? seat.x + seat.width : seat.x - width
        width: media.out; height: media.height
        visible: media.named && opacity > 0
        clip: true
        opacity: Math.max(0, 1-media.opened*2)*media.presence
        Text {
            id: trackName
            anchors.verticalCenter: parent.verticalCenter
            x: media.mirrored ? 6 : 13
            width: Math.max(0, parent.width - 40)
            text: player.trackTitle || player.appName || Strings.tr("Media")
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: media.theme.colors.text
            font.family: media.theme.bar.font.family
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }
        // Status bars follow the existing record animation, not the audio signal.
        Row {
            anchors.right: parent.right
            anchors.rightMargin: media.mirrored ? 11 : 5
            anchors.verticalCenter: parent.verticalCenter
            height: 16
            spacing: 2
            visible: player.displayPlaying
            Repeater {
                model: 4
                Rectangle {
                    required property int index
                    anchors.verticalCenter: parent.verticalCenter
                    width: 2; radius: 1
                    height: media.reducedMotion ? [6, 13, 9, 5][index] : Math.round(4 + 10 * Math.abs(Math.sin(media.angle * Math.PI / 180 * (5 + index) + index * 1.3)))
                    color: media.coverInk
                }
            }
        }
        Glass.Symbol {
            visible: !player.displayPlaying
            anchors.right: parent.right; anchors.rightMargin: media.mirrored ? 9 : 2
            anchors.verticalCenter: parent.verticalCenter
            text: "\ue034"; size: 17; color: media.theme.colors.textSecondary
        }
    }
    // They slide out from behind the record, and only as far as they are out can they be seen and clicked
    Item {
        x: media.mirrored ? seat.x + seat.width : seat.x - width
        width: media.opened > 0 ? media.out : 0; height: media.height
        z: -1
        clip: true
        visible: width > 0
        // A button that has nothing to do does not open the panel instead
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton }
        Row {
            id: controls
            // Out of the record, and beside it when the name has more room
            x: Math.round((parent.width - width) / 2)
            leftPadding: media.mirrored ? 2 : 6; rightPadding: media.mirrored ? 6 : 2
            opacity: media.opened
            visible: opacity > 0.01
            enabled: media.handy
            Transport { glyph: "\ue045"; tip: Strings.tr("Previous"); enabled: player.canPrevious; onClicked: player.skipTrack(false) }
            Transport { glyph: player.displayPlaying ? "\ue034" : "\ue037"; tip: player.displayPlaying ? Strings.tr("Pause") : Strings.tr("Play"); enabled: player.canPlayPause && !player.pending; onClicked: player.togglePlayback() }
            Transport { glyph: "\ue044"; tip: Strings.tr("Next"); enabled: player.canNext; onClicked: player.skipTrack(true) }
        }
    }

    // The choices of the right button
    component Choice: Glass.GlassAction {
        id: choice
        property string glyph
        property bool on: false
        Layout.fillWidth: true
        implicitHeight: 34
        quiet: true
        opticalCornerRadius: 11
        systemReducedMotion: media.reducedMotion
        Accessible.role: Accessible.MenuItem
        contentItem: RowLayout {
            spacing: 10
            Glass.Symbol { Layout.preferredWidth: 20; text: choice.glyph; size: 18; color: media.theme.colors.text }
            Glass.PanelText { theme: media.theme; Layout.fillWidth: true; text: choice.text }
            Glass.Symbol { visible: choice.on; text: "\ue5ca"; size: 17; color: media.theme.colors.text }
        }
    }
    Glass.GlassPanel {
        id: options
        owner: media
        stand: record
        title: Strings.tr("Now playing")
        width: 254
        margin: 6
        spacing: 1
        Choice { glyph: "\ue264"; text: Strings.tr("Track name beside it"); on: media.bar.prefs?.trackName === true; onClicked: { media.bar.setPref?.("trackName", !on); options.close() } }
        Choice { visible: player.sessionCount > 1; glyph: "\ue8d4"; text: Strings.tr("Next player"); onClicked: { player.switchSession(1); options.close() } }
        Choice { glyph: "\ue15b"; text: Strings.tr("Remove from bar"); onClicked: { options.hide(); media.bar.hideWidget("Media") } }
    }

    Glass.GlassPanel {
        id: panel
        owner: media
        // Not from the whole widget, whose middle moves while the buttons are out
        stand: seat
        title: Strings.tr("Now playing")
        width: 300
        margin: 14
        spacing: 10
        readonly property int pane: width - 2*margin
        // A video is a picture, not a record
        readonly property bool film: record.shape > 1.3
        // The rest of the buttons come with the pointer or the keyboard
        readonly property bool near: inside.hovered || panel.window.activeFocusItem?.visualFocus === true
        Glass.Glide { id: nearGlide; goal: panel.near ? 1 : 0; on: !media.reducedMotion; duration: 140; curve: Easing.OutCubic }
        HoverHandler { id: inside }
        onVisibleChanged: if (!visible) stage.forceActiveFocus()

        // The record of the bar grows and comes down into the middle of the window, in the time and on the curve of
        // the calendar, and goes back when the panel closes. The way begins in the bar's window and ends in this one:
        // both draw the same record at the same place of the screen, each as much of it as lies inside.
        enter: Glass.Move { target: panel; name: "reveal"; to: 1; duration: media.reducedMotion ? 0 : 340; fast: true }
        exit: Glass.Move { target: panel; name: "reveal"; to: 0; duration: media.reducedMotion ? 0 : 200; fast: true }
        shown: 1 - Math.pow(1-reveal, 3)
        readonly property bool flying: visible && reveal < 1 && !film && !media.reducedMotion
        readonly property point from: flying ? seat.mapToGlobal(seat.width/2, seat.height/2) : Qt.point(0, 0)
        readonly property real goX: x + width/2 - from.x
        readonly property real goY: y + margin + pane/2 - from.y
        readonly property real grown: media.disc/big.width + (1 - media.disc/big.width)*shown
        Vinyl {
            parent: panel.body
            z: 5
            visible: panel.flying
            width: big.width; height: width
            x: panel.from.x + panel.goX*panel.shown - panel.x - width/2
            y: panel.from.y + panel.goY*panel.shown - panel.y - width/2
            scale: panel.grown
            picture: visible ? player.picture : ""
            playing: player.displayPlaying
            angle: media.angle
            glow: media.coverInk
            reducedMotion: media.reducedMotion
        }
        // The cover's own colours, far out of focus
        underlay: Item {
            anchors.fill: parent
            anchors.margins: 1
            visible: player.picture !== ""
            opacity: 0.34
            layer.enabled: visible
            layer.effect: MultiEffect { maskEnabled: true; maskSource: glow; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
            Image {
                anchors.fill: parent
                anchors.margins: -40
                source: player.picture
                sourceSize: Qt.size(64, 64)
                fillMode: Image.PreserveAspectCrop
                layer.enabled: true
                layer.effect: MultiEffect { blurEnabled: true; blur: 1; blurMax: 48 }
            }
            Rectangle { id: glow; anchors.fill: parent; radius: media.theme.popup.radius - 1; visible: false; layer.enabled: true }
        }

        Item {
            id: stage
            Layout.fillWidth: true
            Layout.preferredHeight: panel.film ? Math.round(panel.pane*9/16) : panel.pane
            CoverWall {
                anchors.fill: parent
                visible: !panel.film
                showing: panel.visible && !panel.film
                shape: record.shape
                covers: media.walled && media.covers.length > 0 ? media.covers : player.picture ? [player.picture] : []
            }
            Vinyl {
                id: big
                anchors.centerIn: parent
                width: Math.round(panel.pane*0.34)*2; height: width
                visible: !panel.film && !panel.flying
                picture: player.picture
                playing: player.displayPlaying
                angle: media.angle
                glow: media.coverInk
                reducedMotion: media.reducedMotion
            }
            Image {
                anchors.fill: parent
                visible: panel.film
                source: panel.film && panel.visible ? player.picture : ""
                sourceSize: Qt.size(width*2, 0)
                fillMode: Image.PreserveAspectCrop
                opacity: player.displayPlaying ? 1 : 0.8
                layer.enabled: visible
                layer.smooth: true
                layer.textureSize: Qt.size(width*Screen.devicePixelRatio, height*Screen.devicePixelRatio)
                layer.effect: MultiEffect { maskEnabled: true; maskSource: frame; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
            }
            Rectangle { id: frame; anchors.fill: parent; radius: 16; visible: false; layer.enabled: panel.film; layer.smooth: true; layer.textureSize: Qt.size(width*Screen.devicePixelRatio, height*Screen.devicePixelRatio) }
            Rectangle { anchors.fill: parent; radius: 16; color: "transparent"; border.width: 1; border.color: Qt.alpha("#ffffff", 0.12) }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: { player.openApp(); panel.close() }
                onWheel: wheel => media.turn(wheel.angleDelta.y)
            }
            Rectangle {
                anchors { top: parent.top; right: parent.right; margins: 8 }
                width: 34; height: 34; radius: 17
                color: Qt.rgba(0, 0, 0, 0.55)
                visible: player.sessionCount > 1
                opacity: nearGlide.value
                Glass.SymbolButton { anchors.fill: parent; systemReducedMotion: media.reducedMotion; glyph: "\ue8d4"; tip: Strings.tr("Next player"); ToolTip.visible: hovered; ToolTip.delay: 500; ToolTip.text: tip + "\n" + player.appName; onClicked: player.switchSession(1) }
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Glass.PanelText {
                theme: media.theme
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: player.trackTitle || Strings.tr("Unknown")
                size: 16
                wrapMode: Text.Wrap
                maximumLineCount: 2
                font.weight: Font.DemiBold
            }
            Glass.PanelText {
                theme: media.theme
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                // What plays says nothing of who it is by: then it is the app
                text: player.trackArtist || player.appName
                visible: text !== ""
                rank: 1
            }
        }
        RowLayout {
            Layout.fillWidth: true
            visible: player.trackDuration > 0
            spacing: 2
            component Time: Glass.PanelText { theme: media.theme; rank: 1; size: 11; elide: Text.ElideNone; font.features: ({ "tnum": 1 }) }
            // As wide as the other, so the line does not move as the time goes
            Time { Layout.preferredWidth: Math.ceil(whole.implicitWidth); text: media.time(timeline.value) }
            Glass.GlassSlider {
                id: timeline
                Layout.fillWidth: true
                Layout.preferredHeight: 26
                systemReducedMotion: media.reducedMotion
                accent: media.theme.colors.accent
                darkSurface: media.theme.dark
                enabled: player.canSeek
                from: 0
                to: Math.max(1, player.trackDuration)
                Accessible.name: Strings.tr("Position")
                onPressedChanged: if (!pressed) { player.seek(value) }
                Binding { target: timeline; property: "value"; value: player.trackPosition; when: !timeline.pressed }
            }
            Time { id: whole; text: media.time(player.trackDuration) }
        }
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 6
            // The ones at the ends keep their room, so nothing moves when they come
            Item {
                implicitWidth: 36; implicitHeight: 36
                opacity: nearGlide.value
                Glass.SymbolButton { anchors.fill: parent; systemReducedMotion: media.reducedMotion; visible: player.canShuffle; glyph: "\ue043"; tip: Strings.tr("Shuffle"); checked: player.shuffle; onClicked: player.toggleShuffle() }
            }
            Glass.SymbolButton { systemReducedMotion: media.reducedMotion; implicitWidth: 44; implicitHeight: 44; size: 28; glyph: "\ue045"; tip: Strings.tr("Previous"); enabled: player.canPrevious; onClicked: player.skipTrack(false) }
            Glass.SymbolButton { systemReducedMotion: media.reducedMotion; implicitWidth: 52; implicitHeight: 52; size: 32; quiet: false; primary: true; glyph: player.displayPlaying ? "\ue034" : "\ue037"; tip: player.displayPlaying ? Strings.tr("Pause") : Strings.tr("Play"); enabled: player.canPlayPause && !player.pending; onClicked: player.togglePlayback() }
            Glass.SymbolButton { systemReducedMotion: media.reducedMotion; implicitWidth: 44; implicitHeight: 44; size: 28; glyph: "\ue044"; tip: Strings.tr("Next"); enabled: player.canNext; onClicked: player.skipTrack(true) }
            Item {
                implicitWidth: 36; implicitHeight: 36
                opacity: nearGlide.value
                Glass.SymbolButton { anchors.fill: parent; systemReducedMotion: media.reducedMotion; visible: player.canRepeat; glyph: player.repeat === "track" ? "\ue041" : "\ue040"; tip: Strings.tr("Repeat"); checked: player.repeat !== "none"; onClicked: player.cycleRepeat() }
            }
        }
    }
}
