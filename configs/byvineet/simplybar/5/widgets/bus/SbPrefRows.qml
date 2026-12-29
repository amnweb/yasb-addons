pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Yasb.Themes

// Preference rows: [{ key, label, hint?, choices? }]. With `choices` it is a segmented
// control, otherwise a switch. `resetKeys` adds a link that restores those settings.
ColumnLayout {
    id: group

    required property Theme theme
    required property var rows
    property string title: ""
    property var resetKeys: []

    Layout.fillWidth: true
    spacing: 10

    RowLayout {
        visible: group.title !== "" || group.resetKeys.length > 0
        Layout.fillWidth: true

        Text {
            Layout.fillWidth: true
            text: group.title
            color: group.theme.colors.text
            font.family: group.theme.popup.font.family
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }

        Text {
            visible: group.resetKeys.length > 0
            text: qsTr("Reset to default")
            color: group.theme.colors.accent
            font.family: group.theme.popup.font.family
            font.pixelSize: 11

            MouseArea {
                anchors.fill: parent
                anchors.margins: -6
                cursorShape: Qt.PointingHandCursor
                onClicked: ControlBus.resetKeys(group.resetKeys)
            }
        }
    }

    Repeater {
        model: group.rows

        delegate: RowLayout {
            id: row
            required property var modelData
            readonly property var value: ControlBus.prefs[modelData.key]

            Layout.fillWidth: true
            spacing: 10

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    Layout.fillWidth: true
                    text: row.modelData.label
                    wrapMode: Text.WordWrap
                    color: group.theme.colors.text
                    font.family: group.theme.popup.font.family
                    font.pixelSize: 13
                }
                Text {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: row.modelData.hint ?? ""
                    wrapMode: Text.WordWrap
                    color: group.theme.colors.textSecondary
                    font.family: group.theme.popup.font.family
                    font.pixelSize: 11
                }
            }

            SbPillSwitch {
                visible: !row.modelData.choices
                theme: group.theme
                checked: row.value === true
                onToggled: ControlBus.setPref(row.modelData.key, checked)
            }

            Rectangle {
                id: segments
                readonly property var choices: row.modelData.choices ?? []
                readonly property int current: choices.findIndex(c => c.value === row.value)
                readonly property int segment: 66

                visible: choices.length > 0
                implicitWidth: choices.length * segment + 6
                implicitHeight: 28
                radius: 10
                color: group.theme.colors.backgroundSecondary

                SbSlidingHighlight {
                    visible: segments.current >= 0
                    x: 3 + segments.current * segments.segment
                    y: 3
                    width: segments.segment
                    height: 22
                    radius: 8
                    accent: group.theme.colors.accent
                }

                Row {
                    x: 3
                    y: 3

                    Repeater {
                        model: segments.choices

                        delegate: Text {
                            id: choice
                            required property var modelData
                            width: segments.segment
                            height: 22
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            text: modelData.label
                            color: row.value === modelData.value ? group.theme.colors.text : group.theme.colors.textSecondary
                            font.family: group.theme.popup.font.family
                            font.pixelSize: 11

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ControlBus.setPref(row.modelData.key, choice.modelData.value)
                            }
                        }
                    }
                }
            }
        }
    }
}
