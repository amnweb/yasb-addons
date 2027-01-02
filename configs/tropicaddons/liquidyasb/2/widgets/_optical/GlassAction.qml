import QtQuick
import Yasb
import QtQuick.Controls.Basic as Basic

// One surface owns fill, keyboard focus, press and the shape sampled by PopupLight.
Basic.Button {
    id: action
    property bool systemReducedMotion: false
    readonly property bool reducedMotion: systemReducedMotion || Qt.styleHints.accessibility?.motionPreference === 1 || Environment.value("LIQUIDYASB_REDUCED_MOTION") === "1"
    property bool opticalHover: true
    property string opticalKind: "popup-action"
    property real opticalCornerRadius: height / 2
    property bool primary: false
    property bool quiet: false
    property color textColor: palette.buttonText
    property color offTextColor: Qt.alpha(textColor, 0.45)
    property color selectedFill: Qt.alpha("#ffffff", 0.14)
    implicitHeight: 36
    implicitWidth: Math.max(30, contentItem.implicitWidth + leftPadding + rightPadding)
    leftInset: 0; rightInset: 0; topInset: 0; bottomInset: 0
    leftPadding: 9; rightPadding: 9; topPadding: 4; bottomPadding: 4
    hoverEnabled: true
    // Press deformation belongs to PopupLight, not the live content or hit area.
    background: Rectangle {
        radius: action.opticalCornerRadius
        color: action.down ? Qt.alpha("#ffffff",0.18) : action.checked ? action.selectedFill : Qt.alpha("#ffffff", !action.enabled ? (action.quiet ? 0 : 0.035) : action.primary ? 0.145 : action.quiet ? 0 : 0.065)
        border.width: action.visualFocus ? 2 : action.quiet ? 0 : 1
        border.color: Qt.alpha("#ffffff", action.visualFocus ? 0.53 : action.primary ? 0.19 : 0.115)
        Behavior on color { ColorAnimation { duration: action.reducedMotion ? 0 : 110 } }
    }
    contentItem: Text {
        text: action.text
        font: action.font
        textFormat: Text.PlainText
        color: action.enabled ? action.textColor : action.offTextColor
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
}
