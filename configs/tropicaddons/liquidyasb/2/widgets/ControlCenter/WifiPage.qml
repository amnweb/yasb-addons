pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQml.Models
import Yasb.Common
import Yasb.Themes
import "../_optical" as Glass
import "../_optical/LiquidStrings.js" as Strings

ColumnLayout {
    id: page
    required property Theme theme
    // The native provider is supplied by ControlCenter. Tests can supply a
    // pure-QML fixture instead, with no access to the actual network.
    required property var wifi
    required property var primary
    required property bool pageActive
    required property string iconFamily
    required property bool roundedIcons
    property bool systemReducedMotion: false
    signal back()
    signal openSettings(string url)
    spacing: 8
    property string selectedSsid: ""
    property bool selectedSecured: false
    property bool selectedKnown: false
    property bool selectedAuto: false
    property bool selectedConnected: false
    property bool retryPassword: false
    property string lastError: ""
    property int networkRevision: 0
    readonly property bool canDisconnectSelected: {
        // Re-evaluate when native model roles/rows change, not just on SSID selection.
        const revision = networkRevision
        return disconnectMatches(liveNetwork(selectedSsid))
    }
    readonly property bool needsPassword: selectedSecured && (!selectedKnown || retryPassword)
    readonly property bool canOperate: pageActive && wifi.available && wifi.enabled && !wifi.connecting && lastError !== "accessDenied"
    readonly property string message: {
        if (wifi.scanning) return Strings.tr("Searching for networks…")
        if (lastError === "accessDenied") return Strings.tr("Allow location access in Windows to see Wi-Fi networks.")
        if (!wifi.available) return Strings.tr("No Wi-Fi adapter detected")
        if (!wifi.enabled) return Strings.tr("Wi-Fi is off")
        if (wifi.networks.count === 0) return Strings.tr("No Wi-Fi networks found")
        return ""
    }
    function connectionStatus(connectivity) {
        switch (connectivity) {
        case "internet": return Strings.tr("Connected")
        case "local": return Strings.tr("Local network only")
        case "constrained": return Strings.tr("Sign-in required")
        case "none": return Strings.tr("Not connected")
        default: return Strings.tr("Unknown")
        }
    }
    function errorText(code) {
        switch (code) {
        case "accessDenied": return ""
        case "scanFailed": return Strings.tr("Could not search for networks")
        case "radioDenied": return Strings.tr("Could not change Wi-Fi state")
        case "connectFailed": return Strings.tr("Could not connect")
        case "invalidCredential": return Strings.tr("Wrong password")
        case "networkNotAvailable": return Strings.tr("Network not available")
        case "timeout": return Strings.tr("Connection timed out")
        case "accessRevoked": return Strings.tr("Wi-Fi access revoked")
        case "unsupportedAuthenticationProtocol": return Strings.tr("Unsupported network security")
        default: return code ? Strings.tr("Wi-Fi operation failed") : ""
        }
    }
    function clearSelection() {
        password.clear()
        selectedSsid = ""
        selectedSecured = false
        selectedKnown = false
        selectedAuto = false
        selectedConnected = false
        retryPassword = false
    }
    // DelegateModel exposes current roles for every row, including offscreen rows.
    // The native disconnect operation accepts no network identity. Reject ambiguous
    // or stale snapshots and require the independent primary connection to agree.
    function liveNetwork(ssid) {
        if (!ssid) return null
        let found = null
        for (let i = 0; i < networkModel.items.count; ++i) {
            const data = networkModel.items.get(i).model
            if (!data.hidden && data.ssid === ssid) {
                if (found !== null) return null
                found = {ssid: data.ssid, connected: data.connected, secured: data.secured,
                         known: data.known, autoConnect: data.autoConnect}
            }
        }
        return found
    }
    function primaryMatches(ssid) {
        return !!primary && primary.kind === "wifi" && primary.ssid === ssid && primary.connectivity !== "none"
    }
    function disconnectMatches(row) {
        if (!selectedConnected || !row || !row.connected || !primaryMatches(selectedSsid)) return false
        // An unscoped native command is safe only for one unambiguous association.
        let connectedCount = 0
        for (let i = 0; i < networkModel.items.count; ++i)
            if (networkModel.items.get(i).model.connected) connectedCount++
        return connectedCount === 1
    }
    function connectMatches(row) {
        return !selectedConnected && !!row && !row.connected && !primaryMatches(selectedSsid)
            && selectedSecured === row.secured && selectedKnown === row.known
    }
    function validateSelection() {
        if (!selectedSsid) return
        if (!pageActive || !wifi.available || !wifi.enabled || lastError === "accessDenied") {
            clearSelection()
            return
        }
        if (wifi.connecting) return
        const row = liveNetwork(selectedSsid)
        if (selectedConnected) {
            // A secondary Wi-Fi connection can be displayed under Ethernet, but
            // only Windows Settings can act when the primary identity is unknown.
            if (!row || !row.connected || (primary.kind !== "ethernet" && !primaryMatches(selectedSsid)))
                clearSelection()
        } else if (!connectMatches(row)) {
            clearSelection()
        }
    }
    function modelUpdated() {
        networkRevision++
        // DelegateModel receives model signals too. Check after it has applied them.
        Qt.callLater(page.validateSelection)
    }
    function chooseRow(ssid) {
        if (!canOperate) return
        const row = liveNetwork(ssid)
        if (!row) { clearSelection(); return }
        if (row.connected) {
            clearSelection()
            selectedSsid = row.ssid
            selectedKnown = row.known
            selectedConnected = true
            validateSelection()
        } else selectNetwork(row.ssid, row.secured, row.known, row.autoConnect)
    }
    function selectNetwork(ssid, secured, known, autoConnect) {
        if (!canOperate || !ssid) return
        const row = liveNetwork(ssid)
        if (!row || row.connected || primaryMatches(ssid) || row.secured !== secured || row.known !== known) {
            clearSelection()
            return
        }
        clearSelection()
        lastError = ""
        selectedSsid = ssid
        selectedSecured = secured
        selectedKnown = known
        selectedAuto = row.known && row.autoConnect
        if (needsPassword) Qt.callLater(() => { if (page.pageActive && page.needsPassword) password.forceActiveFocus() })
    }
    function submit() {
        if (!canOperate || !selectedSsid || (needsPassword && password.text.length === 0)) return
        const row = liveNetwork(selectedSsid)
        if (!connectMatches(row)) { clearSelection(); return }
        // The current profile policy can change independently in Windows.
        selectedAuto = row.known && row.autoConnect
        lastError = ""
        // The password exists only in the masked field and the explicit
        // connect call. Windows manages saved profiles. Never save or log it.
        wifi.connectTo(selectedSsid, needsPassword ? password.text : "", selectedAuto)
        password.clear()
    }
    function disconnectSelected() {
        if (!canOperate || !selectedConnected) return
        const row = liveNetwork(selectedSsid)
        if (disconnectMatches(row)) {
            wifi.disconnectNetwork()
            clearSelection()
        } else if (row && row.connected && (primary.kind === "ethernet" || primaryMatches(selectedSsid))) {
            // Secondary or multiple associated WLANs: native API cannot target one.
            clearSelection()
            openSettings("ms-settings:network-wifi")
        } else clearSelection()
    }
    function scanNow() {
        if (!pageActive || !wifi.available || !wifi.enabled || wifi.scanning || wifi.connecting) return
        lastError = ""
        clearSelection()
        wifi.scan()
    }
    onPageActiveChanged: {
        clearSelection()
        lastError = pageActive ? wifi.error : ""
    }
    Connections {
        target: page.wifi
        function onStateChanged() {
            if (!page.pageActive) return
            if (page.wifi.error) {
                page.lastError = page.wifi.error
                if (page.lastError === "invalidCredential" && page.selectedSecured) {
                    page.retryPassword = true
                    password.clear()
                    Qt.callLater(() => { if (page.pageActive && page.needsPassword) password.forceActiveFocus() })
                }
            }
            page.validateSelection()
        }
    }
    Connections {
        target: page.wifi.networks
        function onCountChanged() { page.modelUpdated() }
        function onDataChanged() { page.modelUpdated() }
        function onModelReset() { page.modelUpdated() }
        function onRowsRemoved() { page.modelUpdated() }
        function onRowsInserted() { page.modelUpdated() }
        function onLayoutChanged() { page.modelUpdated() }
    }
    onPrimaryChanged: validateSelection()
    RowLayout {
        Layout.fillWidth: true; Layout.preferredHeight: 36; spacing: 8
        Glass.GlassAction {
            systemReducedMotion: page.systemReducedMotion
            Layout.preferredWidth: 36; Layout.preferredHeight: 36
            textColor: page.theme.colors.text
            contentItem: Text {
                text: page.roundedIcons ? "\ue5c4" : "\ue72b"
                font.family: page.iconFamily; font.pixelSize: 17; color: page.theme.colors.text
                horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
            }
            Accessible.name: Strings.tr("Back"); onClicked: page.back()
        }
        Label {
            Layout.fillWidth: true
            text: Strings.tr("Wi-Fi"); color: page.theme.colors.text; font.pixelSize: 16; font.weight: Font.DemiBold
        }
        Switch {
            leftPadding: 0; rightPadding: 0
            Layout.preferredWidth: indicator.width
            Layout.alignment: Qt.AlignVCenter
            checked: page.wifi.enabled
            enabled: page.pageActive && page.wifi.available && !page.wifi.connecting
            Accessible.name: Strings.tr("Wi-Fi")
            onToggled: {
                if (page.pageActive && page.wifi.available && !page.wifi.connecting) {
                    page.lastError = ""
                    page.clearSelection()
                    page.wifi.setEnabled(checked)
                }
                checked = Qt.binding(() => page.wifi.enabled)
            }
        }
    }
    Rectangle {
        Layout.fillWidth: true
        visible: page.primary.kind === "ethernet" || (page.primary.kind !== "wifi" && page.primary.kind !== "none")
        implicitHeight: 56; radius: 14; color: Qt.alpha("#ffffff", 0.05)
        border.width: 1; border.color: Qt.alpha("#ffffff", 0.10)
        RowLayout {
            anchors.fill: parent; anchors.margins: 10; spacing: 8
            Text { text: page.roundedIcons ? "\ueb2f" : "\ue839"; font.family: page.iconFamily; font.pixelSize: 19; color: page.theme.colors.text }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 2
                Label { Layout.fillWidth: true; text: Strings.tr("Primary: %1").arg(page.primary.kind === "ethernet" ? "Ethernet" : (page.primary.name || Strings.tr("Network"))); textFormat: Text.PlainText; elide: Text.ElideRight; font.pixelSize: 13; color: page.theme.colors.text }
                Label { Layout.fillWidth: true; text: page.connectionStatus(page.primary.connectivity); elide: Text.ElideRight; font.pixelSize: 11; color: page.theme.colors.textSecondary }
            }
        }
    }
    Label {
        Layout.fillWidth: true
        visible: page.primary.kind === "wifi" && !page.primary.ssid
        text: Strings.tr("Primary: %1").arg(Strings.tr("Wi-Fi")) + " · " + page.connectionStatus(page.primary.connectivity)
        wrapMode: Text.WordWrap; color: page.theme.colors.textSecondary; font.pixelSize: 12
    }
    LoadingLine { Layout.fillWidth: true; running: page.pageActive && (page.wifi.scanning || page.wifi.connecting); trackColor: page.theme.colors.divider }
    Label {
        Layout.fillWidth: true; visible: text.length > 0
        text: page.message; wrapMode: Text.WordWrap; color: page.theme.colors.textSecondary; font.pixelSize: 12
    }
    Label {
        Layout.fillWidth: true; visible: text.length > 0
        text: page.errorText(page.lastError); wrapMode: Text.WordWrap; color: page.theme.colors.critical; font.pixelSize: 11
    }
    ListView {
        id: networks
        Layout.fillWidth: true
        Layout.preferredHeight: visible ? Math.min(224, Math.max(0, count*58-4)) : 0
        visible: page.wifi.available && page.wifi.enabled && count > 0 && page.lastError !== "accessDenied"
        clip: true; spacing: 4; boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar {}
        model: DelegateModel {
            id: networkModel
            model: page.wifi.networks
            delegate: Glass.GlassAction {
                systemReducedMotion: page.systemReducedMotion
                id: row
                required property string ssid
                required property int quality
                required property bool hidden
                required property bool secured
                required property bool known
                required property bool autoConnect
                required property bool connected
                readonly property bool joining: page.wifi.connecting && page.wifi.connectingTo === ssid && !hidden
                width: ListView.view.width; height: 54; opticalCornerRadius: 14
                checked: connected || (page.selectedSsid !== "" && page.selectedSsid === ssid)
                textColor: page.theme.colors.text
                enabled: page.pageActive && !page.wifi.connecting
                Accessible.name: (hidden ? Strings.tr("Hidden network") : ssid) + ", " + (connected ? Strings.tr("Connected") : secured ? Strings.tr("Secured") : Strings.tr("Open network")) + ", " + Strings.tr("%1%").arg(quality)
                contentItem: RowLayout {
                    spacing: 8
                    Text {
                        text: page.roundedIcons ? (row.secured ? "\ue4d2" : "\ue63e") : "\ue701"
                        font.family: page.iconFamily; font.pixelSize: 18; color: page.theme.colors.text
                    }
                    ColumnLayout {
                        Layout.fillWidth: true; Layout.minimumWidth: 0; spacing: 2
                        Label {
                            Layout.fillWidth: true; text: row.hidden ? Strings.tr("Hidden network") : row.ssid
                            textFormat: Text.PlainText; elide: Text.ElideRight; font.pixelSize: 13; color: page.theme.colors.text
                        }
                        Label {
                            Layout.fillWidth: true; text: (row.joining ? Strings.tr("Connecting…") : row.connected ? Strings.tr("Connected") : row.known ? Strings.tr("Saved") : row.secured ? Strings.tr("Secured") : Strings.tr("Open network"))
                            font.pixelSize: 11; color: page.theme.colors.textSecondary; elide: Text.ElideRight
                        }
                    }
                    Label { text: Strings.tr("%1%").arg(Math.max(0,Math.min(100,row.quality))); font.pixelSize: 11; color: page.theme.colors.textSecondary }
                }
                onClicked: {
                    if (row.hidden) page.openSettings("ms-settings:network-wifi")
                    else page.chooseRow(row.ssid)
                }
            }
        }
    }
    Rectangle {
        Layout.fillWidth: true
        visible: page.selectedSsid !== ""
        implicitHeight: config.implicitHeight+20
        radius: 14; color: Qt.alpha("#ffffff",0.065); border.width: 1; border.color: Qt.alpha("#ffffff",0.10)
        ColumnLayout {
            id: config
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 10; spacing: 7
            Label { Layout.fillWidth: true; text: page.selectedSsid; textFormat: Text.PlainText; elide: Text.ElideRight; font.weight: Font.DemiBold; color: page.theme.colors.text }
            TextField {
                id: password
                Layout.fillWidth: true; visible: page.needsPassword; enabled: page.canOperate
                placeholderText: Strings.tr("Password"); Accessible.name: Strings.tr("Password")
                echoMode: TextInput.Password
                selectByMouse: true
                inputMethodHints: Qt.ImhHiddenText | Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                onAccepted: page.submit()
            }
            RowLayout {
                Layout.fillWidth: true
                Glass.GlassAction {
                    systemReducedMotion: page.systemReducedMotion
                    Layout.fillWidth: true; text: Strings.tr("Cancel"); textColor: page.theme.colors.text
                    onClicked: page.clearSelection()
                }
                Glass.GlassAction {
                    systemReducedMotion: page.systemReducedMotion
                    Layout.fillWidth: true
                    readonly property bool connected: page.selectedConnected
                    text: connected ? (page.canDisconnectSelected ? Strings.tr("Disconnect") : Strings.tr("Windows settings")) : page.wifi.connecting ? Strings.tr("Joining…") : Strings.tr("Connect")
                    Accessible.name: connected ? (page.canDisconnectSelected ? Strings.tr("Disconnect") : Strings.tr("Windows settings")) : page.wifi.connecting ? Strings.tr("Connecting…") : Strings.tr("Connect")
                    textColor: page.theme.colors.text; primary: true
                    enabled: page.canOperate && (connected || !page.needsPassword || password.text.length > 0)
                    onClicked: {
                        if (!page.canOperate) return
                        if (connected) page.disconnectSelected()
                        else page.submit()
                    }
                }
            }
        }
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Glass.GlassAction {
            systemReducedMotion: page.systemReducedMotion
            Layout.fillWidth: true; Layout.minimumWidth: 0; Layout.preferredWidth: 1
            text: Strings.tr("Scan"); textColor: page.theme.colors.text
            enabled: page.pageActive && page.wifi.available && page.wifi.enabled && !page.wifi.scanning && !page.wifi.connecting
            onClicked: page.scanNow()
        }
        Glass.GlassAction {
            systemReducedMotion: page.systemReducedMotion
            Layout.fillWidth: true; Layout.minimumWidth: 0; Layout.preferredWidth: 1
            text: Strings.tr("Settings"); textColor: page.theme.colors.text
            Accessible.name: Strings.tr("Network settings")
            onClicked: page.openSettings(page.lastError === "accessDenied" ? "ms-settings:privacy-location" : page.wifi.available ? "ms-settings:network-wifi" : "ms-settings:network-advancedsettings")
        }
    }
}
