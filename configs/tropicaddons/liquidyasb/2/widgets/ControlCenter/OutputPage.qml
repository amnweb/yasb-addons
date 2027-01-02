pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb.Themes
import "../_optical" as Glass
import "../_optical/LiquidStrings.js" as Strings

// The devices that can play the sound
ColumnLayout {
    id: page
    required property Theme theme
    required property var devices
    property bool systemReducedMotion: false
    signal chosen(string id)
    signal back
    signal openSettings
    spacing: 8
    component Action: Glass.GlassAction {
        systemReducedMotion: page.systemReducedMotion
        textColor: page.theme.colors.text
        offTextColor: page.theme.colors.textTertiary
        font.family: page.theme.popup.font.family
        font.pixelSize: 12
        opticalKind: "center-action"
        focusPolicy: Qt.StrongFocus
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Action {
            Layout.preferredWidth: 36; Layout.preferredHeight: 36
            padding: 0; leftPadding: 0; rightPadding: 0; topPadding: 0; bottomPadding: 0
            opticalCornerRadius: 18
            contentItem: Glass.Symbol { text: "\ue5c4"; color: page.theme.colors.text }
            Accessible.name: Strings.tr("Back")
            onClicked: page.back()
        }
        Label { Layout.fillWidth: true; Layout.preferredHeight: 36; verticalAlignment: Text.AlignVCenter; text: Strings.tr("Audio output"); font.pixelSize: 16; font.weight: Font.DemiBold; color: page.theme.colors.text }
    }
    Label {
        Layout.fillWidth: true
        visible: page.devices.length === 0
        text: Strings.tr("No audio device")
        color: page.theme.colors.textSecondary
        horizontalAlignment: Text.AlignHCenter
        topPadding: 16; bottomPadding: 16
    }
    Repeater {
        model: page.devices
        Button {
            id: row
            required property var modelData
            property real opticalCornerRadius: 14
            readonly property bool current: modelData.current === true
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.preferredHeight: 40
            padding: 0; leftPadding: 12; rightPadding: 12; topPadding: 0; bottomPadding: 0
            hoverEnabled: true
            focusPolicy: Qt.StrongFocus
            Accessible.role: Accessible.RadioButton
            Accessible.checked: current
            Accessible.name: modelData.name
            onClicked: page.chosen(modelData.id)
            ToolTip.visible: hovered && words.truncated
            ToolTip.delay: 500
            ToolTip.text: modelData.name
            background: Rectangle {
                radius: 14
                color: Qt.alpha("#ffffff", (row.current ? 0.16 : 0.045) + (row.down ? 0.06 : 0))
                border.width: row.visualFocus ? 2 : 1
                border.color: Qt.alpha("#ffffff", row.visualFocus ? 0.53 : row.current ? 0.30 : 0.075)
            }
            contentItem: RowLayout {
                spacing: 8
                Glass.PanelText { id: words; Layout.fillWidth: true; Layout.minimumWidth: 0; theme: page.theme; text: row.modelData.name; size: 12; font.weight: row.current ? Font.DemiBold : Font.Normal }
                Glass.Symbol { visible: row.current; text: "\ue5ca"; size: 17; color: page.theme.colors.text }
            }
        }
    }
    Action { Layout.fillWidth: true; Layout.preferredHeight: 36; text: Strings.tr("Sound settings"); onClicked: page.openSettings() }
}
