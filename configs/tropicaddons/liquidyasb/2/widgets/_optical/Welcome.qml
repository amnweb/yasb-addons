pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "LiquidStrings.js" as Strings

// Asks a new bar's owner once how it should start: plain, for music or with gauges, and for the city if they like.
// Closed without an answer it stays plain. The settings open it again.
Item {
    id: root

    required property BarBase bar
    readonly property Theme theme: bar.theme
    property string chosen: ""
    property var place: null
    readonly property var weather: bar.widgetItem("Weather")?.service ?? null
    readonly property alias panel: panel
    readonly property var kinds: [
        { name: "plain", title: Strings.tr("Plain"), text: Strings.tr("What you need every day") },
        { name: "music", title: Strings.tr("Music"), text: Strings.tr("A wide player, and the track's name on the bar") },
        { name: "gauges", title: Strings.tr("With gauges"), text: Strings.tr("CPU, memory, graphics card and network speed too") }
    ]

    // `first` is a new bar, where plain is what it has. Otherwise nothing is chosen, so no click undoes an arrangement.
    function openNow(first: bool) {
        chosen = first ? "plain" : ""
        place = null
        city.clear()
        panel.x = Math.round(Screen.virtualX + (Screen.width - panel.width) / 2)
        // desktopAvailableHeight is the height of all screens together
        panel.y = Math.round(Screen.virtualY + (Math.min(Screen.height, Screen.desktopAvailableHeight) - panel.height) / 2)
        panel.open()
        Qt.callLater(() => cards.itemAt(0)?.forceActiveFocus())
    }
    function finish() {
        if (place) weather?.setLocation(place)
        bar.useStart(chosen, place !== null)
        panel.close()
    }
    function placeName(one: var): string { return [one?.name, one?.region].filter(part => part).join(", ") }

    Component.onDestruction: panel.hide()

    BackdropPopup {
        id: panel
        property real reveal: 0
        title: Strings.tr("How should your bar start?")
        width: Math.min(620, root.Screen.width - 32)
        height: column.implicitHeight + 44
        pinned: true
        anchor: root
        theme: root.theme
        font.family: root.theme.popup.font.family
        font.pixelSize: 13
        backdropItem: surface
        enter: Move { target: panel; name: "reveal"; to: 1; duration: root.bar.reducedMotion ? 0 : 210; curve: Easing.OutCubic }
        exit: Move { target: panel; name: "reveal"; to: 0; duration: root.bar.reducedMotion ? 0 : 130; curve: Easing.InCubic }
        // However it was closed, it does not ask again
        onVisibleChanged: if (!visible) { reveal = 0; root.bar.writePrefs() }

        Rectangle {
            id: surface
            anchors.fill: parent
            radius: root.theme.popup.radius
            color: Qt.alpha(root.theme.popup.background, root.bar.denser(0.40))
            border.width: 1
            border.color: root.theme.popup.border
            opacity: panel.reveal
            scale: root.bar.reducedMotion ? 1 : 0.96 + panel.reveal * 0.04
            Keys.onEscapePressed: panel.close()
            PopupLight { systemReducedMotion: root.bar.reducedMotion }
            MouseArea {
                property point grabbed
                anchors.fill: parent
                onPressed: mouse => { const at = mapToGlobal(mouse.x, mouse.y); grabbed = Qt.point(at.x - panel.x, at.y - panel.y) }
                onPositionChanged: mouse => { const at = mapToGlobal(mouse.x, mouse.y); panel.x = Math.round(at.x - grabbed.x); panel.y = Math.round(at.y - grabbed.y) }
            }

            ColumnLayout {
                id: column
                x: 24; y: 20
                width: parent.width - 48
                spacing: 0

                Label {
                    Layout.fillWidth: true
                    Layout.rightMargin: 40
                    text: panel.title
                    wrapMode: Text.WordWrap
                    color: root.theme.colors.text
                    font.pixelSize: 20
                    font.weight: Font.DemiBold
                    Accessible.role: Accessible.Heading
                }
                Label {
                    Layout.fillWidth: true
                    Layout.topMargin: 4
                    text: Strings.tr("You can change all of it later in the settings.")
                    wrapMode: Text.WordWrap
                    color: root.theme.colors.textSecondary
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 18
                    spacing: 12
                    Repeater {
                        id: cards
                        model: root.kinds
                        GlassAction {
                            id: card
                            required property var modelData
                            // The Control Center as this PC would get it
                            readonly property var sketch: panel.visible ? root.bar.widgetItem("ControlCenter")?.started(modelData.name) ?? [] : []
                            readonly property int rows: sketch.reduce((most, one) => Math.max(most, one.y + Number(one.size[2])), 0)
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.preferredWidth: 1
                            implicitHeight: contentItem.implicitHeight + topPadding + bottomPadding
                            systemReducedMotion: root.bar.reducedMotion
                            opticalCornerRadius: 16
                            checked: root.chosen === modelData.name
                            selectedFill: Qt.alpha("#ffffff", 0.20)
                            Accessible.role: Accessible.RadioButton
                            Accessible.name: modelData.title
                            Accessible.description: modelData.text
                            onClicked: root.chosen = modelData.name
                            Keys.onReturnPressed: root.chosen = modelData.name
                            contentItem: ColumnLayout {
                                spacing: 4
                                Item {
                                    Layout.alignment: Qt.AlignHCenter
                                    Layout.topMargin: 10
                                    Layout.bottomMargin: 8
                                    implicitWidth: 6*15 - 3
                                    implicitHeight: 7*15 - 3
                                    Repeater {
                                        model: card.sketch
                                        Rectangle {
                                            required property var modelData
                                            readonly property bool player: modelData.name === "media"
                                            x: modelData.x * 15
                                            y: modelData.y * 15 + (7 - card.rows) * 7.5
                                            width: Number(modelData.size[0]) * 15 - 3
                                            height: Number(modelData.size[2]) * 15 - 3
                                            radius: Math.min(6, height / 2)
                                            color: Qt.alpha("#ffffff", card.checked ? 0.42 : 0.24)
                                            Rectangle {
                                                visible: parent.player
                                                x: 5
                                                anchors.verticalCenter: parent.verticalCenter
                                                width: 18; height: 18; radius: 9
                                                color: Qt.alpha("#000000", 0.55)
                                                Rectangle { anchors.centerIn: parent; width: 7; height: 7; radius: 3.5; color: Qt.alpha("#ffffff", 0.7) }
                                            }
                                        }
                                    }
                                }
                                Label { Layout.fillWidth: true; text: card.modelData.title; horizontalAlignment: Text.AlignHCenter; color: root.theme.colors.text; font.pixelSize: 14; font.weight: Font.DemiBold }
                                Label { Layout.fillWidth: true; Layout.fillHeight: true; Layout.bottomMargin: 10; text: card.modelData.text; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignTop; wrapMode: Text.WordWrap; color: root.theme.colors.textSecondary; font.pixelSize: 12 }
                            }
                        }
                    }
                }

                TextField {
                    id: city
                    property bool opticalHover: true
                    property real opticalCornerRadius: 13
                    Layout.fillWidth: true
                    Layout.topMargin: 16
                    visible: root.weather !== null
                    implicitHeight: 38
                    leftPadding: 14
                    maximumLength: 80
                    verticalAlignment: TextInput.AlignVCenter
                    color: root.theme.colors.text
                    placeholderText: Strings.tr("Type your city and get the weather too (optional)")
                    placeholderTextColor: root.theme.colors.textSecondary
                    Accessible.name: placeholderText
                    background: Rectangle {
                        radius: 13
                        color: Qt.alpha("#ffffff", 0.065)
                        border.width: city.activeFocus ? 1.5 : 1
                        border.color: Qt.alpha("#ffffff", city.activeFocus ? 0.35 : 0.115)
                    }
                    onTextEdited: { root.place = null; root.weather?.search(text) }
                    onAccepted: { const first = root.weather?.searchResults[0]; if (first) { root.place = first; text = root.placeName(first) } }
                }
                // The places found stay in one row, so the window keeps its height
                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 8
                    Layout.preferredHeight: 32
                    visible: root.weather !== null
                    spacing: 8
                    readonly property var found: city.text.trim() === "" || root.place ? [] : Array.from(root.weather?.searchResults ?? []).slice(0, 3)
                    id: places
                    Repeater {
                        model: places.found
                        GlassAction {
                            id: foundPlace
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            Layout.maximumWidth: 220
                            implicitHeight: 32
                            systemReducedMotion: root.bar.reducedMotion
                            text: root.placeName(modelData)
                            contentItem: Text { text: foundPlace.text; font: foundPlace.font; color: root.theme.colors.text; elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                            onClicked: { root.place = modelData; city.text = text }
                            Keys.onReturnPressed: click()
                        }
                    }
                    Label {
                        Layout.fillWidth: true
                        visible: places.found.length === 0
                        leftPadding: 14
                        color: root.theme.colors.textSecondary
                        font.pixelSize: 12
                        text: root.place ? Strings.tr("The weather comes to the bar.") : city.text.trim() === "" ? "" : root.weather?.searching ? Strings.tr("Searching…")
                            : root.weather?.searchError ? Strings.tr("Could not search. Check the internet connection.") : Strings.tr("No place found")
                    }
                }

                GlassAction {
                    id: done
                    Layout.alignment: Qt.AlignRight
                    Layout.topMargin: 12
                    implicitWidth: Math.max(110, implicitContentWidth + 30)
                    implicitHeight: 36
                    systemReducedMotion: root.bar.reducedMotion
                    enabled: root.chosen !== "" || root.place !== null
                    text: Strings.tr("Use this")
                    onClicked: root.finish()
                    Keys.onReturnPressed: root.finish()
                }
            }
            SymbolButton {
                anchors.right: parent.right
                anchors.rightMargin: 16
                y: 14
                systemReducedMotion: root.bar.reducedMotion
                textColor: root.theme.colors.text
                glyph: "\ue5cd"
                tip: Strings.tr("Close")
                onClicked: panel.close()
            }
        }
    }
}
