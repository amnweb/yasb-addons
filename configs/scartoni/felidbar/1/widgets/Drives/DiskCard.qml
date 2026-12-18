pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb.Themes
import "drives-logic.js" as Logic
import "../../themes/ColorSchemes"

// One physical disk in the Drives popup: its model and type, its health with the reasons when it isn't healthy, the
// readings LibreHardwareMonitor gives, and a row for each of its volumes. Click a volume to open it in Explorer.
Rectangle {
    id: card

    required property var disk
    required property DriveSettings settings
    required property Theme theme
    property bool compact: false
    property bool expandable: false
    property bool expanded: false
    property string detailsLabel: ""

    signal openVolume(string letter)
    signal openDetails(bool keyboard)

    readonly property string diskState: disk.status.state
    readonly property color stateColor: diskState === "critical" ? settings.criticalColor
        : diskState === "warning" ? settings.warningColor
        : disk.health === "Healthy" ? theme.colors.success : settings.popupSecondaryTextColor
    readonly property var readings: Logic.readings(disk, ColorSchemes.translate, ColorSchemes.locale)
    readonly property int primaryCount: Number.isFinite(disk.sensors?.temperature) ? 1 : 0
    readonly property bool hasDetails: expandable && readings.length > primaryCount
    readonly property int inner: compact ? 8 : expandable ? 12 : settings.popupPadding
    readonly property int verticalInset: compact ? 7 : inner
    readonly property font smallFont: compact
        ? Qt.font({ family: settings.popupSmallFont.family, pixelSize: 11 }) : settings.popupSmallFont

    function levelColor(level: string): color {
        return level === "critical" ? settings.criticalColor : level === "warning" ? settings.warningColor
            : settings.usageColor
    }

    implicitHeight: Math.max(compact ? 62 : 0, content.implicitHeight + 2 * verticalInset)
    radius: compact ? 11 : settings.cardRadius
    color: compact ? Qt.tint(theme.popup.background, Qt.alpha(settings.cardColor,
            detailsButton.down ? 0.88 : detailsButton.hovered ? 0.72 : 0.48))
        : Qt.tint(settings.cardColor, Qt.alpha(stateColor, 0.09))
    border.width: detailsButton.visualFocus ? 1 : 0
    border.color: theme.colors.accent

    AbstractButton {
        id: detailsButton

        anchors.fill: parent
        visible: card.detailsLabel !== ""
        hoverEnabled: true
        Accessible.name: card.detailsLabel
        onClicked: card.openDetails(visualFocus)
        Keys.onReturnPressed: card.openDetails(true)
        HoverHandler { cursorShape: Qt.PointingHandCursor }
    }

    ColumnLayout {
        id: content

        x: card.inner
        y: card.verticalInset
        width: card.width - 2 * card.inner
        spacing: card.compact ? 2 : 6

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                visible: card.compact || card.expandable
                text: card.settings.icons.drive
                color: card.theme.colors.accent
                font.family: card.settings.iconFont.family
                font.pixelSize: 16
                Accessible.ignored: true
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: card.compact ? 0 : 2

                Text {
                    Layout.fillWidth: true
                    text: card.disk.model
                    textFormat: Text.PlainText
                    wrapMode: card.expandable ? Text.Wrap : Text.NoWrap
                    maximumLineCount: card.expandable ? 2 : 1
                    elide: Text.ElideRight
                    color: card.settings.popupTextColor
                    font: card.compact ? Qt.font({ family: card.settings.popupStrongFont.family, pixelSize: 12, weight: Font.DemiBold })
                        : card.settings.popupStrongFont
                }

                Text {
                    Layout.fillWidth: true
                    text: [Logic.describeKind(card.disk, ColorSchemes.translate),
                        Logic.formatBytes(card.disk.size, ColorSchemes.locale)].filter(part => part !== "").join(" · ")
                    textFormat: Text.PlainText
                    color: card.settings.popupSecondaryTextColor
                    font: card.smallFont
                    elide: Text.ElideRight
                }
            }

            // The health chip
            Rectangle {
                implicitWidth: chipRow.implicitWidth + 16
                implicitHeight: card.compact ? 18 : 22
                radius: height / 2
                color: Qt.alpha(card.stateColor, 0.15)

                Row {
                    id: chipRow

                    anchors.centerIn: parent
                    spacing: 4

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: card.diskState === "critical" ? card.settings.icons.critical
                            : card.diskState === "warning" ? card.settings.icons.warning
                            : card.disk.health === "Healthy" ? card.settings.icons.healthy : "\ue88e"
                        textFormat: Text.PlainText
                        color: card.stateColor
                        font.family: card.settings.popupIconFont.family
                        font.pixelSize: 12
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                    text: Logic.stateLabel(card.diskState, card.disk.health, ColorSchemes.translate)
                    textFormat: Text.PlainText
                    color: card.stateColor
                    font: card.smallFont
                    }
                }
            }

            Text {
                visible: detailsButton.visible
                text: "\ue5cc"
                font.family: card.theme.popup.iconFont.family
                font.variableAxes: card.theme.popup.iconFont.variableAxes
                font.pixelSize: 16
                color: card.theme.colors.textSecondary
                Accessible.ignored: true
            }
        }

        Repeater {
            model: card.disk.status.reasons

            Text {
                required property var modelData

                Layout.fillWidth: true
                text: modelData.text
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                color: card.levelColor(modelData.level)
                font: card.smallFont
            }
        }

        Flow {
            Layout.fillWidth: true
            visible: card.readings.length > 0 && (!card.hasDetails || card.expanded)
            spacing: card.compact ? 6 : 12

            Repeater {
                model: card.hasDetails && !card.expanded ? [] : card.readings

                Text {
                    required property var modelData

                    text: modelData.label + " " + modelData.value
                    textFormat: Text.PlainText
                    color: card.settings.popupSecondaryTextColor
                    font: card.smallFont
                }
            }
        }

        Text {
            Layout.fillWidth: true
            visible: !card.compact && !card.expandable && card.readings.length === 0
            text: ColorSchemes.translate("drives.sensorsUnavailable")
            wrapMode: Text.Wrap
            color: card.settings.popupSecondaryTextColor
            font: card.settings.popupSmallFont
        }

        Repeater {
            model: card.disk.volumes

            Item {
                id: volumeRow

                required property var modelData

                Layout.fillWidth: true
                implicitHeight: volumeLayout.implicitHeight + (card.compact ? 0 : 8)
                Accessible.role: Accessible.Button
                activeFocusOnTab: true
                Accessible.name: Logic.volumeName(modelData) + ", "
                    + Logic.volumeText(modelData, ColorSchemes.translate, ColorSchemes.locale)
                Accessible.onPressAction: card.openVolume(modelData.letter)
                Keys.onReturnPressed: card.openVolume(modelData.letter)
                Keys.onSpacePressed: card.openVolume(modelData.letter)

                Rectangle {
                    anchors.fill: parent
                    radius: card.settings.itemRadius
                    color: volumeArea.containsMouse || volumeRow.activeFocus ? card.settings.popupHoverColor : "transparent"
                }

                GridLayout {
                    id: volumeLayout

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: 4
                    anchors.rightMargin: 4
                    anchors.verticalCenter: parent.verticalCenter
                    columns: card.compact || card.expandable ? 2 : 1
                    columnSpacing: 8
                    rowSpacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.columnSpan: card.expandable ? 2 : 1

                        Text {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            text: Logic.volumeName(volumeRow.modelData)
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            color: card.settings.popupTextColor
                            font: card.compact ? card.smallFont : card.settings.popupFont
                        }

                        Text {
                            text: Logic.volumeText(volumeRow.modelData, ColorSchemes.translate, ColorSchemes.locale)
                            textFormat: Text.PlainText
                            color: card.settings.popupSecondaryTextColor
                            font: card.smallFont
                        }
                    }

                    // How full it is
                    Rectangle {
                        Layout.fillWidth: !card.compact
                        Layout.preferredWidth: card.compact ? Math.min(86, volumeRow.width / 5) : -1
                        implicitHeight: card.compact ? 4 : 6
                        radius: height / 2
                        color: card.settings.trackColor

                        Rectangle {
                            width: parent.width * Math.max(0, Math.min(100, volumeRow.modelData.usedPercent)) / 100
                            height: parent.height
                            radius: height / 2
                            color: card.levelColor(volumeRow.modelData.status.state)
                        }
                    }
                    Text {
                        visible: card.expandable
                        text: ColorSchemes.translate("format.percent").arg(volumeRow.modelData.usedPercent)
                        color: card.settings.popupTextColor
                        font: card.smallFont
                    }
                }

                MouseArea {
                    id: volumeArea

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: card.openVolume(volumeRow.modelData.letter)
                }
            }
        }

        Button {
            id: disclosure
            Layout.fillWidth: true
            visible: card.hasDetails
            implicitHeight: 28
            padding: 0
            text: ColorSchemes.translate("hardware.sensorDetails")
            Accessible.name: text + " · " + card.disk.model
            Accessible.expanded: card.expanded
            onClicked: card.expanded = !card.expanded
            Keys.onReturnPressed: clicked()
            HoverHandler { cursorShape: Qt.PointingHandCursor }
            background: Rectangle {
                radius: 15
                color: Qt.alpha(card.theme.colors.accent, disclosure.hovered ? 0.19 : 0.095)
                border.color: card.theme.colors.accent
                border.width: disclosure.visualFocus ? 1 : 0
            }
            contentItem: RowLayout {
                spacing: 4
                Text {
                    Layout.fillWidth: true
                    Layout.leftMargin: 12
                    text: disclosure.text
                    color: card.theme.colors.text
                    font: card.smallFont
                }
                Text {
                    visible: card.hasDetails && !card.expanded && card.primaryCount > 0
                    text: visible ? card.readings[0]?.value ?? "" : ""
                    color: card.theme.colors.text
                    font: card.smallFont
                }
                Text {
                    Layout.rightMargin: 10
                    text: card.expanded ? "\ue5ce" : "\ue5cf"
                    font.family: card.settings.popupIconFont.family
                    font.pixelSize: 18
                    color: card.theme.colors.accent
                    Accessible.ignored: true
                }
            }
        }
    }
}
