pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb.Themes
import "../components" as Shared
import "../themes/ColorSchemes"
import "../widgets/HardwareMonitor" as Hardware
import "TopBarConfig.js" as BarConfig

ColumnLayout {
    id: links

    required property WidgetEditor editor
    required property Theme theme
    required property var groups
    required property var glyphs
    spacing: 10

    Repeater {
        model: links.groups
        delegate: ColumnLayout {
            id: section
            required property var modelData
            readonly property var entries: modelData.entries
            readonly property bool hardware: modelData.hardware
            Layout.fillWidth: true
            spacing: 5

            function joined(i: int): bool {
                if (i < 1 || i >= entries.length)
                    return false
                const a = entries[i - 1].name
                const b = entries[i].name
                const groups = links.editor.indicatorLayout.groups
                return hardware ? groups[a] === groups[b] : BarConfig.linked(a, b, links.editor.linkDraft)
            }

            Text {
                text: section.modelData.title
                font.family: links.theme.popup.font.family
                font.weight: Font.DemiBold
                font.pixelSize: 13
                color: links.theme.colors.textSecondary
                Accessible.role: Accessible.Heading
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: flow.implicitHeight + 20
                radius: 18
                color: links.theme.colors.card
                Flow {
                    id: flow
                    readonly property int iconWidth: Math.max(30, Math.min(42,
                        Math.floor((width + 26) / section.entries.length) - 26))
                    readonly property int step: iconWidth + 26
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 10
                    spacing: 0
                    Repeater {
                        model: section.entries
                        delegate: Item {
                            id: node
                            required property int index
                            required property var modelData
                            readonly property bool connected: section.joined(index)
                            readonly property bool nextConnected: section.joined(index + 1)
                            width: index === 0 ? flow.iconWidth : flow.step
                            height: 40

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                x: node.connected && node.x > 0 ? 0 : node.width - flow.iconWidth
                                width: node.width - x
                                height: Math.min(36, flow.iconWidth)
                                radius: height / 2
                                topLeftRadius: node.connected && node.x > 0 ? 0 : radius
                                bottomLeftRadius: topLeftRadius
                                topRightRadius: node.nextConnected && node.x + node.width + flow.step <= flow.width ? 0 : radius
                                bottomRightRadius: topRightRadius
                                color: Qt.alpha(links.theme.colors.accent, 0.15)
                            }
                            Text {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                width: flow.iconWidth
                                height: 38
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                text: links.glyphs[node.modelData.name] ?? "\ue1bd"
                                font: links.theme.bar.iconFont
                                color: links.theme.colors.accent
                                Accessible.name: node.modelData.label
                                HoverHandler { id: iconHover }
                                Shared.InternalToolTip {
                                    theme: links.theme
                                    requested: iconHover.hovered
                                    text: node.modelData.label
                                    delay: 250
                                }
                            }
                            Button {
                                id: link
                                visible: node.index > 0
                                anchors.verticalCenter: parent.verticalCenter
                                width: 26
                                height: 34
                                padding: 0
                                Accessible.name: !visible ? "" : ColorSchemes.translate(node.connected ? "widgets.unlink" : "widgets.link")
                                    .arg(section.entries[node.index - 1].label).arg(node.modelData.label)
                                Shared.InternalToolTip {
                                    theme: links.theme
                                    requested: link.hovered || link.visualFocus
                                    delay: 300
                                    text: link.Accessible.name
                                }
                                Keys.onReturnPressed: click()
                                HoverHandler { cursorShape: Qt.PointingHandCursor }
                                background: Rectangle {
                                    radius: link.down ? 8 : 17
                                    color: link.hovered ? links.theme.colors.controlHover : "transparent"
                                    border.width: link.visualFocus ? 2 : 0
                                    border.color: links.theme.colors.accent
                                    Behavior on radius { NumberAnimation { duration: 110 } }
                                }
                                contentItem: Text {
                                    text: node.connected ? "\ue157" : "\ue16f"
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                    font: links.theme.bar.iconFont
                                    color: node.connected ? links.theme.colors.accent : links.theme.colors.textSecondary
                                }
                                onClicked: {
                                    if (section.hardware)
                                        links.editor.stageIndicators({ groups: Hardware.IndicatorPreferences.toggleLink(
                                            links.editor.indicatorLayout, section.entries.map(item => item.name), node.index) })
                                    else
                                        links.editor.toggleLink(section.entries[node.index - 1].name, node.modelData.name)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
