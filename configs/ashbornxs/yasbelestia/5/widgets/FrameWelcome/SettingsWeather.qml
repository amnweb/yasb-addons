pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// The guide's Weather & time settings: the place, the units and the clock
ColumnLayout {
    id: weatherSection

    // The guide (FrameWelcome): its colours, checks and functions
    required property var guide
    // YASB's weather service, while the guide shows
    required property var weather

    component Setting: SettingCard {
        guide: weatherSection.guide
    }
    component Label: GuideText {
        guide: weatherSection.guide
    }

    spacing: 8

    // Found by name and saved by YASB's weather service
    Setting {
        title: qsTr("Place")
        description: qsTr("For the weather on the dashboard and the bar.")

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6

            TextField {
                id: placeField

                // The saved place as it shows in the field: its name and region
                readonly property string saved: weatherSection.weather?.hasLocation
                    ? weatherSection.weather.location.name + ", " + weatherSection.weather.location.region : ""
                // The field shows the saved place until the user types
                property bool typing: false

                Layout.fillWidth: true
                // Fluent reads these from a style config that isn't there once the background is replaced
                leftPadding: 14
                rightPadding: 14
                topPadding: 8
                bottomPadding: 8
                topInset: 0
                bottomInset: 0
                leftInset: 0
                rightInset: 0
                placeholderText: qsTr("Search a place, such as New York")
                placeholderTextColor: weatherSection.guide.secondaryColor
                color: weatherSection.guide.textColor
                font.family: weatherSection.guide.fontFamily
                font.pixelSize: 13
                background: Rectangle {
                    radius: height / 2
                    color: weatherSection.guide.fieldColor
                }
                // Searches as the user types (the service waits for a pause)
                onTextEdited: {
                    typing = true
                    weatherSection.weather?.search(text)
                }
                onSavedChanged: {
                    if (!typing)
                        text = saved
                }
                // Leaving it half typed puts the saved place back
                onActiveFocusChanged: {
                    if (!activeFocus) {
                        typing = false
                        text = saved
                    }
                }
                Component.onCompleted: text = saved
            }

            ListView {
                Layout.fillWidth: true
                implicitHeight: Math.min(contentHeight, 96)
                visible: placeField.typing && placeField.text.length >= 2
                clip: true
                model: weatherSection.weather?.searchResults ?? []

                delegate: Rectangle {
                    id: result

                    required property var modelData

                    width: ListView.view.width
                    implicitHeight: 32
                    radius: 8
                    color: resultHover.hovered ? weatherSection.guide.hoverColor : "transparent"

                    Label {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        text: result.modelData.name + " · " + result.modelData.region
                        wrapMode: Text.NoWrap
                        elide: Text.ElideRight
                    }
                    HoverHandler {
                        id: resultHover
                        cursorShape: Qt.PointingHandCursor
                    }
                    TapHandler {
                        onTapped: {
                            weatherSection.weather.setLocation(result.modelData)
                            placeField.typing = false
                            placeField.text = placeField.saved
                        }
                    }
                }
            }
        }
    }
    Setting {
        title: qsTr("Units")
        key: "units"
        options: [{ id: "metric", name: qsTr("Metric · °C, km/h") }, { id: "imperial", name: qsTr("Imperial · °F, mph") }]
    }
    Setting {
        title: qsTr("Clock")
        key: "clock"
        options: [{ id: "auto", name: qsTr("As Windows") }, { id: "24h", name: "24h" }, { id: "12h", name: "12h" }]
    }
}
