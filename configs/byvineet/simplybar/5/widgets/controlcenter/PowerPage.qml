pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../bus"

Item {

    required property var center
    required property var pageHost
    required property var session
    required property var drawer
    z: 2
    width: pageHost.width
    height: pageHost.height
    clip: true
    visible: opacity > 0.01
    opacity: center.page === "power" ? 1 : 0
    x: center.page === "power" ? 0 : 18

    Behavior on opacity {
        NumberAnimation { duration: center.settings.popupOpenDuration; easing.type: Easing.OutCubic }
    }
    Behavior on x {
        NumberAnimation { duration: center.settings.popupOpenDuration; easing.type: Easing.OutCubic }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 10
            Layout.rightMargin: 10
            Layout.topMargin: 10
            Layout.bottomMargin: 8
            spacing: 8

            SbIconButton {
                        theme: center.theme
                glyph: center.settings.icons.back
                iconSize: 13
                boxSize: 34
                cornerRadius: 17
                tip: qsTr("Back")
                onClicked: {
                    center.pendingPowerAction = ""
                    center.page = "main"
                }
            }

            Rectangle {
                Layout.preferredWidth: 36
                Layout.preferredHeight: 36
                radius: 18
                color: Qt.alpha(center.settings.accentColor, center.theme.dark ? 0.18 : 0.12)
                SbGlyph {
                        theme: center.theme
                    anchors.centerIn: parent
                    text: center.settings.icons.power
                    color: center.settings.accentColor
                    font.pixelSize: 16
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1
                Text {
                    text: qsTr("Power")
                    color: center.settings.popupTextColor
                    font: center.settings.popupCardTitleFont
                }
                Text {
                    text: qsTr("Choose what happens next")
                    color: center.settings.popupSecondaryTextColor
                    font: center.settings.popupMetaFont
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.leftMargin: 10
            Layout.rightMargin: 10
            height: 1
            color: center.settings.popupDividerColor
        }

        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: 10
            Layout.leftMargin: 10
            Layout.rightMargin: 10
            Layout.bottomMargin: 8
            clip: true
            contentWidth: width
            contentHeight: powerContent.implicitHeight + 8
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

            ColumnLayout {
                id: powerContent
                width: parent.width
                spacing: 10

                Text {
                    Layout.fillWidth: true
                    text: qsTr("SESSION")
                    color: center.settings.popupTertiaryTextColor
                    font: center.settings.popupMetaFont
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    rowSpacing: 8
                    columnSpacing: 8

                    Repeater {
                        model: [
                            { action: "lock", title: qsTr("Lock"), detail: qsTr("Secure your session"), glyph: center.settings.icons.lock },
                            { action: "sleep", title: qsTr("Sleep"), detail: qsTr("Pause and resume later"), glyph: "bedtime" },
                            { action: "signout", title: qsTr("Sign out"), detail: qsTr("Leave this session"), glyph: "logout" },
                            { action: "restart", title: qsTr("Restart"), detail: qsTr("Start Windows again"), glyph: center.settings.icons.restart },
                            { action: "shutdown", title: qsTr("Shut down"), detail: qsTr("Turn off this PC"), glyph: center.settings.icons.power }
                        ]

                        delegate: Rectangle {
                            id: powerTile
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.preferredHeight: 104
                            Layout.columnSpan: modelData.action === "shutdown" ? 2 : 1
                            radius: 20
                            color: powerTileMouse.containsMouse ? center.settings.controlHoverColor : center.settings.mainCardColor
                            border.width: 1
                            border.color: center.settings.mainBorderColor
                            scale: powerTileMouse.pressed ? 0.97 : 1.0
                            Behavior on color { ColorAnimation { duration: ControlBus.motionHoverDuration } }
                            Behavior on scale { NumberAnimation { duration: ControlBus.motionPressDuration; easing.type: Easing.OutCubic } }

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 11
                                spacing: 5
                                RowLayout {
                                    Layout.fillWidth: true
                                    Rectangle {
                                        Layout.preferredWidth: 36
                                        Layout.preferredHeight: 36
                                        radius: 18
                                        color: Qt.alpha(center.settings.accentColor, 0.13)
                                        SbGlyph {
                        theme: center.theme
                                            anchors.centerIn: parent
                                            text: powerTile.modelData.glyph
                                            color: center.settings.accentColor
                                            font.pixelSize: 16
                                        }
                                    }
                                    Item { Layout.fillWidth: true }
                                    SbGlyph {
                        theme: center.theme
                                        text: "arrow_forward"
                                        color: center.settings.popupTertiaryTextColor
                                        font.pixelSize: 14
                                    }
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: powerTile.modelData.title
                                    color: center.settings.popupTextColor
                                    font: center.settings.popupCardTitleFont
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: powerTile.modelData.detail
                                    color: center.settings.popupSecondaryTextColor
                                    font: center.settings.popupMetaFont
                                    elide: Text.ElideRight
                                }
                            }
                            MouseArea {
                                id: powerTileMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: center.requestPowerAction(powerTile.modelData.action)
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    visible: center.pendingPowerAction !== ""
                    implicitHeight: confirmPowerColumn.implicitHeight + 22
                    radius: 20
                    color: center.settings.mainRaisedColor
                    border.width: 1
                    border.color: Qt.alpha(center.settings.accentColor, 0.35)
                    ColumnLayout {
                        id: confirmPowerColumn
                        anchors.fill: parent
                        anchors.margins: 11
                        spacing: 7
                        Text {
                            text: qsTr("Confirm %1").arg(center.powerActionTitle(center.pendingPowerAction))
                            color: center.settings.popupTextColor
                            font: center.settings.popupCardTitleFont
                        }
                        Text {
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            text: center.powerActionMessage(center.pendingPowerAction)
                            color: center.settings.popupSecondaryTextColor
                            font: center.settings.popupSmallFont
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            Item { Layout.fillWidth: true }
                            PowerActionButton {
                                settings: center.settings
                                text: qsTr("Cancel")
                                onClicked: center.pendingPowerAction = ""
                            }
                            PowerActionButton {
                                settings: center.settings
                                text: qsTr("Continue")
                                primary: true
                                onClicked: center.confirmPowerAction()
                            }
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    visible: center.pendingPowerAction === ""
                    text: qsTr("Lock and Sleep happen immediately. Sign out, Restart and Shut down ask you to confirm first.")
                    wrapMode: Text.WordWrap
                    color: center.settings.popupTertiaryTextColor
                    font: center.settings.popupMetaFont
                }
            }
        }
    }
}
