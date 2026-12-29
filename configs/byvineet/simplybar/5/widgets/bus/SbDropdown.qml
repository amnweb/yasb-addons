pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import Yasb.Themes

// Click to open a list of [{ value, label, hint, icon }]. The list unfolds from
// the button, upward when there is no room below.
Rectangle {
    id: drop

    required property Theme theme
    property var options: []
    property var value
    signal picked(var next)

    readonly property var current: options.find(o => o.value === value) ?? options[0] ?? ({})
    property bool upward: false

    implicitWidth: 240
    implicitHeight: 34
    radius: 10
    activeFocusOnTab: true
    color: area.containsMouse || menu.visible ? theme.colors.controlHover : theme.colors.control
    border.width: 1
    border.color: menu.visible || activeFocus ? theme.colors.accent : theme.colors.controlBorder
    Behavior on color { ColorAnimation { duration: ControlBus.motionHoverDuration } }
    Accessible.role: Accessible.ComboBox
    Accessible.name: current.label ?? ""

    function openMenu(): void {
        const win = drop.Window.window
        const below = win ? win.height - drop.mapToItem(null, 0, drop.height).y : 0
        upward = below < menu.implicitHeight + 16
        list.currentIndex = Math.max(0, options.findIndex(o => o.value === value))
        menu.open()
    }

    Keys.onReturnPressed: openMenu()
    Keys.onSpacePressed: openMenu()

    SbGlyph { x: 10; anchors.verticalCenter: parent.verticalCenter; theme: drop.theme; text: drop.current.icon ?? ""; color: drop.theme.colors.accent; font.pixelSize: 16 }
    Text {
        x: 34
        anchors.verticalCenter: parent.verticalCenter
        text: drop.current.label ?? ""
        color: drop.theme.colors.text
        font.family: drop.theme.popup.font.family
        font.pixelSize: 13
    }
    SbGlyph {
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        theme: drop.theme
        text: "expand_more"
        color: drop.theme.colors.textSecondary
        font.pixelSize: 18
        rotation: menu.visible ? 180 : 0
        Behavior on rotation { NumberAnimation { duration: ControlBus.motionSpatialDuration; easing.type: Easing.OutCubic } }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: drop.openMenu()
    }

    Popup {
        id: menu
        x: drop.width - width
        y: drop.upward ? -height - 6 : drop.height + 6
        width: 300
        implicitHeight: Math.min(392, list.contentHeight + 12)
        padding: 6
        margins: 8
        modal: true
        dim: false
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        transformOrigin: drop.upward ? Popup.BottomRight : Popup.TopRight

        enter: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: ControlBus.motionFadeDuration; easing.type: Easing.OutCubic }
            NumberAnimation { property: "scale"; from: 0.9; to: 1; duration: ControlBus.motionSpatialDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: ControlBus.motionSpatialCurve }
        }
        exit: Transition {
            NumberAnimation { property: "opacity"; to: 0; duration: Math.round(ControlBus.motionFadeDuration * ControlBus.motionExitScale) }
            NumberAnimation { property: "scale"; to: 0.95; duration: Math.round(ControlBus.motionFadeDuration * ControlBus.motionExitScale); easing.type: Easing.InCubic }
        }

        background: Rectangle {
            radius: 14
            color: Qt.tint(drop.theme.colors.background, drop.theme.colors.card)
            border.width: 1
            border.color: drop.theme.colors.border
        }

        contentItem: ListView {
            id: list
            clip: true
            model: drop.options
            keyNavigationEnabled: true
            focus: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
            Keys.onReturnPressed: {
                drop.picked(drop.options[currentIndex].value)
                menu.close()
            }

            delegate: Rectangle {
                id: option
                required property var modelData
                required property int index
                readonly property bool chosen: modelData.value === drop.value

                width: ListView.view.width
                height: 46
                radius: 9
                color: chosen ? drop.theme.colors.selected : ListView.isCurrentItem ? drop.theme.colors.hover : "transparent"

                SbGlyph { x: 12; anchors.verticalCenter: parent.verticalCenter; theme: drop.theme; text: option.modelData.icon; font.pixelSize: 18; color: option.chosen ? drop.theme.colors.accent : drop.theme.colors.textSecondary }
                Column {
                    x: 42
                    anchors.verticalCenter: parent.verticalCenter
                    Text { text: option.modelData.label; color: drop.theme.colors.text; font.family: drop.theme.popup.font.family; font.pixelSize: 13 }
                    Text { text: option.modelData.hint; color: drop.theme.colors.textTertiary; font.family: drop.theme.popup.font.family; font.pixelSize: 11 }
                }
                SbGlyph { visible: option.chosen; anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; theme: drop.theme; text: "check"; color: drop.theme.colors.accent; font.pixelSize: 16 }
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: list.currentIndex = option.index
                    onClicked: {
                        drop.picked(option.modelData.value)
                        menu.close()
                    }
                }
            }
        }
    }
}
