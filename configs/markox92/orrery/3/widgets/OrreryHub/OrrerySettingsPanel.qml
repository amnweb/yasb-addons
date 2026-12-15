pragma ComponentBehavior: Bound

// Orrery's settings window, opened from the dashboard's gear or a right-click on the orrery.
// The colours, light or dark, the accent, opacity, corners and seam go to OrreryStore and show at once. The position
// rewrites the lines of config.yaml marked "# orrery-...", and YASB then reloads its bars.
import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common

BackdropPopup {
    id: panel

    required property BarBase bar
    property real reveal: 0
    // An error from the last change of position, or ""
    property string status: ""

    readonly property color textColor: theme.colors.text
    readonly property color secondaryColor: theme.colors.textSecondary
    readonly property color tertiaryColor: theme.colors.textTertiary
    readonly property color accentColor: theme.colors.accent
    readonly property color cardColor: theme.colors.card
    readonly property color cardBorderColor: theme.colors.cardBorder
    readonly property color hoverColor: theme.colors.hover
    readonly property color controlColor: theme.colors.control

    // What each position writes to config.yaml
    readonly property var positions: [
        { edge: "left", title: qsTr("Left"), thickness: 58, top: 10, bottom: 10, left: 10, right: 0 },
        { edge: "right", title: qsTr("Right"), thickness: 58, top: 10, bottom: 10, left: 0, right: 10 },
        { edge: "top", title: qsTr("Top"), thickness: 46, top: 8, bottom: 0, left: 10, right: 10 },
        { edge: "bottom", title: qsTr("Bottom"), thickness: 46, top: 0, bottom: 8, left: 10, right: 10 }
    ]

    function moveTo(position: var) {
        status = ""
        if (position.edge === bar.edge)
            return
        let text = FileStore.read("config.yaml")
        const values = {
            "edge": position.edge,
            "thickness": position.thickness,
            "margin-top": position.top,
            "margin-bottom": position.bottom,
            "margin-left": position.left,
            "margin-right": position.right
        }
        const missing = []
        for (const key in values) {
            const re = new RegExp("^([ \\t]*[A-Za-z_]+:[ \\t]*)[^#\\r\\n]*?([ \\t]*#[ \\t]*orrery-" + key + "\\b[^\\r\\n]*)$", "m")
            if (!re.test(text)) {
                missing.push(key)
                continue
            }
            text = text.replace(re, (line, start, marker) => start + values[key] + marker)
        }
        if (missing.length > 0) {
            status = qsTr("config.yaml has no line marked # orrery-%1, so the position can't change here.").arg(missing[0])
            return
        }
        close()
        if (!FileStore.write("config.yaml", text))
            status = qsTr("config.yaml couldn't be written.")
    }

    // Writes the settings once the sliders stop moving
    function saveSoon() {
        saveTimer.restart()
    }

    title: qsTr("Orrery settings")
    width: 860
    height: content.implicitHeight + 40
    backdropItem: surface
    enter: NumberAnimation { target: panel; property: "reveal"; to: 1; duration: panel.theme.popup.openDuration; easing.type: Easing.OutCubic }
    exit: NumberAnimation { target: panel; property: "reveal"; to: 0; duration: panel.theme.popup.closeDuration; easing.type: Easing.InCubic }
    onVisibleChanged: {
        if (!visible) {
            reveal = 0
            if (saveTimer.running) {
                saveTimer.stop()
                OrreryStore.save()
            }
        }
    }

    Timer {
        id: saveTimer

        interval: 400
        onTriggered: OrreryStore.save()
    }

    component SectionTitle: Text {
        Layout.fillWidth: true
        Layout.topMargin: 10
        textFormat: Text.PlainText
        font.pixelSize: 11
        font.weight: 600
        font.letterSpacing: 0.9
        font.capitalization: Font.AllUppercase
    }

    // A small rounded button; checked fills it with the accent
    component PillButton: Rectangle {
        id: pill

        property string label
        property font labelFont
        property bool checked: false
        property color accentColor
        property color checkedTextColor
        property color textColor
        property color fillColor
        property color hoverColor

        signal clicked()

        implicitWidth: pillLabel.implicitWidth + 24
        implicitHeight: 28
        radius: 14
        color: checked ? accentColor : pillArea.containsMouse ? hoverColor : fillColor
        Accessible.role: Accessible.Button
        Accessible.name: label
        Accessible.onPressAction: clicked()

        Text {
            id: pillLabel

            anchors.centerIn: parent
            text: pill.label
            textFormat: Text.PlainText
            color: pill.checked ? pill.checkedTextColor : pill.textColor
            font.family: pill.labelFont.family
            font.pixelSize: 12
            font.weight: pill.checked ? 600 : 400
        }

        MouseArea {
            id: pillArea

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: pill.clicked()
        }
    }

    component SettingRow: RowLayout {
        id: settingRow

        property string label
        property color labelColor
        property font labelFont

        Layout.fillWidth: true
        Layout.preferredHeight: 36
        spacing: 12

        Text {
            Layout.fillWidth: true
            text: settingRow.label
            textFormat: Text.PlainText
            color: settingRow.labelColor
            font: settingRow.labelFont
        }
    }

    Rectangle {
        id: surface

        anchors.fill: parent
        radius: panel.theme.popup.radius + 4
        color: panel.theme.popup.background
        border.width: 1
        border.color: panel.theme.popup.border
        opacity: panel.reveal
        scale: 0.96 + 0.04 * panel.reveal

        ColumnLayout {
            id: content

            x: 20
            y: 20
            width: parent.width - 40
            spacing: 6

            // Heading
            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                // The orrery, small
                Item {
                    implicitWidth: 34
                    implicitHeight: 34

                    Rectangle {
                        anchors.centerIn: parent
                        width: 28
                        height: 28
                        radius: 14
                        color: "transparent"
                        border.width: 1
                        border.color: panel.tertiaryColor
                    }

                    Rectangle {
                        anchors.centerIn: parent
                        width: 8
                        height: 8
                        radius: 4
                        color: panel.accentColor
                    }

                    Rectangle {
                        x: 25
                        y: 5
                        width: 6
                        height: 6
                        radius: 3
                        color: panel.textColor
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    // Filling the width pushes the close button to the right edge
                    Text {
                        Layout.fillWidth: true
                        text: qsTr("Orrery")
                        textFormat: Text.PlainText
                        color: panel.textColor
                        font.family: panel.font.family
                        font.pixelSize: 18
                        font.weight: 600
                    }

                    Text {
                        Layout.fillWidth: true
                        text: qsTr("Position, colours, weather and wallpapers")
                        textFormat: Text.PlainText
                        color: panel.tertiaryColor
                        font.family: panel.font.family
                        font.pixelSize: 12
                    }
                }

                Rectangle {
                    implicitWidth: 32
                    implicitHeight: 32
                    radius: 16
                    color: closeArea.containsMouse ? panel.hoverColor : "transparent"
                    Accessible.role: Accessible.Button
                    Accessible.name: qsTr("Close")
                    Accessible.onPressAction: panel.close()

                    Text {
                        anchors.centerIn: parent
                        text: "\ue711"
                        textFormat: Text.PlainText
                        color: panel.secondaryColor
                        font.family: panel.theme.popup.iconFont.family
                        font.pixelSize: 12
                    }

                    MouseArea {
                        id: closeArea

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: panel.close()
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 24

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.alignment: Qt.AlignTop
                    spacing: 6

                    // Position
                    SectionTitle {
                        text: qsTr("Position")
                        color: panel.tertiaryColor
                        font.family: panel.font.family
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Repeater {
                            model: panel.positions

                            delegate: Rectangle {
                                id: tile

                                required property var modelData
                                readonly property bool current: modelData.edge === panel.bar.edge

                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                implicitHeight: 92
                                radius: 12
                                color: tileArea.containsMouse && !current ? panel.hoverColor : panel.cardColor
                                border.width: current ? 2 : 1
                                border.color: current ? panel.accentColor : panel.cardBorderColor
                                Accessible.role: Accessible.RadioButton
                                Accessible.name: modelData.title
                                Accessible.checked: current
                                Accessible.onPressAction: panel.moveTo(modelData)

                                // A screen with the bar on its edge
                                Rectangle {
                                    id: screen

                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: 14
                                    width: 64
                                    height: 40
                                    radius: 5
                                    color: Qt.alpha(panel.textColor, 0.06)
                                    border.width: 1
                                    border.color: Qt.alpha(panel.textColor, 0.16)

                                    Rectangle {
                                        readonly property bool side: tile.modelData.edge === "left" || tile.modelData.edge === "right"

                                        x: tile.modelData.edge === "right" ? parent.width - width - 3 : 3
                                        y: tile.modelData.edge === "bottom" ? parent.height - height - 3 : 3
                                        width: side ? 6 : parent.width - 6
                                        height: side ? parent.height - 6 : 6
                                        radius: 3
                                        color: tile.current ? panel.accentColor : panel.secondaryColor
                                    }
                                }

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.top: screen.bottom
                                    anchors.topMargin: 8
                                    text: tile.modelData.title
                                    textFormat: Text.PlainText
                                    color: tile.current ? panel.textColor : panel.secondaryColor
                                    font.family: panel.font.family
                                    font.pixelSize: 12
                                    font.weight: tile.current ? 600 : 400
                                }

                                MouseArea {
                                    id: tileArea

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: tile.current ? Qt.ArrowCursor : Qt.PointingHandCursor
                                    onClicked: panel.moveTo(tile.modelData)
                                }
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: panel.status
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                        color: panel.theme.colors.critical
                        font.family: panel.font.family
                        font.pixelSize: 12
                    }

                    // Colours
                    SectionTitle {
                        text: qsTr("Colour scheme")
                        color: panel.tertiaryColor
                        font.family: panel.font.family
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        columns: 3
                        rowSpacing: 10
                        columnSpacing: 10

                        Repeater {
                            model: OrreryStore.schemes

                            delegate: Rectangle {
                                id: swatch

                                required property var modelData
                                readonly property bool current: OrreryStore.scheme === modelData.name
                                readonly property var colors: panel.theme.colors.background.hslLightness < 0.5 ? modelData.dark : modelData.light

                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                implicitHeight: 64
                                radius: 12
                                color: colors.bg
                                border.width: current ? 2 : 1
                                border.color: current ? panel.accentColor : swatchArea.containsMouse ? Qt.alpha(colors.text, 0.3) : colors.border
                                Accessible.role: Accessible.RadioButton
                                Accessible.name: modelData.title
                                Accessible.checked: current
                                Accessible.onPressAction: {
                                    OrreryStore.scheme = modelData.name
                                    OrreryStore.save()
                                }

                                Row {
                                    x: 12
                                    y: 12
                                    spacing: -5

                                    Repeater {
                                        model: [swatch.colors.accent, swatch.colors.success, swatch.colors.text]

                                        delegate: Rectangle {
                                            required property color modelData

                                            width: 16
                                            height: 16
                                            radius: 8
                                            color: modelData
                                            border.width: 2
                                            border.color: swatch.colors.bg
                                        }
                                    }
                                }

                                Text {
                                    x: 12
                                    anchors.bottom: parent.bottom
                                    anchors.bottomMargin: 10
                                    text: swatch.modelData.title
                                    textFormat: Text.PlainText
                                    color: swatch.colors.text
                                    font.family: panel.font.family
                                    font.pixelSize: 12
                                    font.weight: 600
                                }

                                // A tick on the scheme in use
                                Rectangle {
                                    visible: swatch.current
                                    anchors.right: parent.right
                                    anchors.top: parent.top
                                    anchors.margins: 10
                                    width: 18
                                    height: 18
                                    radius: 9
                                    color: swatch.colors.accent

                                    Text {
                                        anchors.centerIn: parent
                                        text: "\ue73e"
                                        textFormat: Text.PlainText
                                        color: swatch.colors.bg
                                        font.family: panel.theme.popup.iconFont.family
                                        font.pixelSize: 10
                                    }
                                }

                                MouseArea {
                                    id: swatchArea

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        OrreryStore.scheme = swatch.modelData.name
                                        OrreryStore.save()
                                    }
                                }
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.topMargin: 6
                        text: qsTr("Colours and shape change at once. A new position is written to config.yaml, and YASB reloads its bars.")
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                        color: panel.tertiaryColor
                        font.family: panel.font.family
                        font.pixelSize: 11
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.alignment: Qt.AlignTop
                    spacing: 6

                    // Look
                    SectionTitle {
                        text: qsTr("Appearance")
                        color: panel.tertiaryColor
                        font.family: panel.font.family
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: looks.implicitHeight + 16
                        radius: 12
                        color: panel.cardColor
                        border.width: 1
                        border.color: panel.cardBorderColor

                        ColumnLayout {
                            id: looks

                            x: 14
                            y: 8
                            width: parent.width - 28
                            spacing: 0

                            SettingRow {
                                label: qsTr("Mode")
                                labelColor: panel.textColor
                                labelFont: panel.font

                                // System, dark or light
                                Rectangle {
                                    implicitWidth: modes.implicitWidth + 6
                                    implicitHeight: 30
                                    radius: 15
                                    color: panel.controlColor

                                    Row {
                                        id: modes

                                        anchors.centerIn: parent

                                        Repeater {
                                            model: [
                                                { mode: "system", title: qsTr("System") },
                                                { mode: "dark", title: qsTr("Dark") },
                                                { mode: "light", title: qsTr("Light") }
                                            ]

                                            delegate: Rectangle {
                                                id: modeButton

                                                required property var modelData
                                                readonly property bool current: OrreryStore.mode === modelData.mode

                                                width: modeLabel.implicitWidth + 24
                                                height: 24
                                                radius: 12
                                                color: current ? panel.accentColor : modeArea.containsMouse ? panel.hoverColor : "transparent"
                                                Accessible.role: Accessible.RadioButton
                                                Accessible.name: modelData.title
                                                Accessible.checked: current

                                                Text {
                                                    id: modeLabel

                                                    anchors.centerIn: parent
                                                    text: modeButton.modelData.title
                                                    textFormat: Text.PlainText
                                                    color: modeButton.current ? panel.theme.colors.textOnAccent : panel.secondaryColor
                                                    font.family: panel.font.family
                                                    font.pixelSize: 12
                                                    font.weight: modeButton.current ? 600 : 400
                                                }

                                                MouseArea {
                                                    id: modeArea

                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        OrreryStore.mode = modeButton.modelData.mode
                                                        OrreryStore.save()
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            SettingRow {
                                label: qsTr("Windows accent colour")
                                labelColor: panel.textColor
                                labelFont: panel.font

                                Switch {
                                    checked: OrreryStore.systemAccent
                                    Accessible.name: qsTr("Windows accent colour")
                                    onToggled: {
                                        OrreryStore.systemAccent = checked
                                        OrreryStore.save()
                                    }
                                }
                            }

                            SettingRow {
                                label: qsTr("Accent seam")
                                labelColor: panel.textColor
                                labelFont: panel.font

                                Switch {
                                    checked: OrreryStore.seam
                                    Accessible.name: qsTr("Accent seam")
                                    onToggled: {
                                        OrreryStore.seam = checked
                                        OrreryStore.save()
                                    }
                                }
                            }

                            SettingRow {
                                label: qsTr("Bar opacity")
                                labelColor: panel.textColor
                                labelFont: panel.font

                                Slider {
                                    Layout.preferredWidth: 170
                                    from: 0.5
                                    to: 1
                                    value: OrreryStore.barOpacity
                                    Accessible.name: qsTr("Bar opacity")
                                    onMoved: {
                                        OrreryStore.barOpacity = Math.round(value * 100) / 100
                                        panel.saveSoon()
                                    }
                                }

                                Text {
                                    Layout.preferredWidth: 36
                                    horizontalAlignment: Text.AlignRight
                                    text: Math.round(OrreryStore.barOpacity * 100) + "%"
                                    textFormat: Text.PlainText
                                    color: panel.secondaryColor
                                    font.family: panel.font.family
                                    font.pixelSize: 12
                                    font.features: { "tnum": 1 }
                                }
                            }

                            SettingRow {
                                label: qsTr("Corner roundness")
                                labelColor: panel.textColor
                                labelFont: panel.font

                                Slider {
                                    Layout.preferredWidth: 170
                                    from: 0
                                    to: 29
                                    value: OrreryStore.radius
                                    Accessible.name: qsTr("Corner roundness")
                                    onMoved: {
                                        OrreryStore.radius = Math.round(value)
                                        panel.saveSoon()
                                    }
                                }

                                Text {
                                    Layout.preferredWidth: 36
                                    horizontalAlignment: Text.AlignRight
                                    text: OrreryStore.radius + "px"
                                    textFormat: Text.PlainText
                                    color: panel.secondaryColor
                                    font.family: panel.font.family
                                    font.pixelSize: 12
                                    font.features: { "tnum": 1 }
                                }
                            }
                        }
                    }


                    // Weather
                    SectionTitle {
                        text: qsTr("Weather")
                        color: panel.tertiaryColor
                        font.family: panel.font.family
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: weatherBox.implicitHeight + 24
                        radius: 12
                        color: panel.cardColor
                        border.width: 1
                        border.color: panel.cardBorderColor

                        // The weather service runs only while the settings are open
                        Loader {
                            id: weatherBox

                            x: 14
                            y: 12
                            width: parent.width - 28
                            active: panel.visible

                            sourceComponent: ColumnLayout {
                                spacing: 8

                                WeatherForecast {
                                    id: weather

                                    locationId: OrreryStore.weatherLocationId
                                    units: OrreryStore.weatherUnits
                                    forecastDays: 1
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 10

                                    Text {
                                        text: "\ue707"
                                        textFormat: Text.PlainText
                                        color: weather.hasLocation ? panel.accentColor : panel.tertiaryColor
                                        font.family: panel.theme.popup.iconFont.family
                                        font.pixelSize: 16
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 0

                                        Text {
                                            Layout.fillWidth: true
                                            text: weather.hasLocation ? weather.location.name : qsTr("No place chosen")
                                            textFormat: Text.PlainText
                                            elide: Text.ElideRight
                                            color: panel.textColor
                                            font.family: panel.font.family
                                            font.pixelSize: 13
                                            font.weight: 600
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: weather.hasLocation ? weather.location.region : qsTr("Search for a town or city below")
                                            textFormat: Text.PlainText
                                            elide: Text.ElideRight
                                            color: panel.tertiaryColor
                                            font.family: panel.font.family
                                            font.pixelSize: 11
                                        }
                                    }

                                    Repeater {
                                        model: [{ units: "metric", title: "°C" }, { units: "imperial", title: "°F" }]

                                        delegate: PillButton {
                                            required property var modelData

                                            label: modelData.title
                                            labelFont: panel.font
                                            checked: OrreryStore.weatherUnits === modelData.units
                                            accentColor: panel.accentColor
                                            checkedTextColor: panel.theme.colors.textOnAccent
                                            textColor: panel.secondaryColor
                                            fillColor: panel.controlColor
                                            hoverColor: panel.hoverColor
                                            onClicked: {
                                                OrreryStore.weatherUnits = modelData.units
                                                OrreryStore.save()
                                            }
                                        }
                                    }
                                }

                                TextField {
                                    id: placeSearch

                                    Layout.fillWidth: true
                                    placeholderText: qsTr("Search for a place, such as Paris, Texas")
                                    // Ready to type when no place is chosen yet
                                    Component.onCompleted: {
                                        if (!weather.hasLocation)
                                            forceActiveFocus()
                                    }
                                    onTextEdited: weather.search(text)
                                    Keys.onReturnPressed: {
                                        if (weather.searchResults.length > 0)
                                            placeList.pick(weather.searchResults[0])
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    visible: placeSearch.text.length >= 2 && (weather.searching || weather.searchError !== "")
                                    text: weather.searching ? qsTr("Searching...") : weather.searchError
                                    textFormat: Text.PlainText
                                    wrapMode: Text.Wrap
                                    color: panel.tertiaryColor
                                    font.family: panel.font.family
                                    font.pixelSize: 11
                                }

                                ListView {
                                    id: placeList

                                    function pick(place: var) {
                                        weather.setLocation(place)
                                        placeSearch.clear()
                                        weather.search("")
                                    }

                                    Layout.fillWidth: true
                                    Layout.preferredHeight: Math.min(contentHeight, 176)
                                    visible: placeSearch.text.length >= 2 && count > 0
                                    clip: true
                                    boundsBehavior: Flickable.StopAtBounds
                                    model: weather.searchResults
                                    ScrollBar.vertical: ScrollBar {}

                                    delegate: Rectangle {
                                        id: place

                                        required property var modelData

                                        width: ListView.view.width
                                        height: 42
                                        radius: 8
                                        color: placeArea.containsMouse ? panel.hoverColor : "transparent"
                                        Accessible.role: Accessible.ListItem
                                        Accessible.name: modelData.name + ", " + modelData.region

                                        Column {
                                            anchors.verticalCenter: parent.verticalCenter
                                            x: 10
                                            width: parent.width - 20

                                            Text {
                                                width: parent.width
                                                text: place.modelData.name
                                                textFormat: Text.PlainText
                                                elide: Text.ElideRight
                                                color: panel.textColor
                                                font.family: panel.font.family
                                                font.pixelSize: 13
                                            }

                                            Text {
                                                width: parent.width
                                                text: place.modelData.region
                                                textFormat: Text.PlainText
                                                elide: Text.ElideRight
                                                color: panel.tertiaryColor
                                                font.family: panel.font.family
                                                font.pixelSize: 11
                                            }
                                        }

                                        MouseArea {
                                            id: placeArea

                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: placeList.pick(place.modelData)
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Wallpapers
                    SectionTitle {
                        text: qsTr("Wallpapers")
                        color: panel.tertiaryColor
                        font.family: panel.font.family
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 60
                        radius: 12
                        color: panel.cardColor
                        border.width: 1
                        border.color: panel.cardBorderColor

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14
                            anchors.rightMargin: 12
                            spacing: 10

                            Text {
                                text: "\ue8b7"
                                textFormat: Text.PlainText
                                color: panel.accentColor
                                font.family: panel.theme.popup.iconFont.family
                                font.pixelSize: 16
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0

                                Text {
                                    Layout.fillWidth: true
                                    text: OrreryStore.wallpaperFolders.length > 0 ? OrreryStore.wallpaperFolders[0] : qsTr("Pictures folder")
                                    textFormat: Text.PlainText
                                    elide: Text.ElideMiddle
                                    color: panel.textColor
                                    font.family: panel.font.family
                                    font.pixelSize: 13
                                    font.weight: 600
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: qsTr("The images the dashboard offers, with their subfolders")
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    color: panel.tertiaryColor
                                    font.family: panel.font.family
                                    font.pixelSize: 11
                                }
                            }

                            PillButton {
                                visible: OrreryStore.wallpaperFolders.length > 0
                                label: qsTr("Reset")
                                labelFont: panel.font
                                accentColor: panel.accentColor
                                checkedTextColor: panel.theme.colors.textOnAccent
                                textColor: panel.secondaryColor
                                fillColor: "transparent"
                                hoverColor: panel.hoverColor
                                onClicked: {
                                    OrreryStore.wallpaperFolders = []
                                    OrreryStore.save()
                                }
                            }

                            PillButton {
                                label: qsTr("Choose...")
                                labelFont: panel.font
                                checked: true
                                accentColor: panel.accentColor
                                checkedTextColor: panel.theme.colors.textOnAccent
                                textColor: panel.secondaryColor
                                fillColor: panel.controlColor
                                hoverColor: panel.hoverColor
                                onClicked: {
                                    // Kept open while the folder picker has the focus
                                    panel.pinned = true
                                    folderDialog.open()
                                }
                            }
                        }

                        FolderDialog {
                            id: folderDialog

                            title: qsTr("Wallpaper folder")
                            parentWindow: panel.window
                            onAccepted: {
                                panel.pinned = false
                                let path = String(selectedFolder)
                                if (path.startsWith("file:///"))
                                    path = path.substring(8)
                                OrreryStore.wallpaperFolders = [decodeURIComponent(path)]
                                OrreryStore.save()
                            }
                            onRejected: panel.pinned = false
                        }
                    }

                }
            }
        }
    }
}
