import QtQuick
import QtQuick.Layouts

// Wraps a control so it can be dragged in arrange mode. With `header`, only a title
// strip is the drag area, so the items inside stay draggable on their own.
Item {
    id: box

    required property string group
    required property string itemId
    property bool horizontal: false
    property bool header: false
    property string title: ""
    property color accent: "#7aa2f7"
    property color textColor: "white"
    property bool hideable: false
    // An extra link in the title strip
    property string actionText: ""
    signal action
    readonly property bool hiddenByUser: hideable && ControlBus.controlCenterHiddenSections.indexOf(itemId) !== -1
    default property alias content: inner.data

    objectName: "arr:" + group + ":" + itemId
    implicitWidth: column.implicitWidth
    implicitHeight: column.implicitHeight

    ColumnLayout {
        id: column
        width: box.width
        spacing: 6

        Item {
            id: strip
            visible: box.header && ControlBus.arrangeMode
            Layout.fillWidth: true
            Layout.preferredHeight: 26
        }

        ColumnLayout {
            id: inner
            visible: !box.hiddenByUser
            Layout.fillWidth: true
            spacing: 6
        }
    }

    SbDragHandle {
        target: box
        group: box.group
        itemId: box.itemId
        horizontal: box.horizontal
        accent: box.accent
        width: box.width
        height: box.header ? strip.height : box.height

        Text {
            visible: box.title !== ""
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: "drag_indicator"
            font.family: "Material Symbols Rounded"
            font.pixelSize: 14
            color: box.textColor
        }

        Text {
            visible: box.title !== ""
            anchors.left: parent.left
            anchors.leftMargin: 28
            anchors.verticalCenter: parent.verticalCenter
            text: box.title + (box.hiddenByUser ? " (hidden)" : "")
            color: box.textColor
            font.pixelSize: 11
        }

        Text {
            visible: box.actionText !== ""
            anchors.right: parent.right
            anchors.rightMargin: 52
            anchors.verticalCenter: parent.verticalCenter
            text: box.actionText
            color: box.accent
            font.pixelSize: 11

            MouseArea {
                anchors.fill: parent
                anchors.margins: -6
                onClicked: box.action()
            }
        }

        Text {
            visible: box.hideable
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: box.hiddenByUser ? qsTr("Show") : qsTr("Hide")
            color: box.accent
            font.pixelSize: 11

            MouseArea {
                anchors.fill: parent
                anchors.margins: -6
                onClicked: ControlBus.toggleSection(box.itemId)
            }
        }
    }
}
