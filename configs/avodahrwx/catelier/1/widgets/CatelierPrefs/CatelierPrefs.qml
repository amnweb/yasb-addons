import QtQuick
import "../avodahrwx.prefs" as Addon

// The Prefs widget (github.com/avodahrwx/yasb-addons-prefs) with Catelier's title. Its entries come from the addons on
// the bar: the Purrlescence theme brings its flavor, accent, translucency, corners, spacing and bar border. To list
// entries of your own first, set items here, as Prefs' AUTHORS.md describes. Updating the addon leaves this file alone
Addon.Prefs {
    // A click opens a popup or menu, so the Taboret layout highlights it while the pointer is over it
    readonly property bool hoverHighlight: true

    settings {
        title: qsTr("Catelier")
        tooltip: qsTr("Catelier settings")
    }
}
