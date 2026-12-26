pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

// A setting on its own card: its name and what it does, then its control. A setting whose value is true or false,
// and has no options, is a switch beside its name; otherwise a pill for each option, under it. With key, the value
// is ThemeSettings' and is saved there; without it, value and picked are the caller's. Anything inside the card
// goes under the control, such as a field it needs
Rectangle {
    id: setting

    // The guide (FrameWelcome): its colours
    required property var guide
    property string title
    property string description
    property string key
    property var options: []
    property var value: key !== "" ? ThemeSettings[key] : undefined
    // Any number of the options on at once, for a list setting
    property bool multiple: false
    readonly property bool isSwitch: options.length === 0 && typeof value === "boolean"
    default property alias extra: extraColumn.data
    signal picked(var id)

    component Label: GuideText {
        guide: setting.guide
    }
    component Pill: GuidePill {
        guide: setting.guide
    }

    function choose(id: var) {
        if (key !== "")
            ThemeSettings.set(key, id)
        picked(id)
    }

    Layout.fillWidth: true
    implicitHeight: settingBody.implicitHeight + 28
    radius: 14
    color: setting.guide.cardColor

    ColumnLayout {
        id: settingBody

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 14
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Label {
                    Layout.fillWidth: true
                    text: setting.title
                    font.weight: 600
                }
                Label {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: setting.description
                    color: setting.guide.secondaryColor
                    font.pixelSize: 11
                }
            }

            // On or off
            Rectangle {
                visible: setting.isSwitch
                implicitWidth: 42
                implicitHeight: 24
                radius: 12
                color: setting.value ? setting.guide.accentColor : Qt.alpha(setting.guide.textColor, switchHover.hovered ? 0.2 : 0.14)
                Accessible.role: Accessible.CheckBox
                Accessible.name: setting.title
                Accessible.checked: setting.value === true

                Behavior on color {
                    ColorAnimation { duration: 160 }
                }

                Rectangle {
                    width: 18
                    height: 18
                    radius: 9
                    anchors.verticalCenter: parent.verticalCenter
                    x: setting.value ? parent.width - width - 3 : 3
                    color: setting.value ? setting.guide.textOnAccentColor : setting.guide.textColor

                    Behavior on x {
                        NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                    }
                }
                HoverHandler {
                    id: switchHover
                    cursorShape: Qt.PointingHandCursor
                }
                TapHandler {
                    onTapped: setting.choose(!setting.value)
                }
            }
        }

        Flow {
            Layout.fillWidth: true
            visible: setting.options.length > 0
            spacing: 6

            Repeater {
                model: setting.options

                Pill {
                    required property var modelData

                    implicitHeight: 30
                    restColor: setting.guide.fieldColor
                    label: modelData.name
                    filled: setting.multiple ? setting.value.includes(modelData.id) : setting.value === modelData.id
                    onClicked: setting.choose(!setting.multiple ? modelData.id : filled
                        ? setting.value.filter(id => id !== modelData.id) : [...setting.value, modelData.id])
                }
            }
        }

        ColumnLayout {
            id: extraColumn

            Layout.fillWidth: true
            visible: children.length > 0
            spacing: 6
        }
    }
}
