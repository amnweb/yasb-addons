import QtQuick
import "FocusRounds.js" as Rounds
import "../_optical" as Glass

// Freeze the value when editing starts. A live countdown continues behind the field.
Item {
    id: field
    property string text
    property int seconds
    property string part: "work"
    property string unit
    property string tip
    property int size: 13
    property int weight: Font.Normal
    property string family
    property color color: "white"
    property color ink: "white"
    property bool editable: true
    property bool reducedMotion: false
    property Item follower: null
    property bool typing: false
    property int original: 0
    readonly property real progress: typingGlide.value
    Glass.Glide { id: typingGlide; goal: field.typing ? 1 : 0; on: !field.reducedMotion; duration: 190; curve: Easing.OutCubic }
    readonly property bool large: size > 20
    readonly property int maxWidth: large ? 136 : 68
    readonly property int typed: Rounds.parseDuration(input.text, part)
    readonly property bool invalid: typing && typed === 0
    signal chosen(int seconds)

    function begin() {
        if (!editable || typing) return
        original = seconds
        input.text = Rounds.entry(original)
        typing = true
        input.forceActiveFocus()
        input.selectAll()
    }
    function finish(blur) {
        if (!typing) return false
        if (invalid && !blur) { input.selectAll(); return false }
        const value = typed
        typing = false
        if (value && value !== original) chosen(value)
        return true
    }
    function cancel() { typing = false }
    function step(up) {
        input.text = Rounds.entry(Rounds.stepped(part, typed || original, 60, up))
        input.selectAll()
    }
    implicitWidth: maxWidth
    implicitHeight: shown.implicitHeight
    onEditableChanged: if (!editable) cancel()
    onVisibleChanged: if (!visible) cancel()
    onPartChanged: cancel()

    Rectangle {
        anchors.centerIn: parent
        width: Math.min(field.maxWidth, Math.max(field.size * 2, (field.typing ? digits.width : shown.implicitWidth) + (field.large ? 16 : 10)))
        height: field.large ? 46 : 26
        radius: height/2
        antialiasing: true
        color: Qt.alpha("#ffffff", field.typing ? 0.10 : over.containsMouse ? 0.07 : 0)
        border.width: field.typing ? 1.5 : 0
        border.color: field.invalid ? "#ff928c" : field.ink
        Behavior on color { enabled: !field.reducedMotion; ColorAnimation { duration: 120 } }
    }
    Text {
        id: shown
        anchors.centerIn: parent
        opacity: 1 - field.progress
        anchors.verticalCenterOffset: -field.progress * 6
        text: field.text
        textFormat: Text.PlainText
        color: field.color
        font.family: field.family
        font.pixelSize: field.size
        font.weight: field.weight
        font.features: ({ "tnum": 1 })
    }
    Row {
        id: digits
        anchors.centerIn: parent
        opacity: field.progress
        visible: field.typing || opacity > 0
        anchors.verticalCenterOffset: (1 - field.progress) * 6
        spacing: field.large ? 5 : 2
        TextInput {
            id: input
            width: Math.min(field.maxWidth - (field.large ? 16 : 10) - (suffix.visible ? suffix.width + digits.spacing : 0), Math.max(font.pixelSize*0.6, contentWidth + 3))
            clip: true
            enabled: field.typing
            color: field.color
            selectionColor: Qt.alpha(field.ink, 0.42)
            selectedTextColor: field.color
            font.family: field.family
            font.weight: field.weight
            font.pixelSize: field.large ? (text.length < 6 ? 32 : text.length <= 8 ? 27 : 19) : (text.length <= 7 ? 13 : 11)
            font.features: ({ "tnum": 1 })
            maximumLength: 32
            inputMethodHints: Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
            Accessible.name: field.tip
            onTextEdited: if (!field.reducedMotion) pulse.restart()
            SequentialAnimation {
                id: pulse
                NumberAnimation { target: input; property: "scale"; to: 1.05; duration: 55 }
                NumberAnimation { target: input; property: "scale"; to: 1; duration: 150; easing.type: Easing.OutCubic }
            }
            onAccepted: field.finish(false)
            onActiveFocusChanged: if (!activeFocus) field.finish(true)
            Keys.onShortcutOverride: event => event.accepted = event.key === Qt.Key_Escape
            Keys.onEscapePressed: field.cancel()
            Keys.onTabPressed: if (field.finish(false)) field.follower?.begin()
            Keys.onUpPressed: field.step(true)
            Keys.onDownPressed: field.step(false)
        }
        Text {
            id: suffix
            visible: /^\d+$/.test(input.text)
            anchors.baseline: input.baseline
            text: field.unit
            color: field.color
            opacity: 0.85
            font.family: field.family
            font.pixelSize: field.large ? 15 : 12
        }
    }
    MouseArea {
        id: over
        anchors.centerIn: parent
        width: parent.width
        height: field.large ? 48 : 28
        enabled: field.editable && !field.typing
        hoverEnabled: enabled
        cursorShape: Qt.IBeamCursor
        Accessible.role: Accessible.Button
        Accessible.name: field.tip + ": " + field.text
        Accessible.onPressAction: field.begin()
        onClicked: field.begin()
    }
}
