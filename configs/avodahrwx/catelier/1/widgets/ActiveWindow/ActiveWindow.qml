import QtQuick
import Yasb.Widgets
import "../../lib"

// YASB's ActiveWindow at Catelier's first level, showing the window on this bar's monitor. Taboret cuts the pill off
// before the time, so the title has room for 48 characters
ActiveWindow {
    id: activeWindow

    settings {
        maxLength: 48
        monitorExclusive: true
        showIcon: true
    }

    CatelierTooltip {
        bar: activeWindow.bar
        text: activeWindow.tracker.window.app_name || activeWindow.tracker.window.process?.name || ""
    }
}
