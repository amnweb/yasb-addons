import QtQuick
import Yasb

// YASB selects the session and provides the transport controls. What the session does now comes from the bar's
// watcher, which asks Windows itself: NowPlaying can be seconds late. Without that NowPlaying is shown.
QtObject {
    id: session
    readonly property NowPlaying source: NowPlaying {
        id: nativePlayer
        positionInterval: session.asleep ? 3600000 : session.detailed && !session.live ? 250 : 1000
    }
    property alias available: nativePlayer.available
    property alias appId: nativePlayer.appId
    property alias process: nativePlayer.process
    property alias appName: nativePlayer.appName
    property alias sessionCount: nativePlayer.sessionCount
    property alias title: nativePlayer.title
    property alias artist: nativePlayer.artist
    property alias thumbnail: nativePlayer.thumbnail
    property alias playing: nativePlayer.playing
    property alias duration: nativePlayer.duration
    property alias position: nativePlayer.position
    property alias canPlayPause: nativePlayer.canPlayPause
    property alias canPrevious: nativePlayer.canPrevious
    property alias canNext: nativePlayer.canNext
    property alias canSeek: nativePlayer.canSeek
    property alias canShuffle: nativePlayer.canShuffle
    property alias canRepeat: nativePlayer.canRepeat
    property alias shuffle: nativePlayer.shuffle
    property alias repeat: nativePlayer.repeat
    property alias positionInterval: nativePlayer.positionInterval
    function switchSession(step) { source.switchSession(step) }
    function seek(value) { source.seek(value) }
    function cycleRepeat() { source.cycleRepeat() }
    function toggleShuffle() { source.toggleShuffle() }
    function openApp() { source.openApp() }
    property bool detailed: false
    // Under a full-screen app nobody sees where the track is
    property bool asleep: false
    readonly property bool connected: available
    readonly property string selected: available ? appId : ""
    property var live: null
    property string art: ""
    // The last cover of each player: it is told only once, also while another player is selected
    property var covers: ({})
    property double sampled: 0
    property double now: 0
    property int requested: -1
    readonly property bool pending: requested >= 0
    readonly property bool displayPlaying: available && (live ? live.playing : playing)
    readonly property string trackTitle: live?.title || title
    readonly property string trackArtist: live ? live.artist || "" : artist
    readonly property string picture: art || (trackTitle === title && trackArtist === artist ? thumbnail : "")
    readonly property string identity: JSON.stringify([selected, trackTitle, trackArtist])
    readonly property real trackDuration: live?.duration ?? (title === trackTitle ? duration : 0)
    readonly property real trackPosition: live?.position != null
        ? Math.min(trackDuration || Infinity, Math.max(0, live.position + (displayPlaying ? (now - sampled) * (live.rate ?? 1) / 1000 : 0)))
        : title === trackTitle ? position : 0
    // The ring around the record on the bar moves a dot every few seconds
    property bool ringed: false
    readonly property Timer glance: Timer {
        running: session.ringed && !session.asleep && !session.detailed && !!session.live && session.displayPlaying
        repeat: true
        interval: 2000
        onTriggered: session.now = Date.now()
    }
    readonly property Timer progress: Timer {
        running: !!session.live && session.detailed && session.displayPlaying
        repeat: true
        interval: 250
        onTriggered: session.now = Date.now()
    }

    function acceptState(message) {
        if (message?.cover) covers[message.id] = message
        if (!selected || message?.id !== selected) return
        if (message.cover) { art = coverOf(live); return }
        if (typeof message.playing !== "boolean") return
        if (message.title !== live?.title || message.artist !== live?.artist) art = coverOf(message)
        sampled = now = Date.now()
        live = message
        if (pending && Number(message.playing) === requested) clearRequest()
        expiry.restart()
    }
    function coverOf(track) {
        const known = track ? covers[track.id] : null
        return known && known.title === track.title && known.artist === track.artist ? known.cover : ""
    }
    function clearRequest() {
        requested = -1
        if (reply) reply.stop()
    }
    function skipTrack(forward) {
        if (!available || (forward ? !canNext : !canPrevious)) return
        if (forward) source.next()
        else source.previous()
    }
    function togglePlayback() {
        if (!available || !canPlayPause || pending) return
        requested = displayPlaying ? 0 : 1
        reply.restart()
        source.playPause()
    }
    onDisplayPlayingChanged: if (pending && Number(displayPlaying) === requested) clearRequest()
    onSelectedChanged: {
        clearRequest()
        live = null
        art = ""
    }
    readonly property Timer reply: Timer { interval: 1600; onTriggered: session.clearRequest() }
    readonly property Timer expiry: Timer {
        interval: 5600
        onTriggered: {
            session.live = null
            session.art = ""
        }
    }
}
