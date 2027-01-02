import QtQuick

// The covers that were played last, three by three in warm light. It is drawn once for a list of covers and is a
// finished picture from then on.
Item {
    id: wall
    // "data:" pictures, the newest first. Fewer than nine repeat, a single one fills the wall.
    property var covers: []
    property real radius: 16
    // How wide a single one is for its height. Nine are always square.
    property real shape: 1
    // Nothing is read or drawn while nobody sees it
    property bool showing: true
    property string drawn: "-"
    property var asked: []
    readonly property string wanted: covers.join("\n")
    onWantedChanged: refresh()
    onShowingChanged: refresh()
    Component.onCompleted: refresh()
    Accessible.ignored: true

    function refresh() {
        if (!showing || drawn === wanted) return
        asked = covers.filter((cover, at) => cover && covers.indexOf(cover) === at)
        for (const cover of asked) if (!sheet.isImageLoaded(cover)) sheet.loadImage(cover)
        if (arrived()) sheet.requestPaint()
    }
    function arrived(): bool { return asked.every(cover => sheet.isImageLoaded(cover) || sheet.isImageError(cover)) }

    Canvas {
        id: sheet
        anchors.fill: parent
        renderStrategy: Canvas.Immediate
        onImageLoaded: if (wall.arrived()) requestPaint()
        onAvailableChanged: wall.refresh()
        onWidthChanged: { wall.drawn = "-"; wall.refresh() }
        onPaint: {
            if (!wall.arrived()) return
            const c = getContext("2d"), good = wall.asked.filter(cover => isImageLoaded(cover)), across = good.length > 1 ? 3 : 1, side = width/across, dots = Screen.devicePixelRatio
            c.reset()
            c.beginPath()
            c.roundedRect(0, 0, width, height, wall.radius, wall.radius)
            c.clip()
            c.fillStyle = "#3b2a20"
            c.fillRect(0, 0, width, height)
            for (let i = 0; good.length > 0 && i < across*across; ++i) {
                // Three covers, or six, would stand in columns of the same one
                const row = Math.floor(i/3), cover = good[(i + (good.length % 3 === 0 && good.length < 9 ? row : 0)) % good.length]
                const wide = across > 1 ? 1 : wall.shape, w = (side+0.5)*Math.max(1, wide), h = (side+0.5)*Math.max(1, 1/wide)
                // A picture is brought to the size it is asked for before the screen's scale: asked for in dots it stays sharp
                c.save()
                c.scale(1/dots, 1/dots)
                c.drawImage(cover, (i%across*side - (w-side)/2)*dots, (Math.floor(i/across)*side - (h-side)/2)*dots, w*dots, h*dots)
                c.restore()
            }
            c.globalCompositeOperation = "qt-multiply"
            const light = c.createRadialGradient(width*0.5, height*0.3, 0, width*0.5, height*0.3, width*0.85)
            light.addColorStop(0, Qt.rgba(1, 0.81, 0.48, 0.6))
            light.addColorStop(0.45, Qt.rgba(0.66, 0.33, 0.11, 0.72))
            light.addColorStop(1, Qt.rgba(0.23, 0.09, 0.02, 0.88))
            c.fillStyle = light
            c.fillRect(0, 0, width, height)
            wall.drawn = wall.wanted
            // The picture stays, what it was made from does not
            const done = wall.asked
            Qt.callLater(() => { for (const cover of done) unloadImage(cover) })
        }
    }
}
