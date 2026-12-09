// Orrery launch: YASB's own Quick Launch, centred across the bar. Quick Launch places its icon at the start of the
// space it gets, which is off centre on a bar at the left or right edge; here it gets only its icon's size, in the
// middle. It keeps every option and update of YASB's Quick Launch: set them with yasbc addons install QuickLaunch.
import QtQuick
import Yasb.Bar
import Yasb.Widgets as Builtin

Item {
    id: root

    required property BarBase bar

    implicitWidth: launcher.implicitWidth
    implicitHeight: launcher.implicitHeight

    Builtin.QuickLaunch {
        id: launcher

        bar: root.bar
        anchors.centerIn: parent
        width: implicitWidth
        height: implicitHeight
    }
}
