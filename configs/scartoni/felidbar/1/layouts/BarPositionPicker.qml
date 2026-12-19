pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb.Themes
import "../themes/ColorSchemes"

RowLayout {
    id: picker

    required property Theme theme
    required property font font
    required property string edge
    signal picked(string edge)

    spacing: 4
    Repeater {
        model: ["top", "bottom", "left", "right"]
        delegate: Button {
            id: choice

            required property string modelData
            readonly property bool side: modelData === "left" || modelData === "right"
            readonly property bool selected: picker.edge === modelData
            readonly property color ink: selected ? picker.theme.colors.textOnAccent : picker.theme.colors.accent

            Layout.fillWidth: true
            Layout.preferredWidth: 1
            implicitHeight: 70
            leftPadding: 10
            rightPadding: 10
            topPadding: 0
            bottomPadding: 0
            opacity: enabled ? 1 : 0.45
            text: ColorSchemes.translate("appearance.edge." + modelData)
            Accessible.role: Accessible.RadioButton
            Accessible.name: text
            Accessible.checkable: true
            Accessible.checked: selected
            Keys.onReturnPressed: click()
            onClicked: if (!selected) picker.picked(modelData)

            background: Rectangle {
                radius: choice.down ? 10 : 14
                color: choice.selected ? picker.theme.colors.accent
                    : choice.hovered ? picker.theme.colors.controlHover : picker.theme.colors.background
                border.width: choice.visualFocus ? 2 : 0
                border.color: choice.ink
            }

            contentItem: Column {
                spacing: 6
                topPadding: 11
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 36
                    height: 23
                    radius: 4
                    color: "transparent"
                    border.color: choice.ink
                    Rectangle {
                        x: choice.modelData === "right" ? parent.width - width - 3 : 3
                        y: choice.modelData === "bottom" ? parent.height - height - 3 : 3
                        width: choice.side ? 4 : parent.width - 6
                        height: choice.side ? parent.height - 6 : 4
                        radius: 2
                        color: choice.ink
                    }
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: choice.text
                    font.family: picker.font.family
                    font.pixelSize: 13
                    font.weight: choice.selected ? Font.DemiBold : Font.Normal
                    color: choice.selected ? choice.ink : picker.theme.colors.text
                    Accessible.ignored: true
                }
            }
        }
    }
}
