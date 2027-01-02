import QtQuick
import QtQuick.Layouts
import Yasb.Themes
import "../_optical" as Glass

// A line of a note: words, or something to tick
Item {
    id: line
    required property Theme theme
    property string text
    property bool item: false
    property bool ticked: false
    property bool heading: false
    property color ink: "#ffffff"
    property int size: 14
    // A line of a small card is cut instead of wrapped
    property bool single: false
    signal ticking
    implicitHeight: single ? 20 : item ? Math.max(32, words.implicitHeight + 12) : Math.max(18, words.implicitHeight + 4)
    activeFocusOnTab: item
    Accessible.ignored: !item
    Accessible.role: Accessible.CheckBox
    Accessible.checked: ticked
    Accessible.name: text
    Accessible.onPressAction: ticking()
    Keys.onSpacePressed: ticking()
    Rectangle { anchors.fill: parent; anchors.leftMargin: -4; radius: 8; visible: line.activeFocus; color: "transparent"; border.width: 2; border.color: Qt.alpha("#ffffff", 0.5) }
    Glass.Symbol {
        id: box
        visible: line.item
        anchors.verticalCenter: parent.verticalCenter
        text: line.ticked ? "\ue86c" : "\ue836"
        size: line.single ? 15 : 19
        color: line.ticked ? line.ink : line.theme.colors.textSecondary
    }
    Glass.PanelText {
        id: words
        theme: line.theme
        anchors { left: parent.left; right: parent.right; leftMargin: line.item ? box.size + 7 : 0; verticalCenter: parent.verticalCenter }
        text: line.text
        size: line.heading ? line.size + 1 : line.size
        rank: line.ticked ? 1 : 0
        font.weight: line.heading ? Font.DemiBold : Font.Normal
        font.strikeout: line.ticked
        wrapMode: line.single ? Text.NoWrap : Text.Wrap
        elide: line.single ? Text.ElideRight : Text.ElideNone
    }
    // The box and its words, so it is easy to hit
    MouseArea {
        enabled: line.item
        visible: line.item
        width: line.single ? line.width : 30 + words.contentWidth; height: line.height
        cursorShape: Qt.PointingHandCursor
        onClicked: line.ticking()
    }
}
