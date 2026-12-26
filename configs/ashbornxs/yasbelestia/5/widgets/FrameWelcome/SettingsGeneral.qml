pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// The guide's General settings; screens and updates change config.yaml, and YASB reloads it and the
// guide comes back here
ColumnLayout {
    id: general

    // The guide (FrameWelcome): its colours, checks and functions
    required property var guide

    component Setting: SettingCard {
        guide: general.guide
    }

    spacing: 8

    Setting {
        title: qsTr("Screens")
        description: qsTr("Where the frame is drawn.")
        value: general.guide.allScreens ? "all" : "primary"
        options: [{ id: "primary", name: qsTr("Main screen") }, { id: "all", name: qsTr("Every screen") }]
        onPicked: id => general.guide.editConfig(/(screens:\s*\n\s*- )(?:"\*"|primary)/g,
            "$1" + (id === "all" ? "\"*\"" : "primary"))
    }
    Setting {
        title: qsTr("Notification pop-ups")
        description: qsTr("How long new notifications stay on the right edge. Off leaves them to Windows' own banners.")
        key: "toastTimeout"
        options: [{ id: 0, name: qsTr("Off") }, { id: 4000, name: qsTr("Short") }, { id: 6000, name: qsTr("Normal") }, { id: 10000, name: qsTr("Long") }]
    }
    Setting {
        title: qsTr("Logitech devices")
        description: qsTr("What the bar shows for Logitech mice, keyboards and headsets. Percent shows the lowest battery.")
        key: "logitechDisplay"
        options: [{ id: "icon", name: qsTr("Icon") }, { id: "percent", name: qsTr("Battery %") }]
    }
    // OBS is driven through its WebSocket server, which has to be turned on in OBS
    Setting {
        title: qsTr("Screen recorder")
        description: ThemeSettings.recorder === "obs"
            ? qsTr("Turn on OBS's WebSocket server in Tools > WebSocket Server Settings, and give its password here when authentication is on.")
            : qsTr("What the utilities panel's record button uses.")
        key: "recorder"
        options: [{ id: "nvidia", name: qsTr("NVIDIA · Alt+F9") }, { id: "obs", name: "OBS Studio" }]

        TextField {
            Layout.fillWidth: true
            // Fluent reads these from a style config that isn't there once the background is replaced
            leftPadding: 14
            rightPadding: 14
            topPadding: 6
            bottomPadding: 6
            topInset: 0
            bottomInset: 0
            leftInset: 0
            rightInset: 0
            visible: ThemeSettings.recorder === "obs"
            text: ThemeSettings.obsPassword
            echoMode: TextInput.Password
            placeholderText: qsTr("WebSocket password, empty without one")
            placeholderTextColor: general.guide.secondaryColor
            color: general.guide.textColor
            font.family: general.guide.fontFamily
            font.pixelSize: 12
            background: Rectangle {
                radius: height / 2
                color: general.guide.fieldColor
            }
            onEditingFinished: ThemeSettings.set("obsPassword", text)
        }
    }
    Setting {
        title: qsTr("Check for YASB updates")
        description: qsTr("YASB tells you when a new version of itself is out. The theme's own updates show in the utilities panel.")
        value: general.guide.updateCheck
        onPicked: id => general.guide.editConfig(/^update_check:\s*(true|false)/m, "update_check: " + id)
    }
}
