pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb.Themes
import "../_optical" as Glass
import "../_optical/LiquidStrings.js" as Strings

// How much of an assistant is used. It is glass as every control, in the colours of the service it is about.
Button {
    id: card
    required property ControlSource source
    required property Theme theme
    required property int columns
    required property int rows
    required property real corner
    required property bool reducedMotion
    property bool locked: false
    property real opticalCornerRadius: corner
    readonly property bool claude: source.brand === "claude"
    // Claude's clay and cream, ChatGPT's black and white
    readonly property color brandInk: claude ? "#D97757" : "#ffffff"
    readonly property color ink: claude ? "#FAF1EA" : "#ffffff"
    readonly property color softInk: Qt.alpha(ink, 0.72)
    readonly property color track: Qt.alpha(ink, 0.18)
    readonly property string face: theme.popup.font.family
    // Claude sets its figures in a book face
    readonly property string figureFace: claude ? "Georgia" : face
    readonly property var limits: source.windows
    readonly property var days: source.days

    padding: 0; leftPadding: 0; rightPadding: 0; topPadding: 0; bottomPadding: 0
    leftInset: 0; rightInset: 0; topInset: 0; bottomInset: 0
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    activeFocusOnTab: !locked
    Accessible.name: [source.title, source.detail].concat(limits.map(limit => `${limit.title} ${Strings.tr("%1% left").arg(Math.round(limit.share*100))}`)).join(", ")
    ToolTip.visible: hovered && rows === 1 && !locked
    ToolTip.delay: 500
    ToolTip.text: source.title + ", " + source.detail
    onClicked: if (!locked) source.activated()

    background: Rectangle {
        radius: card.corner
        gradient: Gradient {
            GradientStop { position: 0; color: card.claude ? Qt.rgba(0.85, 0.47, 0.34, card.down ? 0.80 : 0.68) : Qt.rgba(0.10, 0.10, 0.11, card.down ? 0.78 : 0.62) }
            GradientStop { position: 1; color: card.claude ? Qt.rgba(0.70, 0.34, 0.23, card.down ? 0.80 : 0.62) : Qt.rgba(0, 0, 0, card.down ? 0.80 : 0.66) }
        }
        border.width: card.visualFocus ? 2 : 1
        border.color: Qt.alpha(card.claude ? "#FFD9C7" : "#ffffff", card.visualFocus ? 0.7 : card.claude ? 0.38 : 0.22)
    }

    component Ink: Text {
        property int size: 11
        color: card.ink
        font.family: card.face
        font.pixelSize: size
        textFormat: Text.PlainText
        elide: Text.ElideRight
    }
    // What is left, as a bar that empties
    component Limit: ColumnLayout {
        id: limit
        required property var modelData
        property bool long: false
        // Where a line of its own does not fit, the time stands behind the name
        property bool inline: false
        // The heading says that it is what is left
        property bool bare: false
        readonly property color fill: card.level(modelData.share)
        spacing: 3
        RowLayout {
            spacing: 4
            Ink { Layout.fillWidth: true; Layout.minimumWidth: 0; text: limit.modelData.title + (limit.inline && limit.modelData.resetTime ? " · " + limit.modelData.resetTime : ""); color: card.softInk }
            Ink { text: Strings.tr(limit.long && !limit.bare ? "%1% left" : "%1%").arg(Math.round(limit.modelData.share*100)); font.weight: Font.DemiBold }
        }
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 5
            radius: 2.5
            color: card.track
            Rectangle {
                visible: limit.modelData.share > 0
                width: Math.max(height, parent.width*limit.modelData.share)
                height: parent.height
                radius: 2.5
                color: limit.fill
                Behavior on width { enabled: !card.reducedMotion; NumberAnimation { duration: 350; easing.type: Easing.OutCubic } }
            }
        }
        Ink { visible: limit.long && !limit.inline && text !== ""; Layout.fillWidth: true; text: limit.modelData.resetText; size: 11; color: card.softInk }
    }
    // The last seven days, drawn as if by hand
    component Week: Canvas {
        id: week
        property bool lettered: true
        readonly property var days: card.days
        onDaysChanged: requestPaint()
        onAvailableChanged: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            const c = getContext("2d")
            c.reset()
            if (days.length === 0 || height < 12) return
            const foot = lettered ? 13 : 1, most = Math.max(1, ...days.map(day => day.tokens)), step = width/days.length
            const wide = Math.min(14, step*0.6), tall = height-foot
            c.font = `10px "${card.face}"`
            c.textAlign = "center"
            days.forEach((day, index) => {
                const now = index === days.length-1, x = step*(index+0.5)
                const h = Math.max(3, tall*day.tokens/most)
                // The same small unevenness every time, so the bars do not tremble when they are drawn again
                const wave = n => (Math.sin((index+1)*12.9898 + n*78.233)*43758.5453 % 1)*1.1
                const l = x-wide/2, r = x+wide/2, t = Math.max(1, tall-h), b = tall, bow = Math.min(4, h/2)
                c.fillStyle = Qt.alpha(card.ink, day.tokens === 0 ? 0.22 : now ? 1 : 0.5)
                c.beginPath()
                c.moveTo(l+wave(1), b)
                c.lineTo(l+wave(2)*0.7, t+bow)
                c.quadraticCurveTo(l+wave(3)*0.5, t+wave(4)*0.4, x-wide*0.15, t+wave(5)*0.5)
                c.quadraticCurveTo(r+wave(6)*0.5, t+wave(7)*0.4, r+wave(8)*0.7, t+bow)
                c.lineTo(r+wave(9), b)
                c.closePath()
                c.fill()
                if (!lettered) return
                c.fillStyle = Qt.alpha(card.ink, now ? 1 : 0.65)
                c.fillText(day.letter, x, height-2)
            })
        }
    }
    component Head: RowLayout {
        id: head
        property bool rest: false
        spacing: 7
        BrandMark { brand: card.source.brand; ink: card.ink; Layout.preferredWidth: 18; Layout.preferredHeight: 18 }
        Ink { Layout.fillWidth: true; Layout.minimumWidth: 0; text: card.source.title; size: 13; font.weight: Font.DemiBold; font.family: card.figureFace }
        Ink { visible: head.rest; text: Strings.tr("left"); size: 11; color: card.softInk }
    }
    component Figure: ColumnLayout {
        id: figure
        property int size: 26
        property string value
        property string caption
        spacing: -1
        Ink { Layout.fillWidth: true; text: figure.value; size: figure.size; font.family: card.figureFace; font.weight: card.claude ? Font.Normal : Font.DemiBold }
        Ink { Layout.fillWidth: true; text: figure.caption; size: 11; color: card.softInk }
    }
    component Note: Ink { text: card.source.detail; wrapMode: Text.WordWrap; maximumLineCount: 3; color: card.softInk }

    // Amber and red are hard to see on clay, so there a low rest is yellow
    function level(share) { return share > 0.25 ? ink : claude ? "#FFE27A" : share > 0.1 ? "#FFC36B" : "#FF7A6B" }
    component Offer: MouseArea {
        id: offer
        visible: card.source.offer !== ""
        implicitWidth: words.implicitWidth+20; implicitHeight: 24
        enabled: !card.locked
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        activeFocusOnTab: visible && enabled
        Accessible.role: Accessible.Button
        Accessible.name: card.source.offer
        Accessible.onPressAction: card.source.offerTaken()
        Keys.onReturnPressed: card.source.offerTaken()
        Keys.onSpacePressed: card.source.offerTaken()
        onClicked: card.source.offerTaken()
        Rectangle { anchors.fill: parent; radius: 12; color: Qt.alpha(card.ink, offer.pressed ? 0.8 : offer.containsMouse || offer.activeFocus ? 1 : 0.9) }
        Ink { id: words; anchors.centerIn: parent; text: card.source.offer; font.weight: Font.DemiBold; color: card.claude ? "#8F4327" : "#000000" }
    }
    readonly property bool empty: limits.length === 0 && days.length === 0
    contentItem: Loader {
        sourceComponent: card.columns === 1 ? round : card.rows === 1 ? pill : card.columns === 6 ? broad : card.rows === 2 ? low : square
    }

    Component {
        id: round
        Item {
            Canvas {
                id: arc
                readonly property real share: card.source.share
                onShareChanged: requestPaint()
                onAvailableChanged: requestPaint()
                anchors.fill: parent
                visible: share >= 0
                onPaint: {
                    const c = getContext("2d"), r = width/2-3.5
                    c.reset()
                    c.lineWidth = 2.5; c.lineCap = "round"
                    c.strokeStyle = card.track
                    c.beginPath(); c.arc(width/2, height/2, r, 0, 2*Math.PI); c.stroke()
                    if (share <= 0) return
                    c.strokeStyle = card.level(share)
                    c.beginPath(); c.arc(width/2, height/2, r, -Math.PI/2, -Math.PI/2+2*Math.PI*Math.min(1, share)); c.stroke()
                }
            }
            BrandMark { anchors.centerIn: parent; brand: card.source.brand; ink: card.ink; width: arc.visible ? 19 : 23; height: width }
        }
    }
    Component {
        id: pill
        RowLayout {
            spacing: 8
            Rectangle {
                Layout.leftMargin: 7
                Layout.preferredWidth: 30; Layout.preferredHeight: 30
                radius: 15
                color: card.claude ? "#FAF1EA" : "#ffffff"
                BrandMark { anchors.centerIn: parent; width: 19; height: 19; brand: card.source.brand; ink: card.claude ? "#D97757" : "#000000" }
            }
            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.rightMargin: 12
                spacing: card.limits.length > 0 ? 4 : 0
                RowLayout {
                    Ink { Layout.fillWidth: true; Layout.minimumWidth: 0; text: card.source.title; size: 12; font.weight: Font.DemiBold; font.family: card.figureFace }
                    Ink { visible: card.limits.length > 0; text: Strings.tr("%1%").arg(Math.round(card.source.share*100)); font.weight: Font.DemiBold }
                }
                Rectangle {
                    visible: card.limits.length > 0
                    Layout.fillWidth: true
                    implicitHeight: 4; radius: 2; color: card.track
                    Rectangle { visible: card.source.share > 0; width: Math.max(4, parent.width*card.source.share); height: 4; radius: 2; color: card.level(card.source.share) }
                }
                Ink { visible: card.limits.length === 0; Layout.fillWidth: true; text: card.source.detail; size: 11; color: card.softInk; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 9 }
            }
        }
    }
    Component {
        id: low
        ColumnLayout {
            spacing: 0
            ColumnLayout {
                Layout.fillWidth: true; Layout.fillHeight: true
                Layout.margins: 11
                spacing: 4
                Head { Layout.fillWidth: true; rest: card.limits.length > 0 }
                Item { Layout.fillHeight: true }
                Note { visible: card.empty; Layout.fillWidth: true }
                Repeater { model: card.limits; Limit { Layout.fillWidth: true; inline: true } }
                RowLayout {
                    visible: card.days.length > 0 && card.limits.length === 0
                    Layout.fillWidth: true
                    spacing: 6
                    Figure { Layout.fillWidth: true; Layout.minimumWidth: 0; size: 21; value: card.source.figure; caption: Strings.tr("tokens today") }
                    Week { Layout.preferredWidth: 56; Layout.preferredHeight: 36; lettered: false }
                }
            }
        }
    }
    Component {
        id: square
        ColumnLayout {
            spacing: 0
            ColumnLayout {
                Layout.fillWidth: true; Layout.fillHeight: true
                Layout.margins: 13
                spacing: 7
                Head { Layout.fillWidth: true; rest: card.limits.length > 0 && card.days.length > 0 }
                Item { Layout.fillHeight: true; visible: card.days.length === 0 }
                Note { visible: card.empty; Layout.fillWidth: true }
                Repeater { model: card.limits; Limit { Layout.fillWidth: true; long: true; inline: card.days.length > 0; bare: inline } }
                Figure { visible: card.days.length > 0 && card.limits.length === 0; size: card.source.offer ? 22 : 26; Layout.fillWidth: true; value: card.source.figure; caption: Strings.tr("tokens today") }
                Week { visible: card.days.length > 0; Layout.fillWidth: true; Layout.fillHeight: true; lettered: card.source.offer === "" }
                Offer { Layout.fillWidth: true }
            }
        }
    }
    Component {
        id: broad
        ColumnLayout {
            spacing: 0
            RowLayout {
                Layout.fillWidth: true; Layout.fillHeight: true
                Layout.margins: 14
                spacing: 16
                ColumnLayout {
                    Layout.preferredWidth: 104
                    Layout.maximumWidth: 104
                    Layout.fillHeight: true
                    spacing: 2
                    Head { Layout.fillWidth: true }
                    Item { Layout.fillHeight: true }
                    Figure { visible: !card.empty; Layout.fillWidth: true; size: card.rows > 2 ? 32 : 24; value: card.source.figure; caption: card.source.figureCaption }
                    Ink { visible: card.rows > 2 && text !== ""; Layout.fillWidth: true; Layout.topMargin: 6; text: card.source.note; size: 11; color: card.softInk; wrapMode: Text.WordWrap }
                }
                ColumnLayout {
                    Layout.fillWidth: true; Layout.fillHeight: true
                    Layout.minimumWidth: 0
                    spacing: card.rows > 2 ? 12 : 5
                    Item { Layout.fillHeight: true; visible: card.days.length === 0 || (card.rows < 3 && card.limits.length > 0) }
                    Note { visible: card.empty; Layout.fillWidth: true }
                    Repeater { model: card.limits; Limit { Layout.fillWidth: true; long: true; inline: card.rows < 3 || card.days.length > 0 } }
                    Item { Layout.fillHeight: true; visible: card.days.length === 0 || (card.rows < 3 && card.limits.length > 0) }
                    Week { visible: card.days.length > 0 && (card.rows > 2 || card.limits.length === 0); Layout.fillWidth: true; Layout.fillHeight: true }
                    Offer { visible: card.rows > 2 && card.source.offer !== ""; Layout.alignment: Qt.AlignRight }
                }
            }
        }
    }
}
