import QtQuick

// A pill button; filled for the main action
Rectangle {
    id: pill

    required property var guide
    property string label
    property string glyph
    property bool filled: false
    // Behind it while not filled; on a card, fieldColor
    property color restColor: pill.guide.cardColor
    signal clicked

    implicitWidth: pillRow.implicitWidth + 28
    implicitHeight: 36
    radius: height / 2
    color: filled ? pill.guide.accentColor : pillHover.hovered ? pill.guide.hoverColor : restColor
    opacity: enabled ? 1 : 0.5
    scale: pillTap.pressed ? 0.95 : 1

    Behavior on color {
        ColorAnimation { duration: 160 }
    }
    Behavior on scale {
        NumberAnimation { duration: 120 }
    }

    Row {
        id: pillRow

        anchors.centerIn: parent
        spacing: 6

        GuideGlyph {
            guide: pill.guide
            visible: pill.glyph !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: pill.glyph
            color: pill.filled ? pill.guide.textOnAccentColor : pill.guide.textColor
            font.pixelSize: 16
        }
        GuideText {
            guide: pill.guide
            anchors.verticalCenter: parent.verticalCenter
            text: pill.label
            color: pill.filled ? pill.guide.textOnAccentColor : pill.guide.textColor
            font.weight: 600
            wrapMode: Text.NoWrap
        }
    }

    HoverHandler {
        id: pillHover
        cursorShape: Qt.PointingHandCursor
    }
    TapHandler {
        id: pillTap
        onTapped: pill.clicked()
    }
}
