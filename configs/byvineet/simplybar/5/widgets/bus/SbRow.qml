pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Yasb.Themes

// One setting: title and hint on the left, a switch, segments or custom controls on the right
RowLayout {
    id: row
    required property Theme theme
    property string title
    property string hint
    property var choices: []
    property var value
    property bool toggle: false
    signal picked(var next)

    Layout.fillWidth: true
    Layout.minimumHeight: 52
    spacing: 8

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 2
        Text { Layout.fillWidth: true; text: row.title; wrapMode: Text.WordWrap; color: row.theme.colors.text; font.family: row.theme.popup.font.family; font.pixelSize: 14 }
        Text { Layout.fillWidth: true; visible: text !== ""; text: row.hint; wrapMode: Text.WordWrap; color: row.theme.colors.textTertiary; font.family: row.theme.popup.font.family; font.pixelSize: 12 }
    }
    SbPillSwitch {
        visible: row.toggle
        theme: row.theme
        checked: row.value === true
        // A click replaces the binding, so restore it to follow resets
        onToggled: {
            row.picked(checked)
            checked = Qt.binding(() => row.value === true)
        }
    }
    Rectangle {
        visible: row.choices.length > 0
        implicitWidth: segments.width + 6
        implicitHeight: 30
        radius: 9
        color: row.theme.colors.backgroundSecondary
        Row {
            id: segments
            x: 3; y: 3
            Repeater {
                model: row.choices
                delegate: Rectangle {
                    id: seg
                    required property var modelData
                    width: row.choices.length > 4 ? 56 : 75; height: 24; radius: 7
                    color: row.value === modelData.value ? row.theme.colors.selected : "transparent"
                    Text { anchors.centerIn: parent; text: seg.modelData.label; color: row.value === seg.modelData.value ? row.theme.colors.text : row.theme.colors.textTertiary; font.family: row.theme.popup.font.family; font.pixelSize: 12 }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: row.picked(seg.modelData.value) }
                }
            }
        }
    }
}
