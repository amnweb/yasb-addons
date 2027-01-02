import QtQuick
import QtQuick.Layouts
import Yasb.Themes

// One column of a time: it turns with the wheel, the arrows and a click, and numbers can be typed
PathView {
    id: wheel
    required property Theme theme
    property bool reducedMotion: false
    property string name
    // 1 on a 12-hour clock
    property int first: 0
    // Shown instead of the numbers, such as AM and PM
    property var words: []
    readonly property int value: currentIndex + first
    property string typed: ""
    property real scrolled: 0
    signal accepted()

    function show(number: int) {
        highlightMoveDuration = 0
        currentIndex = number - first
        highlightMoveDuration = Qt.binding(() => wheel.reducedMotion ? 0 : 150)
    }
    function type(digit: string) {
        let text = typed + digit
        if (text.length > 2 || Number(text) >= count + first) text = digit
        typed = text
        typing.restart()
        if (Number(text) >= first && Number(text) < count + first) currentIndex = Number(text) - first
    }
    function turn(up: bool) {
        if (words.length > 0) currentIndex = up ? 0 : count-1
        else if (up) decrementCurrentIndex()
        else incrementCurrentIndex()
    }

    Layout.fillWidth: true
    Layout.preferredWidth: 1
    implicitHeight: 114
    clip: true
    activeFocusOnTab: true
    interactive: words.length === 0
    pathItemCount: words.length > 0 ? undefined : 5
    preferredHighlightBegin: 0.5
    preferredHighlightEnd: 0.5
    highlightRangeMode: PathView.StrictlyEnforceRange
    snapMode: PathView.SnapToItem
    highlightMoveDuration: reducedMotion ? 0 : 150
    Accessible.role: Accessible.SpinBox
    Accessible.name: `${name} ${words[currentIndex] ?? value}`
    Keys.onUpPressed: turn(true)
    Keys.onDownPressed: turn(false)
    Keys.onReturnPressed: accepted()
    Keys.onEnterPressed: accepted()
    Keys.onPressed: event => {
        if (words.length === 0 && event.text >= "0" && event.text <= "9") {
            type(event.text)
            event.accepted = true
        }
    }
    onActiveFocusChanged: typed = ""
    // Five rows of 38, the outer ones out of sight. Two words stand on the first two.
    path: Path {
        startX: wheel.width / 2; startY: wheel.words.length > 0 ? 19 : -38
        PathLine { x: wheel.width / 2; y: wheel.words.length > 0 ? 95 : 152 }
    }
    delegate: Text {
        id: row
        required property int index
        readonly property bool chosen: PathView.isCurrentItem
        property bool opticalHover: true
        property real opticalCornerRadius: 12
        property real opticalInsetX: 4
        property real opticalInsetY: 2
        width: PathView.view?.width ?? 0
        height: 38
        text: wheel.words[index] ?? String(index + wheel.first).padStart(2, "0")
        textFormat: Text.PlainText
        color: chosen ? wheel.theme.colors.text : wheel.theme.colors.textTertiary
        font.family: wheel.theme.popup.font.family
        font.pixelSize: chosen ? 22 : 15
        font.weight: chosen ? Font.DemiBold : Font.Normal
        font.features: ({ "tnum": 1 })
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        TapHandler { onTapped: { wheel.forceActiveFocus(); wheel.currentIndex = row.index } }
    }
    Timer { id: typing; interval: 1500; onTriggered: wheel.typed = "" }
    WheelHandler {
        onWheel: event => {
            wheel.scrolled += event.angleDelta.y
            if (Math.abs(wheel.scrolled) < 120) return
            wheel.turn(wheel.scrolled > 0)
            wheel.scrolled = 0
        }
    }
}
