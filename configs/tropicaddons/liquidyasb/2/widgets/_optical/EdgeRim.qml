import QtQuick

// Lies over a panel's surface and draws its rim. Nothing in it moves by itself.
Item {
    id: rim
    required property Item surface
    anchors.fill: parent
    readonly property var here: Edge.screens[`${Screen.virtualX},${Screen.virtualY}`] ?? null
    readonly property var room: Window.window
    // The panel's corner on its screen. Read again whenever the panel or its window moves or grows.
    readonly property point origin: {
        if (!room || !visible) return Qt.point(0, 0)
        const watched = [room.x, room.y, surface.width, surface.height, surface.scale]
        const at = mapToItem(null, 0, 0)
        return Qt.point(room.x + at.x - Screen.virtualX, room.y + at.y - Screen.virtualY)
    }
    // A window behind the panel: the wallpaper would then be a hole to the desktop in the middle of it
    readonly property bool clear: {
        const windows = here?.windows
        if (!windows || !room) return false
        const k = Screen.devicePixelRatio
        const left = origin.x*k, top = origin.y*k, right = left + width*k, bottom = top + height*k
        return !windows.some(w => w[0] < right && w[2] > left && w[1] < bottom && w[3] > top)
    }
    // Only the part of the wallpaper behind the panel's window is kept, not a whole screen for every panel. A little
    // larger than the window, as the edge bends what lies beside it, and in steps, so it is not read anew for each dot.
    readonly property rect part: {
        if (!room?.visible) return Qt.rect(0, 0, 64, 64)
        const x = room.x - Screen.virtualX, y = room.y - Screen.virtualY
        const left = Math.max(0, Math.floor((x - 32)/64)*64), top = Math.max(0, Math.floor((y - 32)/64)*64)
        return Qt.rect(left, top, Math.max(64, Math.min(Screen.width, Math.ceil((x + room.width + 32)/64)*64) - left),
            Math.max(64, Math.min(Screen.height, Math.ceil((y + room.height + 32)/64)*64) - top))
    }
    // The part that the picture shows: while a panel grows the one it had stays until the next is read
    property rect held: Qt.rect(0, 0, 0, 0)
    // The picture has half as many dots as the screen
    readonly property real dots: Screen.devicePixelRatio/2
    readonly property bool stripped: Edge.strip && clear && held.width > 0
    Image {
        id: picture
        visible: false
        asynchronous: true
        sourceClipRect: Qt.rect(rim.part.x*rim.dots, rim.part.y*rim.dots, rim.part.width*rim.dots, rim.part.height*rim.dots)
        retainWhileLoading: true
        cache: false
        onStatusChanged: if (status === Image.Ready) rim.held = rim.part; else if (status !== Image.Loading) rim.held = Qt.rect(0, 0, 0, 0)
        // Given up while the panel still fades: a window that is not drawn any more would keep it in memory
        source: Edge.strip && rim.room?.visible && !(rim.room.closing && rim.surface.opacity < 0.8) ? rim.here?.picture ?? "" : ""
    }
    ShaderEffect {
        anchors.fill: parent
        visible: (Edge.light || rim.stripped) && GraphicsInfo.api !== GraphicsInfo.Software && status !== ShaderEffect.Error
        blending: true
        fragmentShader: Qt.resolvedUrl("shaders/rim.frag.qsb")
        readonly property size size: Qt.size(width, height)
        readonly property real radius: rim.surface.radius ?? 0
        readonly property real light: Edge.light ? 1 : 0
        readonly property real strip: rim.stripped ? Math.max(0, Math.min(1, rim.surface.opacity*5 - 4)) : 0
        readonly property point origin: Qt.point(rim.origin.x - rim.held.x, rim.origin.y - rim.held.y)
        readonly property size screenSize: Qt.size(Math.max(1, rim.held.width), Math.max(1, rim.held.height))
        readonly property color tint: rim.surface.color ?? "#00000000"
        property Image wall: picture
    }
}
