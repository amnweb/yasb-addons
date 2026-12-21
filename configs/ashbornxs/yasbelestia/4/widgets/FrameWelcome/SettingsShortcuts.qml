pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

// The guide's Shortcuts settings: click one, then press the new keys; Backspace turns it off, Escape
// leaves it
ColumnLayout {
    id: shortcutsSection

    // The guide (FrameWelcome): its colours, checks and functions
    required property var guide

    component Setting: SettingCard {
        guide: shortcutsSection.guide
    }
    component Label: GuideText {
        guide: shortcutsSection.guide
    }
    component Pill: GuidePill {
        guide: shortcutsSection.guide
    }

    spacing: 8

    Repeater {
        model: shortcutsSection.guide.shortcuts

        delegate: Setting {
            id: shortcut

            required property var modelData

            title: modelData.name
            description: modelData.detail
            value: ThemeSettings[modelData.key]

            // The keys, as a field that records the next ones pressed
            Rectangle {
                id: recorder

                property string problem: ""

                Layout.fillWidth: true
                implicitHeight: 34
                radius: height / 2
                color: activeFocus ? Qt.alpha(shortcutsSection.guide.accentColor, 0.16)
                    : recorderHover.hovered ? Qt.alpha(shortcutsSection.guide.textColor, 0.1) : shortcutsSection.guide.fieldColor
                border.width: activeFocus ? 1 : 0
                border.color: shortcutsSection.guide.accentColor
                activeFocusOnTab: true
                Accessible.role: Accessible.Button
                Accessible.name: qsTr("%1 shortcut: %2").arg(shortcut.modelData.name)
                    .arg(shortcutsSection.guide.keyText(shortcut.value))

                onActiveFocusChanged: problem = ""

                Keys.onPressed: event => {
                    event.accepted = true
                    if (event.key === Qt.Key_Escape) {
                        recorder.focus = false
                        return
                    }
                    if (event.key === Qt.Key_Backspace && event.modifiers === Qt.NoModifier) {
                        ThemeSettings.set(shortcut.modelData.key, "")
                        recorder.focus = false
                        return
                    }
                    // Waits for the key that comes with the modifiers
                    if ([Qt.Key_Alt, Qt.Key_Control, Qt.Key_Shift, Qt.Key_Meta, Qt.Key_AltGr].includes(event.key))
                        return
                    const name = shortcutsSection.guide.keyName(event)
                    const modifiers = [[Qt.MetaModifier, "win"], [Qt.ControlModifier, "ctrl"],
                        [Qt.AltModifier, "alt"], [Qt.ShiftModifier, "shift"]]
                        .filter(pair => event.modifiers & pair[0]).map(pair => pair[1])
                    if (name === "") {
                        recorder.problem = qsTr("YASB can't use that key")
                        return
                    }
                    // A key alone would stop working everywhere else, except F keys
                    if (modifiers.length === 0 && !/^f\d+$/.test(name)) {
                        recorder.problem = qsTr("Hold Alt, Ctrl, Shift or Win with it")
                        return
                    }
                    const keys = [...modifiers, name].join("+")
                    const taken = shortcutsSection.guide.shortcuts.find(other => other.key !== shortcut.modelData.key
                        && ThemeSettings[other.key] === keys)
                    if (taken) {
                        recorder.problem = qsTr("Already the %1's").arg(taken.name.toLowerCase())
                        return
                    }
                    ThemeSettings.set(shortcut.modelData.key, keys)
                    recorder.focus = false
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    spacing: 8

                    Text {
                        text: "keyboard"
                        color: shortcutsSection.guide.secondaryColor
                        font.family: shortcutsSection.guide.iconFamily
                        font.pixelSize: 16
                    }
                    Label {
                        Layout.fillWidth: true
                        text: recorder.problem !== "" ? recorder.problem
                            : recorder.activeFocus ? qsTr("Press the keys… Backspace turns it off, Escape leaves it")
                            : shortcutsSection.guide.keyText(shortcut.value)
                        color: recorder.problem !== "" ? shortcutsSection.guide.theme.colors.critical
                            : recorder.activeFocus ? shortcutsSection.guide.secondaryColor : shortcutsSection.guide.textColor
                        font.pixelSize: 12
                        font.weight: recorder.activeFocus ? 400 : 600
                        elide: Text.ElideRight
                    }
                }
                HoverHandler {
                    id: recorderHover

                    cursorShape: Qt.PointingHandCursor
                }
                TapHandler {
                    onTapped: recorder.forceActiveFocus()
                }
            }
        }
    }

    // Back to the theme's own shortcuts
    Pill {
        Layout.topMargin: 4
        glyph: "restart_alt"
        label: qsTr("Restore the defaults")
        enabled: shortcutsSection.guide.shortcuts.some(item => ThemeSettings[item.key] !== ThemeSettings.hotkeyDefaults[item.key])
        onClicked: {
            for (const item of shortcutsSection.guide.shortcuts)
                ThemeSettings.set(item.key, ThemeSettings.hotkeyDefaults[item.key])
        }
    }

    Label {
        Layout.fillWidth: true
        Layout.topMargin: 4
        text: qsTr("A shortcut another app already uses doesn't work: YASB's log says which. While a shortcut works, pressing it here runs it instead of recording it.")
        wrapMode: Text.WordWrap
        color: shortcutsSection.guide.secondaryColor
        font.pixelSize: 11
    }
}
