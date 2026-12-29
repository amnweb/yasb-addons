import QtQuick
import QtQuick.Layouts
import Yasb.Themes

// Collapsible settings card: icon tile, title, summary and chevron
Rectangle {
    id: card
    required property Theme theme
    property string icon
    property string title
    property string summary
    property bool open: false
    default property alias content: body.data

    Layout.fillWidth: true
    implicitHeight: 62 + (open ? body.implicitHeight + 8 : 0)
    radius: 14
    clip: true
    color: theme.colors.card
    border.width: 1
    border.color: open ? Qt.alpha(theme.colors.accent, 0.25) : theme.colors.cardBorder
    Behavior on implicitHeight { NumberAnimation { duration: ControlBus.motionSpatialDuration; easing.type: Easing.OutCubic } }

    Rectangle {
        x: 14; y: 13; width: 36; height: 36; radius: 10
        color: Qt.alpha(card.theme.colors.accent, 0.10)
        SbGlyph { anchors.centerIn: parent; theme: card.theme; text: card.icon; color: card.theme.colors.accent; font.pixelSize: 19 }
    }
    Column {
        x: 62; y: 13; spacing: 2
        Text { text: card.title; color: card.theme.colors.text; font.family: card.theme.popup.font.family; font.pixelSize: 15; font.weight: Font.DemiBold }
        Text { text: card.summary; color: card.theme.colors.textTertiary; font.family: card.theme.popup.font.family; font.pixelSize: 12 }
    }
    SbGlyph {
        x: card.width - 36; y: 22
        theme: card.theme
        text: card.open ? "expand_less" : "expand_more"
        color: card.theme.colors.textSecondary
        font.pixelSize: 18
    }
    MouseArea { width: parent.width; height: 62; cursorShape: Qt.PointingHandCursor; onClicked: card.open = !card.open }

    ColumnLayout {
        id: body
        x: 56; y: 62
        width: card.width - 74
        visible: card.implicitHeight > 62
        spacing: 0
    }
}
