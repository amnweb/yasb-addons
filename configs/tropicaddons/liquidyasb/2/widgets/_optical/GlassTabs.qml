import QtQuick
import Yasb.Themes

// Two or more pages to choose from, in one piece of glass. The light under the chosen one glides to the next.
Rectangle {
    id: tabs
    required property Theme theme
    property var names: []
    property int current: 0
    property bool reducedMotion: false
    signal chosen(int index)
    readonly property real part: (width - 6) / Math.max(1, names.length)
    implicitHeight: 34
    radius: height / 2
    color: Qt.alpha("#ffffff", 0.055)
    border.width: 1
    border.color: Qt.alpha("#ffffff", 0.08)
    Accessible.role: Accessible.PageTabList
    Rectangle {
        x: tabGlide.value; y: 3
        width: tabs.part; height: parent.height - 6
        radius: height / 2
        color: Qt.alpha("#ffffff", 0.13)
        border.width: 1
        border.color: Qt.alpha("#ffffff", 0.14)
        Glide { id: tabGlide; goal: 3 + tabs.part * tabs.current; on: !tabs.reducedMotion; duration: 240; curve: Easing.OutCubic }
    }
    Row {
        x: 3; y: 3
        Repeater {
            model: tabs.names
            GlassAction {
                required property string modelData
                required property int index
                width: tabs.part; height: tabs.height - 6
                quiet: true
                leftPadding: 4; rightPadding: 4
                opticalKind: "tab"
                systemReducedMotion: tabs.reducedMotion
                text: modelData
                font.family: tabs.theme.popup.font.family
                font.pixelSize: 12
                font.weight: tabs.current === index ? Font.DemiBold : Font.Normal
                textColor: tabs.current === index ? tabs.theme.colors.text : tabs.theme.colors.textSecondary
                Accessible.role: Accessible.PageTab
                onClicked: tabs.chosen(index)
            }
        }
    }
}
