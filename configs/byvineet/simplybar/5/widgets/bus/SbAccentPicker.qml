pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb.Themes

// Accent color chooser: Auto, a hex field, and an inline hue / shade picker.
// `value` is "" for Auto or "#RRGGBB"; `picked` reports the user's choice.
ColumnLayout {
    id: picker

    required property Theme theme
    property string value: ""
    signal picked(string hex)

    property bool expanded: false
    property bool invalid: false
    property real hue: 0
    property real sat: 0.6
    property real val: 0.9
    // Lets the picker keep its hue when its own choice comes back as gray or black
    property string lastPicked: ""

    Layout.fillWidth: true
    spacing: 8

    function normalized(text: string): string {
        let digits = text.trim().replace(/^#/, "")
        if (/^[0-9A-Fa-f]{3}$/.test(digits))
            digits = digits.split("").map(d => d + d).join("")
        return /^[0-9A-Fa-f]{6}$/.test(digits) ? "#" + digits.toUpperCase() : ""
    }

    function load(): void {
        const shown = value !== "" ? Qt.color(value) : theme.colors.accent
        if (shown.hsvHue >= 0)
            hue = shown.hsvHue
        sat = shown.hsvSaturation
        val = shown.hsvValue
    }

    function choose(hex: string): void {
        invalid = false
        lastPicked = hex
        picked(hex)
    }

    function chooseShade(h: real, s: real, v: real): void {
        hue = Math.max(0, Math.min(0.999, h))
        sat = Math.max(0, Math.min(1, s))
        val = Math.max(0, Math.min(1, v))
        choose(String(Qt.hsva(hue, sat, val, 1)).toUpperCase())
    }

    function applyText(): void {
        if (hexInput.text.trim() === "")
            return
        const hex = normalized(hexInput.text)
        if (hex === "") {
            invalid = true
            return
        }
        choose(hex)
        load()
        hexInput.text = hex
    }

    onValueChanged: {
        // Deferred: on Auto the theme accent is updated just after the value
        if (value === "" || value !== lastPicked)
            Qt.callLater(load)
        lastPicked = value
        // Leaves a code alone while it matches, so typing is not rewritten
        if (value !== normalized(hexInput.text)) {
            hexInput.text = value
            invalid = false
        }
    }
    Component.onCompleted: {
        load()
        hexInput.text = value
    }

    component Chip: Rectangle {
        id: chip
        property string text
        property bool active: false
        signal clicked()

        implicitWidth: chipLabel.implicitWidth + 28
        implicitHeight: 32
        radius: 9
        color: active ? picker.theme.colors.selected : chipArea.containsMouse ? picker.theme.colors.controlHover : picker.theme.colors.control
        border.width: active || activeFocus ? 2 : 1
        border.color: active || activeFocus ? picker.theme.colors.accent : picker.theme.colors.controlBorder
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: text
        Accessible.onPressAction: chip.clicked()
        Keys.onReturnPressed: chip.clicked()
        Keys.onSpacePressed: chip.clicked()

        Text {
            id: chipLabel
            anchors.centerIn: parent
            text: chip.text
            color: picker.theme.colors.text
            font.family: picker.theme.popup.font.family
            font.pixelSize: 12
        }
        MouseArea {
            id: chipArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: chip.clicked()
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Chip {
            text: qsTr("Auto")
            active: picker.value === ""
            onClicked: picker.choose("")
        }

        Rectangle {
            implicitWidth: 32
            implicitHeight: 32
            radius: 16
            color: picker.value !== "" ? picker.value : picker.theme.colors.accent
            border.width: 1
            border.color: picker.theme.colors.border
        }

        TextField {
            id: hexInput
            implicitWidth: 110
            implicitHeight: 32
            maximumLength: 7
            placeholderText: "#RRGGBB"
            placeholderTextColor: picker.theme.colors.textTertiary
            color: picker.theme.colors.text
            font.family: picker.theme.popup.font.family
            font.pixelSize: 12
            Accessible.name: qsTr("Accent hex code")
            background: Rectangle {
                radius: 9
                color: picker.theme.colors.control
                border.width: 1
                border.color: picker.invalid ? picker.theme.colors.critical
                    : hexInput.activeFocus ? picker.theme.colors.accent : picker.theme.colors.controlBorder
            }
            // A complete code applies as you type; short codes apply on Enter
            onTextEdited: {
                picker.invalid = false
                if (/^#?[0-9A-Fa-f]{6}$/.test(text.trim())) {
                    picker.choose(picker.normalized(text))
                    picker.load()
                }
            }
            onEditingFinished: picker.applyText()
        }

        Chip {
            text: picker.expanded ? qsTr("Close picker") : qsTr("Pick color")
            onClicked: {
                if (!picker.expanded)
                    picker.load()
                picker.expanded = !picker.expanded
            }
        }

        Item { Layout.fillWidth: true }
    }

    Text {
        visible: picker.invalid
        text: qsTr("Enter a hex code such as #3B82F6.")
        color: picker.theme.colors.critical
        font.family: picker.theme.popup.font.family
        font.pixelSize: 11
    }

    // Saturation left to right, brightness bottom to top
    Rectangle {
        id: shades
        visible: picker.expanded
        Layout.fillWidth: true
        implicitHeight: 120
        color: Qt.hsva(picker.hue, 1, 1, 1)
        activeFocusOnTab: true
        Accessible.role: Accessible.Slider
        Accessible.name: qsTr("Shade. Arrow keys adjust it.")
        Keys.onLeftPressed: picker.chooseShade(picker.hue, picker.sat - 0.05, picker.val)
        Keys.onRightPressed: picker.chooseShade(picker.hue, picker.sat + 0.05, picker.val)
        Keys.onUpPressed: picker.chooseShade(picker.hue, picker.sat, picker.val + 0.05)
        Keys.onDownPressed: picker.chooseShade(picker.hue, picker.sat, picker.val - 0.05)

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "#FFFFFFFF" }
                GradientStop { position: 1; color: "#00FFFFFF" }
            }
        }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: "#00000000" }
                GradientStop { position: 1; color: "#FF000000" }
            }
        }
        Rectangle {
            x: picker.sat * shades.width - width / 2
            y: (1 - picker.val) * shades.height - height / 2
            width: 14
            height: 14
            radius: 7
            color: "transparent"
            border.width: 2
            border.color: picker.val > 0.6 && picker.sat < 0.5 ? "#000000" : "#FFFFFF"
        }
        MouseArea {
            anchors.fill: parent
            preventStealing: true
            cursorShape: Qt.CrossCursor
            function follow(mouse: var): void {
                picker.chooseShade(picker.hue, mouse.x / width, 1 - mouse.y / height)
            }
            onPressed: mouse => { shades.forceActiveFocus(); follow(mouse) }
            onPositionChanged: mouse => { if (pressed) follow(mouse) }
        }
    }

    Rectangle {
        id: hueBar
        visible: picker.expanded
        Layout.fillWidth: true
        Layout.topMargin: 2
        implicitHeight: 14
        radius: 7
        activeFocusOnTab: true
        Accessible.role: Accessible.Slider
        Accessible.name: qsTr("Hue. Arrow keys adjust it.")
        Keys.onLeftPressed: picker.chooseShade(picker.hue - 0.02, picker.sat, picker.val)
        Keys.onRightPressed: picker.chooseShade(picker.hue + 0.02, picker.sat, picker.val)
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.000; color: "#FF0000" }
            GradientStop { position: 0.167; color: "#FFFF00" }
            GradientStop { position: 0.333; color: "#00FF00" }
            GradientStop { position: 0.500; color: "#00FFFF" }
            GradientStop { position: 0.667; color: "#0000FF" }
            GradientStop { position: 0.833; color: "#FF00FF" }
            GradientStop { position: 1.000; color: "#FF0000" }
        }

        Rectangle {
            x: picker.hue * (hueBar.width - width)
            anchors.verticalCenter: parent.verticalCenter
            width: 8
            height: 20
            radius: 4
            color: "#FFFFFF"
            border.width: 1
            border.color: "#000000"
        }
        MouseArea {
            anchors.fill: parent
            anchors.margins: -4
            preventStealing: true
            cursorShape: Qt.PointingHandCursor
            function follow(mouse: var): void {
                picker.chooseShade((mouse.x - 4) / hueBar.width, picker.sat, picker.val)
            }
            onPressed: mouse => { hueBar.forceActiveFocus(); follow(mouse) }
            onPositionChanged: mouse => { if (pressed) follow(mouse) }
        }
    }
}
