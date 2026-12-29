import QtQuick
import QtQuick.Layouts
import Yasb.Themes
import "../themes" as Themes

Rectangle {
    id: badge

    required property Theme theme
    required property string glyph
    required property string text
    property color tone: theme.colors.accent
    readonly property color ink: (theme as Themes.FelidbarTheme)?.readableText(tone, color) ?? tone

    Layout.fillWidth: true
    implicitWidth: row.implicitWidth + 14
    implicitHeight: row.implicitHeight + 6
    radius: height / 2
    color: Qt.tint(theme.popup.background, Qt.alpha(tone, 0.16))

    RowLayout {
        id: row

        anchors.fill: parent
        anchors.leftMargin: 7
        anchors.rightMargin: 7
        spacing: 5

        Text {
            visible: badge.glyph !== ""
            text: badge.glyph
            font.family: badge.theme.popup.iconFont.family
            font.pixelSize: 15
            color: badge.ink
            Accessible.ignored: true
        }

        Text {
            Layout.fillWidth: true
            text: badge.text
            textFormat: Text.PlainText
            color: badge.ink
            font.family: badge.theme.popup.font.family
            font.pixelSize: 12
            elide: Text.ElideRight
        }
    }
}
