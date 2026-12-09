// Shows a LibreHardwareMonitor sensor on the bar as [icon] [value].
// A click opens a popup that graphs up to four sensors. The gear button there opens the sensor setup.
// LibreHardwareMonitor must run with Options > Remote Web Server enabled.
//
// For more than one on the bar, give each a folder of its own, so each keeps its own setup.
// You can copy this folder, rename the file to match (LHM2\LHM2.qml) and delete the copy's manifest.json.
//
// Or make a wrapper folder and file (e.g. LHM_cputemp/LHM_cputemp.qml):
//
// import Yasb.Common
// import "../video-nomad.lhm"
// LHM {
//     dataFolder: DataFolder {}
// }
//
// Then add the folder's name to config.yaml.

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Shapes
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "store"

Item {
    id: lhm

    component Settings: QtObject {
        required property Theme theme

        // These sensors apply until a setup is saved from the popup.
        // The sensor's ID, found as "SensorId" in http://localhost:8085/data.json
        property string sensorId: ""
        // The sensor's name on its card in the popup
        property string sensorName: "Sensor"
        // Up to three more sensors for the popup. Each may also set its own unit and precision:
        // [{ name: "GPU temp", sensorId: "/gpu-nvidia/0/temperature/0" }, { name: "Fan", sensorId: "...", unit: " RPM", precision: 0 }]
        property var popupSensors: []
        property int updateInterval: 2000
        // Decimal places of every value. -1 uses LibreHardwareMonitor's own, such as 3 for voltages.
        property int precision: -1
        // The unit after the bar sensor's value. "auto" uses LibreHardwareMonitor's unit (°C, %, W...), and "" shows none.
        property string unit: "auto"

        property string serverHost: "localhost"
        property int serverPort: 8085
        property string serverUsername: ""
        property string serverPassword: ""

        // Text shown instead of a value when something goes wrong
        property string sensorIdErrorLabel: "N/A"
        property string connectionErrorLabel: "N/A"
        property string authErrorLabel: "Auth failed"
        // Text shown on the bar until a sensor is chosen
        property string setupLabel: "Set up"

        // The glyph before the value, drawn in iconFont and the text colour. "" shows none.
        // An icon saved from the setup page replaces it.
        property string icon: "\uf211"
        property int iconSize: theme.bar.iconFont.pixelSize
        // Bar text uses the theme's colour and the bar's font. Parts set in font replace the bar's.
        property color textColor: theme.colors.text
        property font font
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes

        // Popup colours and sizes follow the theme unless set here
        property string popupTitle: "Sensors"
        property string setupTitle: "Choose sensors"
        property int popupWidth: 400
        property color graphColor: theme.colors.accent
        // Draws square grid lines behind the graph
        property bool graphGrid: true
        property color popupColor: theme.popup.background
        property color popupBorderColor: theme.popup.border
        property color popupTextColor: theme.colors.text
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color popupTertiaryTextColor: theme.colors.textTertiary
        property color popupDividerColor: theme.colors.divider
        property color popupCardColor: theme.colors.card
        property color popupCardBorderColor: theme.colors.cardBorder
        property real popupRadius: theme.popup.radius
        property real popupGap: theme.popup.gap
        property int popupOpenDuration: theme.popup.openDuration
        property int popupCloseDuration: theme.popup.closeDuration
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 13
        property font popupSmallFont
        popupSmallFont.family: theme.popup.font.family
        popupSmallFont.pixelSize: 12
        property font popupTitleFont
        popupTitleFont.family: theme.popup.font.family
        popupTitleFont.pixelSize: 16
        popupTitleFont.weight: 600
        // The value under each sensor's name
        property font valueFont
        valueFont.family: theme.popup.font.family
        valueFont.pixelSize: 20
        valueFont.weight: 700
        // Glyphs of the popup's buttons
        property string pinIcon: "\ue840"
        property string unpinIcon: "\ue77a"
        property string setupIcon: "\ue713"
        property string removeIcon: "\ue711"
        property string moveUpIcon: "\ue70e"
        property font popupIconFont
        popupIconFont.family: theme.popup.iconFont.family
        popupIconFont.weight: theme.popup.iconFont.weight
        popupIconFont.variableAxes: theme.popup.iconFont.variableAxes
        popupIconFont.pixelSize: 14
    }

    // A glyph button for the popup
    component IconButton: Item {
        id: button

        property string glyph
        property string accessibleName
        property color color
        property font font
        property bool active: true

        signal activated

        implicitWidth: 28
        implicitHeight: 28
        Accessible.role: Accessible.Button
        Accessible.name: accessibleName
        Accessible.onPressAction: activated()

        Text {
            anchors.centerIn: parent
            text: button.glyph
            color: button.color
            opacity: button.active ? 1 : 0.6
            font: button.font
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: button.activated()
        }
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: lhm.theme
    }

    // The folder for the saved setup. A wrapper sets its own, so each wrapper keeps a separate setup.
    property DataFolder dataFolder: DataFolder {}
    readonly property string setupFile: dataFolder.file("sensors.json")
    // The setup saved from the popup, or null
    readonly property var saved: LhmStore.setups[setupFile] ?? null

    // The bar's sensor comes first, then the popup's
    readonly property var sensors: (saved?.sensors ?? [
        { name: settings.sensorName, sensorId: settings.sensorId },
        ...settings.popupSensors
    ]).filter(sensor => sensor.sensorId).slice(0, 4)
    readonly property string icon: saved ? iconText(saved.icon ?? "") : settings.icon
    // One entry per sensor: { text, unit, history }. The array is replaced whole so bindings update.
    property var readings: []
    // Maps a sensor's index to its pending request: { xhr, started }
    property var requests: ({})
    property int selected: 0
    // The sensor the graph shows
    readonly property int shownIndex: Math.min(selected, sensors.length - 1)
    readonly property string edge: bar.edge

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    // Turns Character Map escapes such as \ueea1 into characters. Two escapes in a row make an emoji.
    // Other text stays as typed.
    function iconText(code: string): string {
        return code.trim().replace(/\\u([0-9a-f]{4})/gi, (match, hex) => String.fromCharCode(parseInt(hex, 16)))
    }

    // Writes each character outside printable ASCII as its escape, for the icon field
    function iconCode(text: string): string {
        return text.replace(/[^\x20-\x7e]/g, unit => `\\u${unit.charCodeAt(0).toString(16).padStart(4, "0")}`)
    }

    function authorize(xhr: var) {
        if (settings.serverUsername !== "" || settings.serverPassword !== "")
            xhr.setRequestHeader("Authorization", `Basic ${Qt.btoa(`${settings.serverUsername}:${settings.serverPassword}`)}`)
    }

    // data.json is a tree of computer, hardware, group and sensor. Sensors are the nodes with a SensorId.
    // QML's JavaScript has no Array.flatMap, so this uses a loop.
    function flatten(node: var, path: var, into: var): var {
        if (node.SensorId)
            into.push({ sensorId: node.SensorId, name: node.Text, path: path.slice(2).join(" › "), value: node.Value })
        for (const child of node.Children ?? [])
            flatten(child, [...path, node.Text], into)
        return into
    }

    function poll() {
        for (let index = 0; index < sensors.length; ++index)
            pollSensor(index)
    }

    function pollSensor(index: int) {
        // Each sensor has one request at a time. A request that hangs too long counts as a connection error.
        const pending = requests[index]
        if (pending) {
            if (Date.now() - pending.started < Math.max(5000, 2 * settings.updateInterval))
                return
            requests[index] = null
            pending.xhr.abort()
            setReading(index, settings.connectionErrorLabel)
        }

        const xhr = new XMLHttpRequest()
        const entry = { xhr: xhr, started: Date.now() }
        // restart() replaces requests, so replies to older requests are dropped
        const owner = requests
        owner[index] = entry
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE || owner !== requests || owner[index] !== entry)
                return
            owner[index] = null
            handleReply(index, xhr)
        }
        xhr.open("POST", `http://${settings.serverHost}:${settings.serverPort}/Sensor?action=Get&id=${encodeURIComponent(sensors[index].sensorId)}`)
        xhr.setRequestHeader("Content-Type", "application/x-www-form-urlencoded")
        authorize(xhr)
        xhr.send("")
    }

    function handleReply(index: int, xhr: var) {
        if (xhr.status === 401) {
            setReading(index, settings.authErrorLabel)
            return
        }
        if (xhr.status !== 200) {
            setReading(index, settings.connectionErrorLabel)
            return
        }
        let data
        try {
            data = JSON.parse(xhr.responseText)
        } catch (e) {
            setReading(index, settings.connectionErrorLabel)
            return
        }
        if (data.result !== "ok" || typeof data.value !== "number") {
            setReading(index, settings.sensorIdErrorLabel)
            return
        }
        const sensor = sensors[index]
        const parts = formatParts(data.format ?? "")
        // A sensor's own precision wins, then the precision setting, then LibreHardwareMonitor's
        const decimals = sensor.precision ?? (settings.precision >= 0 ? settings.precision : parts.decimals)
        const wanted = sensor.unit ?? (index === 0 ? settings.unit : "auto")
        const text = `${data.value.toFixed(decimals)}${wanted === "auto" ? parts.unit : wanted}`
        setReading(index, text, data.value, parts.unit)
    }

    // Reads LibreHardwareMonitor's number format, such as "{0:F3} V".
    // "F3" means three decimals, and the text after the braces is the unit. Some formats have no unit.
    function formatParts(format: string): var {
        const match = /^\{0(?::F(\d+))?[^}]*\}(.*)$/.exec(format)
        if (!match)
            return { decimals: 0, unit: "" }
        return { decimals: match[1] === undefined ? 0 : Number(match[1]), unit: match[2].trim() }
    }

    // On an error, only text is passed and the history stays as it was
    function setReading(index, text, value, sensorUnit) {
        const next = readings.slice()
        const old = next[index]
        next[index] = {
            text: text,
            unit: sensorUnit ?? old.unit,
            history: value === undefined ? old.history : [...old.history, value].slice(-60)
        }
        readings = next
    }

    function abortAll() {
        for (const key in requests)
            requests[key]?.xhr.abort()
        requests = {}
    }

    function restart() {
        abortAll()
        readings = sensors.map(() => ({ text: "", unit: "", history: [] }))
        poll()
    }

    function spline(points: var): string {
        if (points.length < 2)
            return ""
        let path = `M ${points[0].x} ${points[0].y}`
        const last = points.length - 1
        for (let index = 0; index < last; ++index) {
            const p0 = points[Math.max(0, index - 1)]
            const p1 = points[index]
            const p2 = points[index + 1]
            const p3 = points[Math.min(last, index + 2)]
            const low = Math.min(p1.y, p2.y)
            const high = Math.max(p1.y, p2.y)
            const y1 = Math.max(low, Math.min(p1.y + (p2.y - p0.y) * 0.2, high))
            const y2 = Math.max(low, Math.min(p2.y - (p3.y - p1.y) * 0.2, high))
            path += ` C ${p1.x + (p2.x - p0.x) * 0.2} ${y1} ${p2.x - (p3.x - p1.x) * 0.2} ${y2} ${p2.x} ${p2.y}`
        }
        return path
    }

    function placePopup() {
        const start = mapToGlobal(0, 0)
        const gap = settings.popupGap
        let px = edge === "left" ? start.x + width + gap
            : edge === "right" ? start.x - popup.width - gap : start.x + (width - popup.width) / 2
        let py = edge === "top" ? start.y + height + gap
            : edge === "bottom" ? start.y - popup.height - gap : start.y + (height - popup.height) / 2
        const screen = lhm.Screen
        px = Math.max(screen.virtualX + 8, Math.min(px, screen.virtualX + screen.width - popup.width - 8))
        py = Math.max(screen.virtualY + 8, Math.min(py, screen.virtualY + screen.desktopAvailableHeight - popup.height - 8))
        popup.x = Math.round(px)
        popup.y = Math.round(py)
    }

    function togglePopup() {
        if (popup.visible)
            popup.close()
        else {
            placePopup()
            popup.open()
        }
    }

    onSensorsChanged: restart()
    Component.onCompleted: {
        LhmStore.load(setupFile)
        restart()
    }
    Component.onDestruction: {
        abortAll()
        popup.hide()
    }

    Timer {
        interval: Math.max(250, lhm.settings.updateInterval)
        running: lhm.sensors.length > 0
        repeat: true
        onTriggered: lhm.poll()
    }

    Connections {
        target: lhm.Window.window
        function onVisibleChanged() {
            if (!lhm.Window.window?.visible)
                popup.hide()
        }
        function onXChanged() { if (popup.visible && !popup.pinned) lhm.placePopup() }
        function onYChanged() { if (popup.visible && !popup.pinned) lhm.placePopup() }
    }

    Row {
        id: row

        height: parent.height
        spacing: 4

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: lhm.icon !== ""
            text: lhm.icon
            color: lhm.settings.textColor
            font.family: lhm.settings.iconFont.family
            font.weight: lhm.settings.iconFont.weight
            font.variableAxes: lhm.settings.iconFont.variableAxes
            font.pixelSize: lhm.settings.iconSize
        }

        Label {
            anchors.verticalCenter: parent.verticalCenter
            text: lhm.sensors.length ? lhm.readings[0]?.text ?? "" : lhm.settings.setupLabel
            textFormat: Text.PlainText
            color: lhm.settings.textColor
            font: lhm.settings.font
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: lhm.togglePopup()
    }

    BackdropPopup {
        id: popup

        property real reveal: 0
        // The setup page shows while editing and while no sensor is chosen
        property bool editing: false
        readonly property bool setupShown: editing || lhm.sensors.length === 0

        objectName: "menu"
        title: lhm.settings.popupTitle
        width: lhm.settings.popupWidth
        height: popupContent.implicitHeight
        anchor: lhm
        font: lhm.settings.popupFont
        theme: lhm.theme
        backdropItem: surface
        enter: NumberAnimation { target: popup; property: "reveal"; to: 1; duration: lhm.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: popup; property: "reveal"; to: 0; duration: lhm.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onVisibleChanged: {
            if (!visible) {
                reveal = 0
                pinned = false
                editing = false
            }
        }
        // The pages have different heights, so move the popup back against the bar
        onHeightChanged: {
            if (visible && !pinned)
                lhm.placePopup()
        }

        Rectangle {
            id: surface

            anchors.fill: parent
            radius: lhm.settings.popupRadius
            color: lhm.settings.popupColor
            border.width: 1
            border.color: lhm.settings.popupBorderColor
            opacity: popup.reveal
            scale: 0.85 + popup.reveal * 0.15
            transformOrigin: lhm.edge === "bottom" ? Item.Bottom : Item.Top

            ColumnLayout {
                id: popupContent

                width: parent.width
                spacing: 0

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16
                    Layout.rightMargin: 10
                    Layout.topMargin: 12
                    Layout.bottomMargin: 10

                    Text {
                        Layout.fillWidth: true
                        text: popup.setupShown ? lhm.settings.setupTitle : lhm.settings.popupTitle
                        font: lhm.settings.popupTitleFont
                        color: lhm.settings.popupTextColor

                        // Drags the popup while it's pinned
                        MouseArea {
                            property point grab

                            anchors.fill: parent
                            enabled: popup.pinned
                            cursorShape: popup.pinned ? Qt.SizeAllCursor : Qt.ArrowCursor
                            onPressed: mouse => {
                                const at = mapToGlobal(mouse.x, mouse.y)
                                grab = Qt.point(popup.x - at.x, popup.y - at.y)
                            }
                            onPositionChanged: mouse => {
                                const at = mapToGlobal(mouse.x, mouse.y)
                                popup.x = at.x + grab.x
                                popup.y = at.y + grab.y
                            }
                        }
                    }

                    IconButton {
                        visible: lhm.sensors.length > 0
                        glyph: lhm.settings.setupIcon
                        accessibleName: popup.editing ? "Close the setup" : "Choose sensors"
                        active: popup.editing
                        color: lhm.settings.popupTextColor
                        font: lhm.settings.popupIconFont
                        onActivated: popup.editing = !popup.editing
                    }

                    IconButton {
                        glyph: popup.pinned ? lhm.settings.unpinIcon : lhm.settings.pinIcon
                        accessibleName: popup.pinned ? "Unpin this window" : "Pin this window"
                        active: popup.pinned
                        color: lhm.settings.popupTextColor
                        font: lhm.settings.popupIconFont
                        onActivated: popup.pinned = !popup.pinned
                    }
                }
                // The header's bottom line
                Rectangle {
                    Layout.fillWidth: true
                    Layout.bottomMargin: 8
                    implicitHeight: 1
                    color: lhm.settings.popupDividerColor
                }

                ColumnLayout {
                    id: monitorPage

                    Layout.fillWidth: true
                    visible: !popup.setupShown
                    spacing: 0

                    Text {
                        leftPadding: 14
                        bottomPadding: 4
                        text: lhm.sensors[lhm.shownIndex]?.name ?? ""
                        color: lhm.settings.popupTertiaryTextColor
                        font: lhm.settings.popupSmallFont
                    }

                    Item {
                        id: graph

                        readonly property var reading: lhm.readings[lhm.shownIndex] ?? null
                        readonly property var history: reading?.history ?? []
                        // Percentages use a 0-100 scale. Other units scale to their own peak.
                        readonly property real peak: reading?.unit === "%" ? 100 : Math.max(...history, 0) * 1.25 || 1
                        readonly property var points: history.map((value, index) => Qt.point(
                            history.length > 1 ? index * width / (history.length - 1) : width,
                            1 + (height - 2) * (1 - Math.max(0, Math.min(value, peak)) / peak)))
                        readonly property string line: lhm.spline(points)
                        // Depends on popup.visible, because a path that never changes is blank after the popup reopens
                        readonly property string grid: {
                            if (!lhm.settings.graphGrid || !popup.visible || !monitorPage.visible || width <= 0 || height <= 0)
                                return ""
                            const lines = [`M 0 0.5 L ${width} 0.5`, `M 0.5 0 L 0.5 ${height}`]
                            for (let y = height - 0.5; y > 0; y -= 16)
                                lines.push(`M 0 ${y} L ${width} ${y}`)
                            for (let x = width - 0.5; x > 0; x -= 16)
                                lines.push(`M ${x} 0 L ${x} ${height}`)
                            return lines.join(" ")
                        }

                        Layout.fillWidth: true
                        Layout.preferredHeight: 64

                        Shape {
                            anchors.fill: parent
                            visible: graph.grid !== ""

                            ShapePath {
                                fillColor: "transparent"
                                strokeColor: Qt.alpha(lhm.settings.popupTextColor, 0.05)
                                strokeWidth: 1

                                PathSvg {
                                    path: graph.grid
                                }
                            }
                        }

                        Shape {
                            anchors.fill: parent
                            preferredRendererType: Shape.CurveRenderer

                            ShapePath {
                                strokeWidth: -1
                                fillGradient: LinearGradient {
                                    y2: graph.height

                                    GradientStop {
                                        position: 0
                                        color: Qt.alpha(lhm.settings.graphColor, 100 / 255)
                                    }

                                    GradientStop {
                                        position: 1
                                        color: Qt.alpha(lhm.settings.graphColor, 10 / 255)
                                    }
                                }

                                PathSvg {
                                    path: graph.line ? `M 0 ${graph.height} L ${graph.line.slice(2)} L ${graph.width} ${graph.height} Z` : ""
                                }
                            }

                            ShapePath {
                                fillColor: "transparent"
                                strokeColor: lhm.settings.graphColor
                                strokeWidth: 2
                                capStyle: ShapePath.FlatCap
                                joinStyle: ShapePath.BevelJoin

                                PathSvg {
                                    path: graph.line
                                }
                            }
                        }
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        Layout.margins: 24
                        columns: 2
                        columnSpacing: 16
                        rowSpacing: 16
                        uniformCellWidths: true

                        Repeater {
                            model: lhm.sensors.length

                            delegate: Rectangle {
                                id: card

                                required property int index
                                // With an odd count, the last card spans the whole row
                                readonly property bool wide: index === lhm.sensors.length - 1 && index % 2 === 0
                                readonly property int alignment: index % 2 ? Text.AlignRight : Text.AlignLeft
                                // A single card has nothing to switch to, so it acts like a plain stat card
                                readonly property bool selectable: lhm.sensors.length > 1

                                Layout.fillWidth: true
                                Layout.columnSpan: wide ? 2 : 1
                                implicitHeight: values.implicitHeight + 16
                                radius: 8
                                color: lhm.settings.popupCardColor
                                border.width: 1
                                border.color: selectable && index === lhm.shownIndex ? lhm.settings.graphColor : lhm.settings.popupCardBorderColor
                                Accessible.role: selectable ? Accessible.Button : Accessible.StaticText
                                Accessible.name: selectable ? `Show the graph of ${lhm.sensors[index]?.name ?? ""}`
                                    : `${lhm.sensors[index]?.name ?? ""}: ${lhm.readings[index]?.text ?? ""}`
                                Accessible.onPressAction: lhm.selected = index

                                ColumnLayout {
                                    id: values

                                    x: 12
                                    y: 8
                                    width: parent.width - 24
                                    spacing: 0

                                    Text {
                                        Layout.fillWidth: true
                                        leftPadding: 4
                                        rightPadding: 4
                                        topPadding: 6
                                        bottomPadding: 2
                                        horizontalAlignment: card.alignment
                                        elide: Text.ElideRight
                                        text: lhm.sensors[card.index]?.name ?? ""
                                        color: lhm.settings.popupSecondaryTextColor
                                        font: lhm.settings.popupFont
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        leftPadding: 4
                                        rightPadding: 4
                                        bottomPadding: 12
                                        horizontalAlignment: card.alignment
                                        text: lhm.readings[card.index]?.text ?? ""
                                        color: lhm.settings.popupTextColor
                                        font: lhm.settings.valueFont
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    enabled: card.selectable
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: lhm.selected = card.index
                                }
                            }
                        }
                    }
                }

                ColumnLayout {
                    id: setupPage

                    // The sensors being chosen: [{ sensorId, name }]. The first one shows on the bar.
                    property var draft: []
                    // Every sensor LibreHardwareMonitor reports: [{ sensorId, name, path, value }]
                    property var available: []
                    property string status: ""
                    readonly property var matches: {
                        const words = search.text.trim().toLowerCase()
                        return available.filter(sensor => `${sensor.name} ${sensor.path}`.toLowerCase().includes(words))
                    }

                    function begin() {
                        draft = lhm.sensors.map(sensor => ({ sensorId: sensor.sensorId, name: sensor.name, precision: sensor.precision }))
                        iconField.text = lhm.iconCode(lhm.icon)
                        search.text = ""
                        fetchSensors()
                    }

                    function fetchSensors() {
                        status = "Loading sensors..."
                        const xhr = new XMLHttpRequest()
                        xhr.onreadystatechange = () => {
                            if (xhr.readyState !== XMLHttpRequest.DONE)
                                return
                            if (xhr.status === 401) {
                                status = "LibreHardwareMonitor refused the user name or password"
                                return
                            }
                            if (xhr.status !== 200) {
                                status = `Can't reach LibreHardwareMonitor at ${lhm.settings.serverHost}:${lhm.settings.serverPort}`
                                return
                            }
                            try {
                                available = lhm.flatten(JSON.parse(xhr.responseText), [], [])
                                status = ""
                            } catch (e) {
                                console.warn(`LibreHardwareMonitor: can't read data.json: ${e}`)
                                status = "LibreHardwareMonitor sent a sensor list this widget can't read"
                            }
                        }
                        xhr.open("GET", `http://${lhm.settings.serverHost}:${lhm.settings.serverPort}/data.json`)
                        lhm.authorize(xhr)
                        xhr.send()
                    }

                    function toggle(sensor: var) {
                        const at = draft.findIndex(chosen => chosen.sensorId === sensor.sensorId)
                        if (at >= 0)
                            remove(at)
                        else if (draft.length < 4)
                            draft = [...draft, { sensorId: sensor.sensorId, name: sensor.name }]
                    }

                    function remove(index: int) {
                        draft = draft.filter((sensor, at) => at !== index)
                    }

                    function moveUp(index: int) {
                        const next = draft.slice()
                        next.splice(index - 1, 0, ...next.splice(index, 1))
                        draft = next
                    }

                    function save() {
                        // JSON leaves out a precision that is undefined, which means automatic
                        const setup = {
                            sensors: draft.map(sensor => ({
                                name: sensor.name.trim() || sensor.sensorId,
                                sensorId: sensor.sensorId,
                                precision: sensor.precision
                            })),
                            icon: iconField.text.trim()
                        }
                        if (!LhmStore.save(lhm.setupFile, setup)) {
                            status = "Couldn't save the setup. See yasb.log for the reason."
                            return
                        }
                        lhm.selected = 0
                        popup.editing = false
                    }

                    Layout.fillWidth: true
                    Layout.leftMargin: 16
                    Layout.rightMargin: 16
                    Layout.bottomMargin: 16
                    visible: popup.setupShown
                    spacing: 8

                    // Starts the setup each time the page shows: when the popup opens on it, or the gear switches to it.
                    // The page's own visible stays true while the popup's window is hidden, so it can't tell alone.
                    readonly property bool showing: popup.visible && popup.setupShown
                    onShowingChanged: {
                        if (showing)
                            begin()
                    }

                    Text {
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        text: setupPage.draft.length
                            ? "The first sensor shows on the bar. All of them show in the popup."
                            : "Pick up to four sensors from the list. The first one shows on the bar."
                        color: lhm.settings.popupSecondaryTextColor
                        font: lhm.settings.popupSmallFont
                    }

                    // Column labels, lined up with the fields of the rows below
                    RowLayout {
                        Layout.fillWidth: true
                        visible: setupPage.draft.length > 0
                        spacing: 6

                        Item {
                            Layout.preferredWidth: 40
                        }

                        Text {
                            Layout.fillWidth: true
                            text: "Name"
                            color: lhm.settings.popupTertiaryTextColor
                            font: lhm.settings.popupSmallFont
                        }

                        Text {
                            Layout.preferredWidth: 64
                            horizontalAlignment: Text.AlignHCenter
                            text: "Decimals"
                            color: lhm.settings.popupTertiaryTextColor
                            font: lhm.settings.popupSmallFont
                        }

                        // The width of the move and remove buttons
                        Item {
                            Layout.preferredWidth: 62
                        }
                    }

                    Repeater {
                        model: setupPage.draft

                        delegate: RowLayout {
                            id: chosen

                            required property var modelData
                            required property int index

                            Layout.fillWidth: true
                            spacing: 6

                            Text {
                                Layout.preferredWidth: 40
                                text: chosen.index === 0 ? "Bar" : "Popup"
                                color: lhm.settings.popupTertiaryTextColor
                                font: lhm.settings.popupSmallFont
                            }

                            TextField {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 60
                                text: chosen.modelData.name
                                placeholderText: "Name"
                                // Edits the draft in place, so the field keeps focus while typing
                                onTextEdited: setupPage.draft[chosen.index].name = text
                            }

                            // Empty means LibreHardwareMonitor's own decimals
                            TextField {
                                // Its own width, so the style's wider default can't widen the row
                                implicitWidth: 64
                                horizontalAlignment: TextInput.AlignHCenter
                                text: chosen.modelData.precision === undefined ? "" : String(chosen.modelData.precision)
                                placeholderText: "Auto"
                                validator: IntValidator {
                                    bottom: 0
                                    top: 6
                                }
                                Accessible.name: "Decimal places"
                                onTextEdited: setupPage.draft[chosen.index].precision = text === "" ? undefined : Number(text)
                            }

                            IconButton {
                                enabled: chosen.index > 0
                                opacity: enabled ? 1 : 0
                                glyph: lhm.settings.moveUpIcon
                                accessibleName: "Move up"
                                color: lhm.settings.popupTextColor
                                font: lhm.settings.popupIconFont
                                onActivated: setupPage.moveUp(chosen.index)
                            }

                            IconButton {
                                glyph: lhm.settings.removeIcon
                                accessibleName: `Remove ${chosen.modelData.name}`
                                color: lhm.settings.popupTextColor
                                font: lhm.settings.popupIconFont
                                onActivated: setupPage.remove(chosen.index)
                            }
                        }
                    }

                    TextField {
                        id: search

                        Layout.fillWidth: true
                        Layout.topMargin: 4
                        placeholderText: "Search sensors"
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: setupPage.status !== ""
                        wrapMode: Text.Wrap
                        text: setupPage.status
                        color: lhm.settings.popupSecondaryTextColor
                        font: lhm.settings.popupSmallFont
                    }

                    ListView {
                        id: sensorList

                        Layout.fillWidth: true
                        Layout.preferredHeight: 220
                        visible: setupPage.available.length > 0
                        clip: true
                        spacing: 2
                        model: setupPage.matches
                        ScrollBar.vertical: ScrollBar {}

                        delegate: Rectangle {
                            id: option

                            required property var modelData
                            readonly property bool picked: setupPage.draft.some(sensor => sensor.sensorId === modelData.sensorId)

                            width: sensorList.width
                            implicitHeight: optionRow.implicitHeight + 10
                            radius: 6
                            color: hover.containsMouse ? lhm.settings.popupCardColor : "transparent"
                            border.width: picked ? 1 : 0
                            border.color: lhm.settings.graphColor
                            opacity: picked || setupPage.draft.length < 4 ? 1 : 0.5
                            Accessible.role: Accessible.CheckBox
                            Accessible.checked: picked
                            Accessible.name: `${modelData.name}, ${modelData.path}`
                            Accessible.onPressAction: setupPage.toggle(modelData)

                            RowLayout {
                                id: optionRow

                                x: 8
                                width: parent.width - 16
                                anchors.verticalCenter: parent.verticalCenter

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0

                                    Text {
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                        text: option.modelData.name
                                        color: lhm.settings.popupTextColor
                                        font: lhm.settings.popupFont
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                        text: option.modelData.path
                                        color: lhm.settings.popupTertiaryTextColor
                                        font: lhm.settings.popupSmallFont
                                    }
                                }

                                Text {
                                    text: option.modelData.value
                                    color: lhm.settings.popupSecondaryTextColor
                                    font: lhm.settings.popupFont
                                }
                            }

                            MouseArea {
                                id: hover

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: setupPage.toggle(option.modelData)
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 4
                        spacing: 8

                        Text {
                            text: "Icon"
                            color: lhm.settings.popupSecondaryTextColor
                            font: lhm.settings.popupFont
                        }

                        TextField {
                            id: iconField

                            Layout.preferredWidth: 110
                            placeholderText: "e.g. \\ue9ca"
                        }

                        // Shows the icon as the bar will draw it
                        Text {
                            Layout.preferredWidth: 28
                            horizontalAlignment: Text.AlignHCenter
                            text: lhm.iconText(iconField.text)
                            color: lhm.settings.popupTextColor
                            font.family: lhm.settings.iconFont.family
                            font.weight: lhm.settings.iconFont.weight
                            font.variableAxes: lhm.settings.iconFont.variableAxes
                            font.pixelSize: lhm.settings.iconSize
                        }
                    }

                    // The buttons get their own row, because the column takes the width of its widest row
                    RowLayout {
                        Layout.alignment: Qt.AlignRight
                        Layout.topMargin: 4
                        spacing: 8

                        Button {
                            visible: lhm.sensors.length > 0
                            text: "Cancel"
                            onClicked: popup.editing = false
                        }

                        Button {
                            text: "Save"
                            highlighted: true
                            enabled: setupPage.draft.length > 0
                            onClicked: setupPage.save()
                        }
                    }
                }
            }
        }
    }
}
