pragma ComponentBehavior: Bound

// The program in front as a powerline segment: its icon and its name, such as "Firefox". The window's full title shows
// on hover. With no window it shows ~, the shell's home. A click switches to the program's name and process id.
import QtQuick
import QtQuick.Controls
import Yasb
import Yasb.Bar
import Yasb.Themes
import "../PlKit"

Item {
    id: root

    component Settings: QtObject {
        required property Theme theme

        // The segment's place in the scheme's colours, from the bar's outer ends inwards
        property int tone: 2
        property color fill: Powerline.fill(tone)
        property color ink: Powerline.ink(tone)
        // The widest the name gets, in pixels; a longer one is cut
        property int maxWidth: 200
        property bool showIcon: true
        property int iconSize: 16
        // Shown when no window is in front
        property string noWindowLabel: "~"
        // What a click shows instead
        property string alternateLabel: "{win[process][name]} \u00b7 {win[process][pid]}"
        // Ignored windows: the previous one stays shown
        property list<string> ignoreProcesses: []
        property list<string> ignoreClasses: []
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: root.theme
    }

    // The program's name, or the window's title for a window whose program has none
    readonly property string text: {
        if (!tracker.hasWindow)
            return settings.noWindowLabel
        if (tracker.showAlternate)
            return tracker.text
        return (tracker.window.app_name ?? "") || (tracker.window.title ?? "").trim() || settings.noWindowLabel
    }

    implicitWidth: segment.implicitWidth
    implicitHeight: segment.implicitHeight

    ActiveWindowTracker {
        id: tracker

        screenName: root.bar.screenName
        alternateLabel: root.settings.alternateLabel
        ignoreProcesses: root.settings.ignoreProcesses
        ignoreClasses: root.settings.ignoreClasses
    }

    Segment {
        id: segment

        anchors.fill: parent
        home: Qt.resolvedUrl(".")
        fill: root.settings.fill
        ink: root.settings.ink
        acceptedButtons: Qt.LeftButton
        toolTip: tracker.hasWindow ? (tracker.window.title ?? "") : ""
        onClicked: tracker.toggleLabel()

        Image {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.settings.showIcon && tracker.hasWindow && tracker.icon !== ""
            source: tracker.icon
            width: root.settings.iconSize
            height: root.settings.iconSize
            sourceSize: Qt.size(root.settings.iconSize * 2, root.settings.iconSize * 2)
            smooth: true
            mipmap: true
        }

        Label {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, root.settings.maxWidth)
            text: root.text
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: segment.shownInk
        }
    }
}
