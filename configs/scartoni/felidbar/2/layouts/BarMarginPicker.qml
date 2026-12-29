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
    required property bool floating
    readonly property bool pills: ColorSchemes.options.barFormat === "pills"
    signal picked(bool floating)

    spacing: 8
    Repeater {
        model: 2
        delegate: Button {
            id: choice

            required property int index
            readonly property bool floating: index === 1
            readonly property bool selected: picker.floating === floating
            readonly property color accent: picker.theme.colors.accent

            Layout.fillWidth: true
            Layout.preferredWidth: 1
            implicitHeight: 80
            horizontalPadding: 10
            verticalPadding: 7
            font: picker.font
            opacity: enabled ? 1 : 0.45
            text: ColorSchemes.translate(floating ? "appearance.floatingBar" : "appearance.straightBar")
            Accessible.role: Accessible.RadioButton
            Accessible.name: text
            Accessible.checkable: true
            Accessible.checked: selected
            Keys.onReturnPressed: click()
            onClicked: if (!selected) picker.picked(floating)

            background: Rectangle {
                radius: choice.down ? 10 : 15
                color: choice.hovered ? picker.theme.colors.controlHover
                    : choice.selected ? Qt.tint(picker.theme.colors.background, Qt.alpha(choice.accent, 0.12))
                    : picker.theme.colors.background
                border.width: choice.visualFocus ? 3 : choice.selected ? 2 : 0
                border.color: choice.visualFocus ? picker.theme.colors.text : choice.accent
                Behavior on radius { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
            }

            contentItem: Item {
                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 41
                    radius: 8
                    color: Qt.tint(picker.theme.colors.card, Qt.alpha(choice.accent, 0.22))

                    Rectangle {
                        id: strip

                        x: choice.floating ? 10 : 0
                        y: choice.floating ? 7 : 0
                        width: parent.width - 2 * x
                        height: 16
                        radius: Math.round((choice.floating ? ColorSchemes.floatingBarRadius
                            : ColorSchemes.options.barRadius) * height / 38)
                        topLeftRadius: choice.floating ? radius : parent.radius
                        topRightRadius: topLeftRadius
                        color: picker.theme.bar.background

                        Repeater {
                            model: 3
                            delegate: Row {
                                id: group

                                required property int index
                                x: index === 0 ? 5 : index === 1 ? Math.round((strip.width - width) / 2)
                                    : strip.width - width - 5
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 3
                                Repeater {
                                    model: picker.pills && group.index !== 1 ? 3 : 1
                                    delegate: Rectangle {
                                        required property int index
                                        width: group.index === 1 ? 22 : picker.pills ? (index === 1 ? 14 : 8) : 36
                                        height: 8
                                        radius: picker.pills ? 4 : 2
                                        color: group.index === 1 ? choice.accent : Qt.alpha(choice.accent, 0.75)
                                    }
                                }
                            }
                        }
                    }
                }

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    height: 20
                    spacing: 5
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: choice.selected
                        text: "\ue5ca"
                        font.family: picker.theme.popup.iconFont.family
                        font.pixelSize: 18
                        color: choice.accent
                        Accessible.ignored: true
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: choice.text
                        font: choice.font
                        color: picker.theme.colors.text
                        Accessible.ignored: true
                    }
                }
            }
        }
    }
}
