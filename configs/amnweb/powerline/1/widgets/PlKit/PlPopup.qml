pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Yasb.Bar
import Yasb.Common
import Yasb.Themes

// A widget's popup in the Powerline style: a rounded panel headed by a row of segments, a glyph and heading on the
// widget's colour, then a detail. Put the popup's content inside it: it is laid out in a column under the header.
// toggle() places it next to the widget, on the side away from the screen edge, and opens or closes it.
BackdropPopup {
    id: popup

    // The widget that opens the popup, and its bar
    required property Item host
    required property BarBase bar
    // The header; no header without a heading
    property string glyph
    property string heading
    property string detail
    // The detail takes clicks, sent as detailClicked
    property bool detailClickable: false
    property int tone: 0
    property real popupWidth: 320
    property real padding: 14
    property real spacing: 12
    property color surfaceColor: theme.popup.background
    property color borderColor: theme.popup.border
    property real radius: theme.popup.radius
    property color detailFill: theme.colors.card
    property color detailInk: theme.colors.text
    property font headingFont
    headingFont.family: theme.popup.font.family
    headingFont.pixelSize: 13
    headingFont.weight: Font.Bold
    property font iconFont
    iconFont.family: theme.popup.iconFont.family
    iconFont.weight: theme.popup.iconFont.weight
    iconFont.variableAxes: theme.popup.iconFont.variableAxes
    iconFont.pixelSize: 14
    property real reveal: 0
    default property alias body: column.data

    signal detailClicked()
    readonly property bool opensUp: bar.edge === "bottom"

    // Next to the widget on the bar's side away from the screen edge, kept on the screen
    function place() {
        const start = host.mapToGlobal(0, 0)
        const gap = theme.popup.gap
        const edge = bar.edge
        let px = edge === "left" ? start.x + host.width + gap
            : edge === "right" ? start.x - width - gap : start.x + (host.width - width) / 2
        let py = edge === "top" ? start.y + host.height + gap
            : edge === "bottom" ? start.y - height - gap : start.y + (host.height - height) / 2
        const screen = host.Screen
        px = Math.max(screen.virtualX + 8, Math.min(px, screen.virtualX + screen.width - width - 8))
        py = Math.max(screen.virtualY + 8, Math.min(py, screen.virtualY + screen.desktopAvailableHeight - height - 8))
        x = Math.round(px)
        y = Math.round(py)
    }

    function toggle() {
        if (visible) {
            close()
            return
        }
        place()
        open()
    }

    width: popupWidth
    height: frame.height
    anchor: host
    backdropItem: frame
    enter: NumberAnimation { target: popup; property: "reveal"; to: 1; duration: popup.theme.popup.openDuration; easing.type: Easing.OutCubic }
    exit: NumberAnimation { target: popup; property: "reveal"; to: 0; duration: popup.theme.popup.closeDuration; easing.type: Easing.InCubic }
    onVisibleChanged: {
        if (!visible)
            reveal = 0
    }

    // The popup is a window of its own, so it hides with the widget
    Component.onDestruction: hide()

    // Hides the popup with the bar, and keeps it next to the widget when the bar moves or the popup grows
    readonly property Connections followBar: Connections {
        target: popup.host.Window.window
        function onVisibleChanged() {
            if (!popup.host.Window.window?.visible)
                popup.hide()
        }
        function onXChanged() { if (popup.visible) popup.place() }
        function onYChanged() { if (popup.visible) popup.place() }
    }
    readonly property Connections followSize: Connections {
        target: popup
        function onHeightChanged() { if (popup.visible) popup.place() }
    }

    content: Rectangle {
        id: frame

        width: popup.popupWidth
        height: layout.implicitHeight + 2 * popup.padding
        radius: popup.radius
        color: popup.surfaceColor
        border.width: 1
        border.color: popup.borderColor
        opacity: popup.reveal
        transform: Translate { y: (1 - popup.reveal) * (popup.opensUp ? 8 : -8) }

        ColumnLayout {
            id: layout

            x: popup.padding
            y: popup.padding
            width: parent.width - 2 * popup.padding
            spacing: popup.spacing

            Row {
                id: header

                Layout.fillWidth: true
                visible: popup.heading !== ""
                spacing: Powerline.gap

                Segment {
                    id: headSegment

                    height: 28
                    inset: 0
                    interactive: false
                    animateWidth: false
                    tone: popup.tone
                    leftEdge: "cap"
                    rightEdge: "out"

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: text !== ""
                        text: popup.glyph
                        textFormat: Text.PlainText
                        color: headSegment.shownInk
                        font: popup.iconFont
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: popup.heading
                        textFormat: Text.PlainText
                        color: headSegment.shownInk
                        font: popup.headingFont
                    }
                }

                Segment {
                    id: detailSegment

                    height: 28
                    inset: 0
                    interactive: popup.detailClickable
                    acceptedButtons: Qt.LeftButton
                    animateWidth: false
                    visible: popup.detail !== ""
                    onClicked: popup.detailClicked()
                    fill: popup.detailFill
                    ink: popup.detailInk
                    leftEdge: "in"
                    rightEdge: "out"

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, Math.max(0, layout.width - headSegment.width - 3 * detailSegment.depth - 24))
                        text: popup.detail
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: detailSegment.shownInk
                        font.family: popup.headingFont.family
                        font.pixelSize: 12
                    }
                }
            }

            ColumnLayout {
                id: column

                Layout.fillWidth: true
                spacing: popup.spacing
            }
        }
    }
}
