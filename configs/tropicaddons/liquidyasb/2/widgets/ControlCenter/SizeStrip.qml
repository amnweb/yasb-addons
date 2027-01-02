pragma ComponentBehavior: Bound

import QtQuick
import Yasb.Themes
import "../_optical" as Glass
import "../_optical/LiquidStrings.js" as Strings
import "Controls.js" as Controls

// The sizes of the chosen control, each drawn as the cells it takes. Without one it says what can be done.
Item {
    id: strip
    required property Theme theme
    // The chosen control, or null
    property ControlSource source: null
    property string size
    signal picked(string size)
    implicitHeight: 40
    Glass.PanelText {
        anchors.fill: parent
        theme: strip.theme
        visible: strip.source === null
        text: Strings.tr("Drag to move. Tap one to change its size.")
        rank: 1
        size: 11
        wrapMode: Text.WordWrap
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
    Row {
        id: choices
        anchors.centerIn: parent
        visible: strip.source !== null
        spacing: 4
        Repeater {
            model: strip.source ? Controls.sizesOf(strip.source.name) : []
            MouseArea {
                id: choice
                required property string modelData
                readonly property var cells: Controls.cells(modelData)
                readonly property bool on: modelData === strip.size
                width: Math.min(44, (strip.width+choices.spacing)/Math.max(1, Controls.sizesOf(strip.source?.name ?? "").length) - choices.spacing); height: 40
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                activeFocusOnTab: true
                Accessible.role: Accessible.RadioButton
                Accessible.checked: on
                Accessible.name: Strings.tr("%1 wide, %2 high").arg(cells.w).arg(cells.h)
                Accessible.onPressAction: strip.picked(modelData)
                Keys.onSpacePressed: strip.picked(modelData)
                Keys.onReturnPressed: strip.picked(modelData)
                onClicked: strip.picked(modelData)
                Rectangle {
                    anchors.fill: parent
                    radius: 12
                    color: Qt.alpha("#ffffff", choice.on ? 0.17 : choice.pressed ? 0.12 : choice.containsMouse ? 0.08 : 0)
                    border.width: choice.activeFocus ? 2 : choice.on ? 1 : 0
                    border.color: Qt.alpha("#ffffff", choice.activeFocus ? 0.6 : 0.3)
                }
                Rectangle {
                    anchors.centerIn: parent
                    width: choice.cells.w*6-1; height: choice.cells.h*6-1
                    radius: Math.min(3, height/2)
                    color: Qt.alpha(strip.theme.colors.text, choice.on ? 1 : 0.55)
                }
            }
        }
    }
}
