pragma ComponentBehavior: Bound

// Orrery desktops: Windows' virtual desktops as a trail of dots. The one in view stretches into a pill of the accent
// colour; desktops with windows open are brighter than empty ones. Click a dot to go there, scroll to step through
// them, middle-click anywhere on the trail to add a desktop.
import QtQuick
import QtQuick.Controls
import Yasb
import Yasb.Bar
import Yasb.Themes

Item {
    id: root

    component Settings: QtObject {
        required property Theme theme

        // The size of a dot, and the length of the pill of the desktop in view
        property int dotSize: 8
        property int activeLength: 24
        property int spacing: 9
        // Milliseconds the pill takes to move
        property int duration: 260
        // Scrolling over the trail steps through the desktops
        property bool scrollToSwitch: true
        // Middle-click adds a desktop
        property bool middleClickCreates: true
        property bool tooltip: true
        property color activeColor: theme.colors.accent
        property color populatedColor: theme.colors.textSecondary
        property color emptyColor: theme.colors.textDisabled
        property color hoverColor: theme.colors.text
        property real popupGap: theme.popup.gap
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: root.theme
    }
    readonly property bool vertical: bar.vertical

    implicitWidth: vertical ? settings.activeLength : trail.implicitWidth + 8
    implicitHeight: vertical ? trail.implicitHeight + 8 : settings.activeLength
    Accessible.role: Accessible.PageTabList
    Accessible.name: qsTr("Desktop %1 of %2").arg(desktops.current).arg(desktops.desktops.length)

    VirtualDesktops {
        id: desktops
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.MiddleButton
        onClicked: {
            if (root.settings.middleClickCreates)
                desktops.create()
        }
        onWheel: wheel => {
            if (root.settings.scrollToSwitch && wheel.angleDelta.y !== 0)
                desktops.step(wheel.angleDelta.y > 0 ? -1 : 1)
        }
    }

    Grid {
        id: trail

        anchors.centerIn: parent
        columns: root.vertical ? 1 : Math.max(1, desktops.desktops.length)
        spacing: root.settings.spacing

        Repeater {
            model: desktops.desktops

            delegate: Item {
                id: dot

                required property var modelData
                readonly property bool active: modelData.number === desktops.current
                readonly property real length: active ? root.settings.activeLength : root.settings.dotSize

                width: root.vertical ? root.settings.dotSize : length
                height: root.vertical ? length : root.settings.dotSize
                Accessible.role: Accessible.PageTab
                Accessible.name: dot.modelData.name || qsTr("Desktop %1").arg(dot.modelData.number)
                Accessible.onPressAction: desktops.switchTo(dot.modelData.number)

                Behavior on width {
                    NumberAnimation { duration: root.settings.duration; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
                }
                Behavior on height {
                    NumberAnimation { duration: root.settings.duration; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
                }

                Rectangle {
                    anchors.fill: parent
                    radius: root.settings.dotSize / 2
                    color: dot.active ? root.settings.activeColor
                        : area.containsMouse ? root.settings.hoverColor
                        : dot.modelData.populated ? root.settings.populatedColor : root.settings.emptyColor

                    Behavior on color {
                        ColorAnimation { duration: 160 }
                    }
                }

                MouseArea {
                    id: area

                    // A larger target than the dot itself
                    anchors.fill: parent
                    anchors.margins: -Math.ceil(root.settings.spacing / 2)
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: desktops.switchTo(dot.modelData.number)
                }

                ToolTip {
                    popupType: Popup.Window
                    visible: root.settings.tooltip && area.containsMouse
                    delay: 400
                    text: dot.modelData.name || qsTr("Desktop %1").arg(dot.modelData.number)
                    x: root.bar.edge === "left" ? dot.width + root.settings.popupGap + 16
                        : root.bar.edge === "right" ? -implicitWidth - root.settings.popupGap - 16
                        : (dot.width - implicitWidth) / 2
                    y: root.vertical ? (dot.height - implicitHeight) / 2
                        : root.bar.edge === "bottom" ? -implicitHeight - root.settings.popupGap - 16
                        : dot.height + root.settings.popupGap + 16
                }
            }
        }
    }
}
