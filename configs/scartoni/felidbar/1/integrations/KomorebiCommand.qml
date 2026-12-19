import QtQuick
import Yasb

Process {
    property var args: []

    readonly property string executable: {
        const override = "%KOMOREBIC_PATH%"
        const standard = "%ProgramFiles%/komorebi/bin/komorebic.exe"
        if (FileStore.exists(override))
            return FileStore.resolve(override)
        if (FileStore.exists(standard))
            return FileStore.resolve(standard)
        return "komorebic.exe"
    }

    command: args.length > 0 ? [executable, ...args] : []
}
