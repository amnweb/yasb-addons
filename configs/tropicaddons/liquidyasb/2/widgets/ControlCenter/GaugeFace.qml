import QtQuick
import QtQuick.Layouts
import Yasb.Themes
import "../_optical" as Glass
import "../Weather" as Sky

// A reading: a share as a ring, or a picture or two lines where there is no share. Drawn only when a value changes.
Item {
    id: face
    required property ControlSource source
    required property Theme theme
    required property int columns
    required property int rows
    // The control is filled with the accent, so what stands on it is dark
    property bool filled: false
    readonly property color ink: filled ? theme.colors.textOnAccent : theme.colors.text
    readonly property bool ringed: source.share >= 0
    readonly property color level: filled || source.alarm === 0 ? ink : source.alarm === 1 ? "#FFC36B" : "#FF7A6B"
    opacity: source.enabled ? 1 : 0.45

    component Ink: Glass.PanelText { theme: face.theme; color: face.ink }
    component Ring: Canvas {
        id: ring
        property real wide: 2.5
        // In whole percents, so a small change draws nothing
        readonly property real share: Math.round(Math.max(0, Math.min(1, face.source.share))*100)/100
        readonly property color level: face.level
        visible: face.ringed
        onShareChanged: requestPaint()
        onLevelChanged: requestPaint()
        onAvailableChanged: requestPaint()
        onPaint: {
            const c = getContext("2d"), r = (width-wide)/2
            c.reset()
            c.lineWidth = wide; c.lineCap = "round"
            c.strokeStyle = Qt.alpha(face.ink, 0.18)
            c.beginPath(); c.arc(width/2, height/2, r, 0, 2*Math.PI); c.stroke()
            if (share <= 0) return
            c.strokeStyle = level
            c.beginPath(); c.arc(width/2, height/2, r, -Math.PI/2, -Math.PI/2+2*Math.PI*share); c.stroke()
        }
    }
    component Mark: Item {
        id: mark
        property int size: 17
        implicitWidth: size; implicitHeight: size
        Glass.Symbol { anchors.centerIn: parent; visible: face.source.picture === ""; text: face.source.glyph; size: mark.size; color: face.ink }
        Sky.SkyIcon { anchors.centerIn: parent; visible: name !== ""; name: face.source.picture; size: mark.size+4 }
    }

    Loader {
        anchors.fill: parent
        sourceComponent: face.columns === 1 ? round : face.columns === 2 ? (face.rows === 1 ? brief : square) : face.rows > 1 ? broad : pill
    }
    Component {
        id: round
        Item {
            Ring { anchors { fill: parent; margins: 3 } }
            Mark { anchors.centerIn: parent; visible: face.source.picture === "" ; size: face.ringed ? 17 : 20 }
            Column {
                anchors.centerIn: parent
                visible: face.source.picture !== ""
                spacing: -2
                Mark { anchors.horizontalCenter: parent.horizontalCenter; size: 17 }
                Ink { anchors.horizontalCenter: parent.horizontalCenter; text: face.source.figure; size: 11; font.weight: Font.DemiBold }
            }
        }
    }
    Component {
        id: pill
        Item {
            RowLayout {
                anchors { fill: parent; leftMargin: 7; rightMargin: 12 }
                spacing: 8
                Item {
                    Layout.preferredWidth: 30; Layout.preferredHeight: 30
                    Rectangle { anchors.fill: parent; radius: 15; visible: !face.ringed && face.source.picture === ""; color: Qt.alpha("#ffffff", 0.09) }
                    Ring { anchors.fill: parent }
                    Mark { anchors.centerIn: parent; size: face.source.picture ? 24 : face.ringed ? 14 : 17 }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    spacing: 0
                    RowLayout {
                        spacing: 4
                        Ink { Layout.fillWidth: true; Layout.minimumWidth: 0; text: face.source.title; size: 12; font.weight: Font.DemiBold; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 10 }
                        Ink { visible: text !== ""; text: face.source.figure; size: 11; font.weight: Font.DemiBold; color: face.level }
                    }
                    Ink { Layout.fillWidth: true; visible: text !== ""; text: face.source.detail; size: 11; color: face.theme.colors.textSecondary; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 9 }
                }
            }
        }
    }
    // The picture and the figure, or the two lines
    Component {
        id: brief
        Item {
            RowLayout {
                anchors { fill: parent; leftMargin: 7; rightMargin: 8 }
                visible: face.source.lines.length === 0
                spacing: 6
                Item {
                    Layout.preferredWidth: 30; Layout.preferredHeight: 30
                    Rectangle { anchors.fill: parent; radius: 15; visible: !face.ringed && face.source.picture === ""; color: Qt.alpha("#ffffff", 0.09) }
                    Ring { anchors.fill: parent }
                    Mark { anchors.centerIn: parent; size: face.source.picture ? 24 : face.ringed ? 14 : 17 }
                }
                Ink { Layout.fillWidth: true; Layout.minimumWidth: 0; text: face.source.figure || "–"; size: 14; font.weight: Font.DemiBold; color: face.level; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 11 }
            }
            Column {
                anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
                visible: face.source.lines.length > 0
                Repeater {
                    model: face.source.lines
                    Row {
                        required property var modelData
                        spacing: 4
                        Glass.Symbol { anchors.verticalCenter: parent.verticalCenter; text: parent.modelData.glyph; size: 12; color: face.theme.colors.textSecondary }
                        Ink { width: 60; text: parent.modelData.text; size: 11; font.weight: Font.DemiBold }
                    }
                }
            }
        }
    }
    // Its name, the figure large, and what it means
    Component {
        id: broad
        Item {
            Ink {
                id: heading
                anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 14; rightMargin: 14; topMargin: 11 }
                text: face.source.title
                size: 12
                font.weight: Font.DemiBold
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 10
            }
            Item {
                id: side
                anchors { right: parent.right; bottom: parent.bottom; rightMargin: 13; bottomMargin: 12 }
                width: 46; height: 46
                Ring { anchors.fill: parent; wide: 4 }
                Mark { anchors.centerIn: parent; size: face.source.picture ? 40 : face.ringed ? 19 : 28 }
            }
            Ink {
                anchors { left: heading.left; right: side.left; rightMargin: 6; bottom: meaning.top }
                text: face.source.figure || "–"
                size: 24
                font.weight: Font.DemiBold
                color: face.level
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 14
            }
            Ink {
                id: meaning
                anchors { left: heading.left; right: side.left; rightMargin: 6; bottom: parent.bottom; bottomMargin: 11 }
                text: face.source.caption || face.source.detail
                size: 11
                color: face.theme.colors.textSecondary
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 10
            }
        }
    }
    Component {
        id: square
        Item {
            // The name stands on the same line in each, so squares side by side match
            Ink {
                id: caption
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 8; rightMargin: 8; bottomMargin: 9 }
                horizontalAlignment: Text.AlignHCenter
                text: face.source.caption || face.source.title
                size: 11
                font.weight: Font.DemiBold
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 10
            }
            Item {
                id: room
                anchors { left: parent.left; right: parent.right; top: parent.top; bottom: caption.top; topMargin: 8; bottomMargin: 3 }
                Ring {
                    anchors.centerIn: parent
                    width: Math.min(room.height, 58); height: width
                    wide: 4
                }
                Column {
                    anchors.centerIn: parent
                    visible: face.source.lines.length === 0
                    spacing: face.ringed ? -1 : 0
                    Mark { anchors.horizontalCenter: parent.horizontalCenter; size: face.source.picture ? 28 : face.ringed ? 14 : 24 }
                    Ink { anchors.horizontalCenter: parent.horizontalCenter; text: face.source.figure || "–"; size: face.ringed ? (text.length > 5 ? 10 : 13) : 16; font.weight: Font.DemiBold }
                }
                Column {
                    anchors.centerIn: parent
                    visible: face.source.lines.length > 0
                    spacing: 5
                    Repeater {
                        model: face.source.lines
                        Row {
                            required property var modelData
                            spacing: 4
                            Glass.Symbol { anchors.verticalCenter: parent.verticalCenter; text: parent.modelData.glyph; size: 15; color: face.theme.colors.textSecondary }
                            Ink { width: 56; text: parent.modelData.text; size: 12; font.weight: Font.DemiBold }
                        }
                    }
                }
            }
        }
    }
}
