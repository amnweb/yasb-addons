import QtQuick
import "../avodahrwx.drives" as Addon

// The Drives widget (github.com/avodahrwx/yasb-addons-drives) at Catelier's third level, as the other metrics are. A
// warning or critical reading still takes the warning or critical color. Updating the addon leaves this file alone
Addon.Drives {
    settings {
        textColor: theme.colors.textTertiary
    }
}
