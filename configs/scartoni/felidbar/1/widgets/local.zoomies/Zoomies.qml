pragma ComponentBehavior: Bound

// Zoomies v1 by markox92, adapted for Felidbar's accent and horizontal/vertical bars.
// https://github.com/amnweb/yasb-addons/tree/main/widgets/markox92/zoomies

import QtQml
import QtQuick
import QtQuick.Controls.impl
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes

Item {
    id: root

    component Settings: QtObject {
        required property Theme theme

        // Run faster when the CPU is busy; false for a steady pace
        property bool followCpu: true
        // Milliseconds each picture shows at the steady pace
        property int frameDuration: 100
        // How tall the animal is
        property int size: theme.bar.iconFont.pixelSize
        property color color: theme.colors.accent
    }

    required property BarBase bar
    readonly property Settings settings: Settings {
        theme: root.bar.theme
    }

    readonly property var animals: [
        { name: "cat", frames: 5 },
        { name: "dog", frames: 8 },
        { name: "horse", frames: 6 },
        { name: "parrot", frames: 10 }
    ]
    readonly property string file: dataFolder.file("animal.txt")
    readonly property string savedAnimal: FileStore.read(file)
    property int current: Math.max(0, animals.findIndex(animal => animal.name === savedAnimal))
    readonly property var animal: animals[current]
    property int frame: 0

    readonly property bool running: visible && (Window.window?.visible ?? false)
    property real cpuLoad: 0
    // 200 ms on a quiet PC, down to 25 ms at full load
    readonly property int frameDuration: settings.followCpu ? Math.min(200, 2500 / Math.max(1, cpuLoad)) : settings.frameDuration

    function nextAnimal() {
        frame = 0
        current = (current + 1) % animals.length
        FileStore.write(file, animal.name)
    }

    // The widest picture is 58 by 36, so the bar's other widgets stay put when the animal changes
    implicitWidth: Math.ceil(implicitHeight * 58 / 36)
    implicitHeight: bar.vertical ? Math.min(15, settings.size) : settings.size

    DataFolder {
        id: dataFolder
    }

    Instantiator {
        active: root.settings.followCpu && root.running

        delegate: CpuMonitor {
            updateInterval: 2000
            onDataChanged: root.cpuLoad = data.percent.total
        }
    }

    Timer {
        interval: root.frameDuration
        repeat: true
        running: root.running
        onTriggered: root.frame = (root.frame + 1) % root.animal.frames
    }

    Repeater {
        model: root.animal.frames

        delegate: IconImage {
            required property int index

            anchors.centerIn: parent
            sourceSize.height: root.implicitHeight
            visible: index === root.frame
            source: Qt.resolvedUrl(`images/${root.animal.name}_${index}.svg`)
            color: root.settings.color
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.nextAnimal()
    }
}
