import QtQuick
import Yasb
import "SharedData.js" as Shared

// A JSON file in the widget's data folder that the widget keeps on every screen
QtObject {
    id: store
    required property string path
    // Turns whatever the file holds into a usable value
    property var clean: value => value
    property var value: clean(null)
    // The file is written once the value rests this long
    property int rest: 0

    function set(next) {
        Shared.share(path, clean(next))
        if (rest > 0) saveLater.restart()
        else save()
    }
    function save() {
        saveLater.stop()
        if (path) FileStore.write(path, JSON.stringify(value, null, 2))
    }
    // Reminders and sounds come from the widget of one screen only
    function leads(): bool { return Shared.first(path) === store }

    readonly property Timer saveLater: Timer { interval: store.rest; onTriggered: store.save() }
    Component.onCompleted: {
        const text = path ? FileStore.read(path) : ""
        const read = Shared.read(text)
        // What cannot be read is kept beside the file, the next change would write over it
        if (read.damaged) FileStore.write(path + ".damaged", text)
        value = clean(read.value)
        Shared.join(path, store)
    }
    Component.onDestruction: {
        if (saveLater.running) save()
        Shared.leave(path, store)
    }
}
