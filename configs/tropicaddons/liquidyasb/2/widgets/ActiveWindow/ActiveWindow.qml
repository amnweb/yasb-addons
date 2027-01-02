import QtQuick
import QtQuick.Layouts
import Yasb.Widgets
import "../_optical" as Glass
import "../_optical/LiquidStrings.js" as Strings

// The window in front: its app's name, its whole title or only its icon, chosen with a right click
ActiveWindow {
    id: front
    readonly property bool reducedMotion: bar?.reducedMotion === true || Qt.styleHints.accessibility?.motionPreference === 1
    readonly property string shows: bar.prefs?.windowLabel ?? "app"
    settings {
        label: shows === "title" ? "{win[title]}" : shows === "app" ? "{win[app_name]}" : ""
        // A click changes nothing, so a title that was hidden does not come up by accident
        alternateLabel: settings.label
        maxLength: 38
        iconSize: 16
        textColor: theme.colors.textSecondary
    }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.RightButton
        onClicked: menu.toggle()
    }
    Component.onDestruction: menu.hide()

    Glass.GlassPanel {
        id: menu
        owner: front
        title: Strings.tr("Active window")
        width: 240
        margin: 8
        spacing: 1
        Repeater {
            model: [["app", Strings.tr("App name")], ["title", Strings.tr("Whole title")], ["icon", Strings.tr("Icon only")]]
            Glass.GlassAction {
                id: choice
                required property var modelData
                readonly property bool on: front.shows === modelData[0]
                Layout.fillWidth: true
                implicitHeight: 34
                systemReducedMotion: front.reducedMotion
                quiet: true
                opticalCornerRadius: 11
                text: modelData[1]
                Accessible.role: Accessible.RadioButton
                Accessible.checked: on
                onClicked: { front.bar.setPref("windowLabel", modelData[0]); menu.close() }
                contentItem: Item {
                    Glass.PanelText { anchors { left: parent.left; leftMargin: 4; verticalCenter: parent.verticalCenter } theme: front.theme; text: choice.text }
                    Glass.Symbol { anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter } visible: choice.on; text: "\ue5ca"; size: 17; color: front.theme.colors.text }
                }
            }
        }
        Glass.GlassAction {
            Layout.fillWidth: true
            implicitHeight: 34
            systemReducedMotion: front.reducedMotion
            quiet: true
            text: Strings.tr("Remove from bar")
            onClicked: { menu.hide(); front.bar.hideWidget("ActiveWindow") }
        }
    }
}
