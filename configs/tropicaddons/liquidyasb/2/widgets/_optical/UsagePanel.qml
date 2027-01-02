import "LiquidStrings.js" as Strings
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Themes

// What the processor and the memory show: how much is used, over the last minute or so, and one line of facts
Item {
    id: view
    property bool systemReducedMotion: false
    required property Theme theme
    required property string heading
    required property real usage
    required property var samples
    // Beside the figure, such as the speed
    required property string detail
    // Two short facts under the graph
    required property var facts
    property bool pinned: false
    signal togglePin()
    signal dragBy(real dx, real dy)
    implicitHeight: content.implicitHeight + 28
    implicitWidth: 340
    readonly property real percent: Math.max(0, Math.min(100, Number(usage) || 0))

    ColumnLayout {
        id: content
        anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 16; rightMargin: 16; topMargin: 12 }
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            PanelText {
                theme: view.theme
                Layout.fillWidth: true
                Layout.preferredHeight: 34
                verticalAlignment: Text.AlignVCenter
                text: view.heading
                size: 16
                font.weight: Font.DemiBold
                MouseArea {
                    anchors.fill: parent
                    enabled: view.pinned
                    cursorShape: Qt.SizeAllCursor
                    property point last
                    onPressed: mouse => last = mapToGlobal(mouse.x, mouse.y)
                    onPositionChanged: mouse => {
                        if (!pressed) return
                        const now = mapToGlobal(mouse.x, mouse.y)
                        view.dragBy(now.x - last.x, now.y - last.y)
                        last = now
                    }
                }
            }
            SymbolButton {
                objectName: "pin"
                // The glyph, not its round ground, ends on the card's edge
                Layout.rightMargin: -11
                systemReducedMotion: view.systemReducedMotion
                textColor: view.theme.colors.text
                focusPolicy: Qt.StrongFocus
                glyph: "\uf10d"
                tip: Strings.tr("Keep open")
                checked: view.pinned
                ToolTip.visible: hovered
                ToolTip.text: tip
                ToolTip.delay: 500
                onClicked: view.togglePin()
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 150
            radius: 16
            property bool opticalHover: true
            property string opticalKind: "usage-card"
            property real opticalCornerRadius: radius
            color: Qt.alpha("#ffffff", 0.055)
            border.width: 1
            border.color: Qt.alpha("#ffffff", 0.09)

            // Both stand on one line
            PanelText {
                id: figure
                objectName: "figure"
                theme: view.theme
                x: 14; y: 8
                text: Strings.tr("%1%").arg(Math.round(view.percent))
                size: 34
                font.weight: Font.DemiBold
                font.features: ({ "tnum": 1 })
            }
            PanelText {
                objectName: "detail"
                theme: view.theme
                anchors { right: parent.right; rightMargin: 14; baseline: figure.baseline }
                text: view.detail
                size: 13
                rank: 1
                font.features: ({ "tnum": 1 })
            }
            Canvas {
                id: plot
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 14; rightMargin: 14; bottomMargin: 14 }
                height: 74
                property var values: view.samples
                onValuesChanged: requestPaint()
                onWidthChanged: requestPaint()
                onAvailableChanged: if (available) requestPaint()
                onPaint: {
                    const c = getContext("2d")
                    if (!c || width < 4) return
                    c.reset(); c.clearRect(0, 0, width, height)
                    const low = height - 1, tall = height - 3
                    c.strokeStyle = "rgba(255,255,255,0.12)"; c.lineWidth = 1
                    c.beginPath(); c.moveTo(0, low + 0.5); c.lineTo(width, low + 0.5); c.stroke()
                    const all = Array.from(values ?? [])
                    if (all.length < 1) return
                    const step = width/59
                    const points = all.map((value, i) => ({ x: width - (all.length-1-i)*step, y: low - tall*Math.max(0, Math.min(100, Number(value) || 0))/100 }))
                    c.beginPath(); c.moveTo(points[0].x, points[0].y)
                    for (const p of points) c.lineTo(p.x, p.y)
                    c.lineTo(points[points.length-1].x, low); c.lineTo(points[0].x, low); c.closePath()
                    const shade = c.createLinearGradient(0, 0, 0, height)
                    shade.addColorStop(0, "rgba(255,255,255,0.30)"); shade.addColorStop(1, "rgba(255,255,255,0.03)")
                    c.fillStyle = shade; c.fill()
                    c.beginPath(); c.moveTo(points[0].x, points[0].y)
                    for (const p of points) c.lineTo(p.x, p.y)
                    c.strokeStyle = "rgba(255,255,255,0.90)"; c.lineWidth = 1.7; c.lineJoin = "round"; c.stroke()
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 14
            Layout.rightMargin: 14
            spacing: 12
            PanelText { theme: view.theme; text: view.facts[0] ?? ""; size: 12; rank: 1 }
            PanelText { theme: view.theme; Layout.fillWidth: true; horizontalAlignment: Text.AlignRight; text: view.facts[1] ?? ""; size: 12; rank: 1 }
        }
    }
}
