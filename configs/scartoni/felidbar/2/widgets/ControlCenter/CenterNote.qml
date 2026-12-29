pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

Text {
    required property var settings
    textFormat: Text.PlainText
    Layout.fillWidth: true
    wrapMode: Text.Wrap
    color: settings.popupSecondaryTextColor
    font: settings.popupSmallFont
}
