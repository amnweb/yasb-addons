import QtQuick
import Yasb
import QtQuick.Templates as T

// A pane that fills from below, or from the left when it is horizontal, moved from wherever it is taken hold of,
// as on a phone
T.Slider {
    id: pillar
    property color paneInk: Qt.alpha("#ffffff", 0.10)
    property color fillInk: Qt.alpha("#ffffff", 0.92)
    property color inkOnPane: "#ffffff"
    property color inkOnFill: "#202020"
    property string glyph
    property int glyphSize: 24
    property bool darkSurface: true
    property real corner: 26
    property bool systemReducedMotion: false
    readonly property bool reducedMotion: systemReducedMotion || Qt.styleHints.accessibility?.motionPreference === 1 || Environment.value("LIQUIDYASB_REDUCED_MOTION") === "1"
    // The whole pane is held, so the light under the pointer does not frame it a second time
    readonly property bool opticalSlider: true
    orientation: Qt.Vertical
    readonly property bool lying: orientation === Qt.Horizontal
    // What a lying one says at its end
    property string words: `${Math.round(amount)}`
    // Beside the glyph of a lying one, for a level that does not explain itself
    property string caption
    // With this a click on the glyph is its own action, else it takes the level there like the rest of the pane
    property bool glyphActs: false
    signal glyphClicked
    // The pointer let go of a level it changed, after the last value was told
    signal handled
    from: 0; to: 100; stepSize: 1
    implicitWidth: lying ? 240 : 72
    implicitHeight: lying ? 52 : 154
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    readonly property bool held: grip.pressed
    // A screen answers late, so the level shows what was chosen until the value has had time to follow
    property real chosen: -1
    readonly property real amount: chosen >= 0 ? chosen : value
    Timer { id: settle; interval: 700; onTriggered: if (pillar.held) restart(); else pillar.chosen = -1 }
    // How far the pointer went past an end. The pane gives way a little and springs back.
    property real over: 0
    readonly property real give: yielding.value
    Spring { id: yielding; goal: pillar.held ? pillar.over : 0; on: !pillar.reducedMotion; spring: 4; damping: 0.28; epsilon: 0.002 }
    // At most 15 times a second while it is held, and always where it is let go
    signal picked(real value)
    Timer { id: teller; property bool due: false; interval: 66; onTriggered: if (due) { due = false; pillar.picked(pillar.chosen); start() } }
    transform: Scale {
        origin.x: !pillar.lying ? pillar.width/2 : pillar.give >= 0 ? 0 : pillar.width
        origin.y: pillar.lying ? pillar.height/2 : pillar.give >= 0 ? pillar.height : 0
        yScale: pillar.lying ? 1 - Math.abs(pillar.give)*0.05 : 1 + Math.abs(pillar.give)*0.06
        xScale: pillar.lying ? 1 + Math.abs(pillar.give)*0.02 : 1 - Math.abs(pillar.give)*0.04
    }

    background: Item {
        ShaderEffect {
            id: pane
            anchors.fill: parent
            visible: !plain.visible
            opacity: pillar.enabled ? 1 : 0.45
            fragmentShader: Qt.resolvedUrl("shaders/level.frag.qsb")
            readonly property size size: Qt.size(width, height)
            readonly property real corner: pillar.corner
            readonly property real level: pillar.shown
            readonly property real press: pressGlide.value
            Glide { id: pressGlide; goal: pillar.held ? 1 : 0; duration: pillar.reducedMotion ? 0 : 140 }
            readonly property real hover: pillar.hovered ? 1 : 0
            readonly property real ring: pillar.visualFocus ? 1 : 0
            readonly property real bright: pillar.darkSurface ? 0 : 1
            readonly property real lying: pillar.lying ? 1 : 0
            readonly property color paneInk: pillar.paneInk
            readonly property color fillInk: pillar.fillInk
        }
        Rectangle {
            id: plain
            anchors.fill: parent
            visible: GraphicsInfo.api === GraphicsInfo.Software || pane.status === ShaderEffect.Error
            radius: 8; color: pillar.paneInk; clip: true
            Rectangle { z: 1; anchors.fill: parent; visible: pillar.visualFocus; radius: 8; color: "transparent"; border.width: 2; border.color: pillar.inkOnPane }
            Rectangle { anchors.bottom: parent.bottom; width: parent.width*(pillar.lying ? pillar.shown : 1); height: parent.height*(pillar.lying ? 1 : pillar.shown); radius: 8; color: pillar.fillInk }
        }
    }
    // The fill flows to a new value; under the finger it follows at once
    readonly property real shown: levelGlide.value
    Glide { id: levelGlide; goal: Math.max(0, Math.min(1, (pillar.amount-pillar.from)/(pillar.to-pillar.from))); on: !pillar.reducedMotion && !pillar.held; duration: 220; curve: Easing.OutCubic }

    // What a lying one shows. It is there twice, on the pane and on the fill, each cut where the fill ends,
    // so it can be read wherever that is.
    component Legend: Item {
        id: legend
        required property color ink
        width: pillar.width; height: pillar.height
        Symbol {
            x: 16; anchors.verticalCenter: parent.verticalCenter
            text: pillar.glyph; size: pillar.glyphSize; color: legend.ink
            opacity: pillar.enabled ? 1 : 0.5
        }
        Text {
            x: 16 + pillar.glyphSize + 9; anchors.verticalCenter: parent.verticalCenter
            text: pillar.caption
            color: legend.ink
            font.family: pillar.font.family
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }
        Text {
            anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
            text: pillar.enabled ? pillar.words : "–"
            color: legend.ink
            font.family: pillar.font.family
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }
    }
    component Upright: Item {
        id: upright
        required property color ink
        width: pillar.width; height: pillar.height
        Symbol {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height - height - (pillar.width < 60 ? 11 : 15)
            text: pillar.glyph
            size: pillar.glyphSize
            color: upright.ink
            opacity: pillar.enabled ? 1 : 0.5
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: pillar.width < 60 ? 9 : 14
            text: pillar.enabled ? `${Math.round(pillar.amount)}` : "–"
            opacity: numberGlide.value
            color: upright.ink
            font.family: pillar.font.family
            font.pixelSize: pillar.width < 60 ? 11 : 13
            font.weight: Font.DemiBold
        }
    }
    contentItem: Item {
        Item {
            visible: pillar.lying
            x: edge.width; width: parent.width - x; height: parent.height
            clip: true
            Legend { x: -parent.x; ink: pillar.inkOnPane }
        }
        Item {
            id: edge
            visible: pillar.lying
            width: Math.round(pillar.shown*pillar.width); height: parent.height
            clip: true
            Legend { ink: pillar.inkOnFill }
        }
        // An upright one is cut the same way, so its glyph and its number can be read at every level
        Item {
            id: rest
            visible: !pillar.lying
            width: parent.width; height: Math.round((1-pillar.shown)*pillar.height)
            clip: true
            Upright { ink: pillar.inkOnPane }
        }
        Item {
            visible: !pillar.lying
            y: rest.height; width: parent.width; height: parent.height - y
            clip: true
            Upright { y: -parent.y; ink: pillar.inkOnFill }
        }
        Glide { id: numberGlide; goal: pillar.held || pillar.hovered || pillar.visualFocus ? 1 : 0; duration: pillar.reducedMotion ? 0 : 130 }
    }
    // Qt's slider jumps to the pointer. Here the level moves by as much as the pointer does.
    MouseArea {
        id: grip
        // Where the pointer is along the way the level goes, less where the level is higher
        property real startAt
        property real startValue
        property bool moved: false
        function along(mouse) { const at = mapToGlobal(mouse.x, mouse.y); return pillar.lying ? -at.x : at.y }
        anchors.fill: parent
        preventStealing: true
        cursorShape: Qt.PointingHandCursor
        function set(value) {
            const next = Math.round(Math.max(pillar.from, Math.min(pillar.to, value)))
            if (next === Math.round(pillar.amount)) return
            pillar.chosen = next
            settle.restart()
            if (teller.running) teller.due = true
            else { pillar.picked(next); teller.start() }
        }
        // A mouse reports up to a thousand times a second, the pane follows with the clock
        property real aimAt
        property bool fresh: false
        Pacer { id: gripPacer; onBeat: if (grip.fresh) grip.follow(); else stop() }
        function follow() {
            fresh = false
            const wanted = startValue + (startAt - aimAt)*(pillar.to-pillar.from)/(pillar.lying ? pillar.width : pillar.height)
            const past = wanted > pillar.to ? wanted-pillar.to : wanted < pillar.from ? wanted-pillar.from : 0
            pillar.over = Math.max(-1, Math.min(1, past/60))
            set(wanted)
        }
        onCanceled: { gripPacer.stop(); fresh = false }
        function finish() {
            if (teller.due) { teller.stop(); teller.due = false; pillar.picked(pillar.chosen) }
            if (Math.round(pillar.amount) !== Math.round(startValue)) pillar.handled()
        }
        onReleased: {
            gripPacer.stop()
            if (fresh) follow()
            if (moved) finish()
        }
        // A click takes a lying level to where it was made
        onClicked: mouse => {
            if (!pillar.lying || moved) return
            if (pillar.glyphActs && mouse.x < 48) { pillar.glyphClicked(); return }
            set(pillar.from + mouse.x/pillar.width*(pillar.to-pillar.from))
            finish()
        }
        onPressed: mouse => { fresh = false; moved = false; startAt = along(mouse); startValue = pillar.amount; pillar.over = 0; pillar.forceActiveFocus(Qt.MouseFocusReason) }
        onPositionChanged: mouse => {
            if (!pressed) return
            aimAt = along(mouse)
            // A hand that shakes a little still clicks
            if (Math.abs(aimAt - startAt) > 3) moved = true
            if (!moved) return
            fresh = true
            if (!gripPacer.running) { follow(); gripPacer.start() }
        }
        onWheel: wheel => {
            if (wheel.angleDelta.y === 0) { wheel.accepted = false; return }
            set(pillar.amount + (wheel.angleDelta.y > 0 ? 5 : -5))
        }
    }
    // The keyboard changes it through Qt
    onMoved: { chosen = -1; picked(Math.round(value)) }
}
