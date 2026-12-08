pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Shapes
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes

Item {
    id: root

    component Icons: QtObject {
        property string crypto
        property string refresh
        property string website
        property string pin
        property string unpin
        property string remove
        property string up
        property string down
        property string add
        property string added
    }

    component Settings: QtObject {
        required property Theme theme

        // A free CoinGecko Demo key (coingecko.com/en/api), read from COINGECKO_API_KEY in YASB's .env file.
        // "" uses CoinGecko's keyless API, which allows fewer requests
        property string apiKey: Environment.value("COINGECKO_API_KEY")
        // Minutes between two updates; at least 1 with a key and 10 without. With a key, every 5 minutes uses about
        // 8,640 of its 10,000 requests a month
        property int updateInterval: 10
        // The watchlist, the coins on the bar and the currency the first time; the popup changes them after that.
        // Coins are CoinGecko ids, the last part of a coin's address on coingecko.com
        property var coins: ["bitcoin", "ethereum", "solana"]
        property var pinned: ["bitcoin"]
        property string currency: "usd"
        // Currencies in the popup's list, as CoinGecko names them
        property var currencies: ["usd", "eur", "gbp", "jpy", "cny", "inr", "krw", "brl", "cad", "aud", "chf", "try",
            "pln", "btc", "eth"]
        // Each coin's text on the bar: {symbol}, {name} and {price}. "" for the logo and change alone
        property string label: "{symbol} {price}"
        // The change after the label: "1h", "24h", "7d", or "" for none
        property string change: "24h"
        property bool showLogo: true
        property int logoSize: 16
        // Seconds each pinned coin shows before the next; 0 shows them side by side
        property int cycleInterval: 0
        // Space between two coins on the bar
        property int coinSpacing: 14
        property bool tooltip: true
        // Keys that open the popup, such as "alt+shift+c"; "" for none
        property string hotkey: ""
        // How numbers are written, such as "de_DE"; "" for Windows' format
        property string locale: ""
        property color textColor: theme.colors.text
        property color upColor: theme.colors.success
        property color downColor: theme.colors.critical
        property font font
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        property int iconSize: theme.bar.iconFont.pixelSize
        readonly property Icons icons: Icons {
            crypto: "\ueafc"
            refresh: "\ue72c"
            website: "\ue8a7"
            pin: "\ue718"
            unpin: "\ue77a"
            remove: "\ue74d"
            up: "\ue70e"
            down: "\ue70d"
            add: "\ue710"
            added: "\ue73e"
        }
        property int popupWidth: 360
        property int listMaxHeight: 520
        property int chartHeight: 72
        // The currency list: it scrolls past this height
        property int currencyListWidth: 250
        property int currencyListHeight: 300
        property color popupColor: theme.popup.background
        property color popupBorderColor: theme.popup.border
        property color popupTextColor: theme.colors.text
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color popupTertiaryTextColor: theme.colors.textTertiary
        property color popupDividerColor: theme.colors.divider
        property color popupHoverColor: theme.colors.hover
        property color popupSelectedColor: theme.colors.selected
        property color cardColor: theme.colors.card
        property color cardBorderColor: theme.colors.cardBorder
        property color accentColor: theme.colors.accent
        property color onAccentColor: theme.colors.textOnAccent
        property real popupRadius: theme.popup.radius
        property real popupGap: theme.popup.gap
        property int popupOpenDuration: theme.popup.openDuration
        property int popupCloseDuration: theme.popup.closeDuration
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 13
        property font popupTitleFont
        popupTitleFont.family: theme.popup.font.family
        popupTitleFont.pixelSize: 16
        popupTitleFont.weight: 600
        property font priceFont
        priceFont.family: theme.popup.font.family
        priceFont.pixelSize: 13
        priceFont.weight: 600
        property font smallFont
        smallFont.family: theme.popup.font.family
        smallFont.pixelSize: 11
        property font popupIconFont
        popupIconFont.family: theme.popup.iconFont.family
        popupIconFont.weight: theme.popup.iconFont.weight
        popupIconFont.variableAxes: theme.popup.iconFont.variableAxes
    }

    component CoinLogo: Item {
        id: logo

        property string source
        property string letter
        property int size: 24
        property color fallbackColor
        property color letterColor

        implicitWidth: size
        implicitHeight: size

        Rectangle {
            anchors.fill: parent
            visible: image.status !== Image.Ready
            radius: width / 2
            color: logo.fallbackColor

            Text {
                anchors.centerIn: parent
                text: logo.letter.charAt(0)
                textFormat: Text.PlainText
                color: logo.letterColor
                font.family: root.settings.popupFont.family
                font.pixelSize: Math.round(logo.size * 0.5)
                font.weight: 600
            }
        }

        Image {
            id: image

            anchors.fill: parent
            source: logo.source
            sourceSize: Qt.size(logo.size * 2, logo.size * 2)
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            mipmap: true
        }
    }

    component Sparkline: Item {
        id: sparkline

        property var values: []
        property color lineColor
        property bool filled: false
        property real lineWidth: 1.5
        readonly property var points: {
            const v = values
            const n = v.length
            if (n < 2 || width <= 0 || height <= 0)
                return []
            let lo = Infinity
            let hi = -Infinity
            for (const x of v) {
                lo = Math.min(lo, x)
                hi = Math.max(hi, x)
            }
            const range = hi - lo || 1
            const pad = lineWidth
            const out = []
            for (let i = 0; i < n; i++)
                out.push(Qt.point(i * width / (n - 1), pad + (hi - v[i]) / range * (height - 2 * pad)))
            return out
        }

        implicitWidth: 64
        implicitHeight: 24

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: "transparent"
                fillColor: sparkline.filled ? Qt.alpha(sparkline.lineColor, 0.14) : "transparent"

                PathPolyline {
                    path: sparkline.points.length > 1
                        ? sparkline.points.concat([Qt.point(sparkline.width, sparkline.height), Qt.point(0, sparkline.height)])
                        : []
                }
            }

            ShapePath {
                strokeColor: sparkline.lineColor
                strokeWidth: sparkline.lineWidth
                fillColor: "transparent"
                joinStyle: ShapePath.RoundJoin
                capStyle: ShapePath.RoundCap

                PathPolyline {
                    path: sparkline.points
                }
            }
        }
    }

    component IconButton: ToolButton {
        id: iconButton

        property string glyph
        property string tip

        implicitWidth: 28
        implicitHeight: 28
        leftPadding: 4
        rightPadding: 4
        topPadding: 4
        bottomPadding: 4
        focusPolicy: Qt.NoFocus
        text: glyph
        font.family: root.settings.popupIconFont.family
        font.weight: root.settings.popupIconFont.weight
        font.variableAxes: root.settings.popupIconFont.variableAxes
        font.pixelSize: 14
        palette.buttonText: root.settings.popupTextColor
        Accessible.name: tip
        ToolTip.visible: hovered && tip !== ""
        ToolTip.delay: 600
        ToolTip.text: tip
    }

    component ActionButton: Button {
        id: actionButton

        property string glyph

        Layout.fillWidth: true
        leftPadding: 8
        rightPadding: 8
        topPadding: 5
        bottomPadding: 5
        focusPolicy: Qt.NoFocus
        font: root.settings.smallFont

        contentItem: Item {
            implicitWidth: actionRow.implicitWidth
            implicitHeight: actionRow.implicitHeight

            Row {
                id: actionRow

                anchors.centerIn: parent
                spacing: 6

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: actionButton.glyph
                    textFormat: Text.PlainText
                    color: actionButton.highlighted ? root.settings.onAccentColor : root.settings.popupTextColor
                    font.family: root.settings.popupIconFont.family
                    font.weight: root.settings.popupIconFont.weight
                    font.variableAxes: root.settings.popupIconFont.variableAxes
                    font.pixelSize: 12
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: actionButton.text
                    textFormat: Text.PlainText
                    color: actionButton.highlighted ? root.settings.onAccentColor : root.settings.popupTextColor
                    font: actionButton.font
                }
            }
        }
    }

    component Stat: Rectangle {
        id: stat

        property string label
        property string value
        property color valueColor: root.settings.popupTextColor

        Layout.fillWidth: true
        implicitHeight: statColumn.implicitHeight + 12
        radius: 4
        color: root.settings.cardColor
        border.width: 1
        border.color: root.settings.cardBorderColor

        Column {
            id: statColumn

            x: 8
            y: 6
            width: parent.width - 16
            spacing: 1

            Text {
                width: parent.width
                text: stat.label
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: root.settings.popupTertiaryTextColor
                font: root.settings.smallFont
            }

            Text {
                width: parent.width
                text: stat.value
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: stat.valueColor
                font: root.settings.popupFont
            }
        }
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: root.theme
    }

    readonly property string edge: bar.edge
    readonly property var numberLocale: settings.locale !== "" ? Qt.locale(settings.locale) : Qt.locale()
    readonly property string currency: CryptoStore.currency
    readonly property var currencySymbols: ({
        usd: "$", eur: "\u20ac", gbp: "\u00a3", jpy: "\u00a5", cny: "\u00a5", inr: "\u20b9", krw: "\u20a9", brl: "R$",
        cad: "CA$", aud: "A$", try: "\u20ba", rub: "\u20bd", btc: "\u20bf", eth: "\u039e"
    })
    readonly property string currencySymbol: {
        const own = currencySymbols[currency]
        if (own)
            return own
        const unit = CryptoStore.currencyInfo[currency]?.unit ?? ""
        return unit.toLowerCase() !== currency ? unit : ""
    }
    readonly property var shownCoins: {
        const all = CryptoStore.barCoins
        return cycling ? [all[cycleIndex % all.length]] : all
    }
    readonly property bool cycling: settings.cycleInterval > 0 && CryptoStore.barCoins.length > 1
    property int cycleIndex: 0
    property string expandedId: ""
    property double now: Date.now()
    property bool counted: false
    property bool alive: false
    property bool sliding: false

    function placePopup() {
        const start = mapToGlobal(0, 0)
        const gap = settings.popupGap
        let px = edge === "left" ? start.x + width + gap
            : edge === "right" ? start.x - panel.width - gap : start.x + (width - panel.width) / 2
        let py = edge === "top" ? start.y + height + gap
            : edge === "bottom" ? start.y - panel.height - gap : start.y + (height - panel.height) / 2
        const screen = root.Screen
        px = Math.max(screen.virtualX + 8, Math.min(px, screen.virtualX + screen.width - panel.width - 8))
        py = Math.max(screen.virtualY + 8, Math.min(py, screen.virtualY + screen.desktopAvailableHeight - panel.height - 8))
        panel.x = Math.round(px)
        panel.y = Math.round(py)
    }

    function togglePopup() {
        if (panel.visible) {
            panel.close()
            return
        }
        now = Date.now()
        expandedId = ""
        CryptoStore.refreshStale()
        placePopup()
        panel.open()
    }

    function syncWatching() {
        const want = alive && visible
        if (want === counted)
            return
        CryptoStore.watchers += want ? 1 : -1
        counted = want
    }

    function formatPrice(value: real, short: bool): string {
        if (isNaN(value))
            return "\u2013"
        const a = Math.abs(value)
        const decimals = a >= 1000 ? (short ? 0 : 2) : a >= 1 || a === 0 ? 2
            : Math.min(10, Math.ceil(-Math.log10(a)) + 3)
        const text = value.toLocaleString(numberLocale, "f", decimals)
        return currencySymbol ? currencySymbol + text : `${text} ${currency.toUpperCase()}`
    }

    function formatLarge(value: real): string {
        if (isNaN(value))
            return "\u2013"
        const units = [[1e12, "T"], [1e9, "B"], [1e6, "M"], [1e3, "K"]]
        const unit = units.find(u => Math.abs(value) >= u[0])
        const text = unit ? (value / unit[0]).toLocaleString(numberLocale, "f", 1) + unit[1]
            : value.toLocaleString(numberLocale, "f", 0)
        return currencySymbol ? currencySymbol + text : `${text} ${currency.toUpperCase()}`
    }

    function formatChange(value: real): string {
        if (isNaN(value))
            return "\u2013"
        return (value >= 0 ? "+" : "-") + Math.abs(value).toLocaleString(numberLocale, "f", 2) + "%"
    }

    function changeColor(value: real): color {
        return isNaN(value) ? settings.popupTertiaryTextColor : value >= 0 ? settings.upColor : settings.downColor
    }

    function barChange(coin: var): real {
        return settings.change === "1h" ? coin.change1h : settings.change === "7d" ? coin.change7d : coin.change24h
    }

    function barLabel(coin: var): string {
        return settings.label.replace("{symbol}", coin.symbol).replace("{name}", coin.name)
            .replace("{price}", formatPrice(coin.price, true))
    }

    function updatedText(): string {
        if (CryptoStore.updated === 0)
            return CryptoStore.loading ? qsTr("Loading prices\u2026") : qsTr("No prices yet")
        const minutes = Math.floor((now - CryptoStore.updated) / 60000)
        if (minutes < 1)
            return qsTr("Updated just now")
        if (minutes < 60)
            return qsTr("Updated %1 min ago").arg(minutes)
        return qsTr("Updated at %1").arg(new Date(CryptoStore.updated).toLocaleTimeString(numberLocale, Locale.ShortFormat))
    }

    function tooltipText(): string {
        const lines = shownCoins.map(c => `${c.name}  ${formatPrice(c.price, false)}\n`
            + `1h ${formatChange(c.change1h)}   24h ${formatChange(c.change24h)}   7d ${formatChange(c.change7d)}`)
        if (CryptoStore.error !== "")
            lines.push(CryptoStore.error)
        return lines.length > 0 ? lines.join("\n\n") : qsTr("Crypto")
    }

    function toggleExpanded(id: string) {
        sliding = true
        slideEnd.restart()
        expandedId = expandedId === id ? "" : id
    }

    function addCoin(id: string, name: string, symbol: string, image: string) {
        CryptoStore.add(id, name, symbol, image)
        field.clear()
    }

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: tooltipText()
    Accessible.onPressAction: togglePopup()
    Keys.onReturnPressed: togglePopup()
    Keys.onSpacePressed: togglePopup()

    onVisibleChanged: syncWatching()
    Component.onCompleted: {
        CryptoStore.apiKey = settings.apiKey.trim()
        CryptoStore.updateInterval = settings.updateInterval
        CryptoStore.init(settings.coins, settings.pinned, settings.currency)
        alive = true
        syncWatching()
    }
    Component.onDestruction: {
        panel.hide()
        alive = false
        syncWatching()
    }

    Connections {
        target: root.settings
        function onApiKeyChanged() { CryptoStore.apiKey = root.settings.apiKey.trim() }
        function onUpdateIntervalChanged() { CryptoStore.updateInterval = root.settings.updateInterval }
    }

    Hotkey {
        keys: root.settings.hotkey
        onActivated: root.togglePopup()
    }

    Connections {
        target: root.Window.window
        function onVisibleChanged() {
            if (!root.Window.window?.visible)
                panel.hide()
        }
        function onXChanged() { if (panel.visible) root.placePopup() }
        function onYChanged() { if (panel.visible) root.placePopup() }
    }

    Connections {
        target: panel
        function onHeightChanged() { if (panel.visible) root.placePopup() }
    }

    Timer {
        interval: root.settings.cycleInterval * 1000
        running: root.visible && root.cycling
        repeat: true
        onTriggered: cycleFade.restart()
    }

    SequentialAnimation {
        id: cycleFade

        NumberAnimation { target: row; property: "opacity"; to: 0; duration: 150; easing.type: Easing.InCubic }
        ScriptAction { script: root.cycleIndex = (root.cycleIndex + 1) % Math.max(1, CryptoStore.barCoins.length) }
        NumberAnimation { target: row; property: "opacity"; to: 1; duration: 200; easing.type: Easing.OutCubic }
    }

    Timer {
        interval: 30000
        running: panel.visible
        repeat: true
        onTriggered: root.now = Date.now()
    }

    Timer {
        id: searchDelay

        interval: 450
        onTriggered: CryptoStore.search(field.text)
    }

    Timer {
        id: slideEnd

        interval: 300
        onTriggered: root.sliding = false
    }

    Row {
        id: row

        height: parent.height
        spacing: root.settings.coinSpacing

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: CryptoStore.barCoins.length === 0
            text: root.settings.icons.crypto
            textFormat: Text.PlainText
            color: root.settings.textColor
            font.family: root.settings.iconFont.family
            font.weight: root.settings.iconFont.weight
            font.variableAxes: root.settings.iconFont.variableAxes
            font.pixelSize: root.settings.iconSize
        }

        Repeater {
            model: root.shownCoins

            Row {
                id: barCoin

                required property var modelData
                readonly property real change: root.barChange(modelData)

                height: row.height
                spacing: 6

                CoinLogo {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.settings.showLogo
                    size: root.settings.logoSize
                    source: barCoin.modelData.image
                    letter: barCoin.modelData.symbol
                    fallbackColor: Qt.alpha(root.settings.textColor, 0.15)
                    letterColor: root.settings.textColor
                }

                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: text !== ""
                    text: root.barLabel(barCoin.modelData)
                    textFormat: Text.PlainText
                    color: root.settings.textColor
                    font: root.settings.font
                }

                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.settings.change !== ""
                    text: root.formatChange(barCoin.change)
                    textFormat: Text.PlainText
                    color: isNaN(barCoin.change) ? root.settings.textColor
                        : barCoin.change >= 0 ? root.settings.upColor : root.settings.downColor
                    font: root.settings.font
                }
            }
        }
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.togglePopup()
    }

    ToolTip {
        popupType: Popup.Window
        visible: root.settings.tooltip && area.containsMouse && !panel.visible
        delay: 400
        text: root.tooltipText()
        y: root.edge === "bottom" ? -implicitHeight - root.settings.popupGap : root.height + root.settings.popupGap
    }

    Component {
        id: coinRow

        Item {
            id: coin

            required property string coinId
            required property string symbol
            required property string name
            required property string image
            required property real price
            required property real change1h
            required property real change24h
            required property real change7d
            required property int rank
            required property real marketCap
            required property real volume
            required property real high
            required property real low
            required property string spark
            required property bool pinned
            required property int index
            readonly property bool expanded: root.expandedId === coinId
            readonly property var values: spark === "" ? [] : spark.split(",").map(Number)

            width: ListView.view.width
            implicitHeight: body.implicitHeight + 2
            clip: true

            Behavior on implicitHeight {
                enabled: root.sliding

                NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
            }

            Rectangle {
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                anchors.topMargin: 1
                anchors.bottomMargin: 1
                radius: 4
                color: coin.expanded ? root.settings.popupSelectedColor
                    : head.hovered ? root.settings.popupHoverColor : "transparent"
            }

            ColumnLayout {
                id: body

                x: 8
                y: 1
                width: parent.width - 16
                spacing: 0

                ItemDelegate {
                    id: head

                    Layout.fillWidth: true
                    implicitHeight: Math.max(44, implicitContentHeight + topPadding + bottomPadding)
                    leftPadding: 8
                    rightPadding: 8
                    topPadding: 4
                    bottomPadding: 4
                    hoverEnabled: true
                    focusPolicy: Qt.NoFocus
                    Accessible.name: `${coin.name} ${root.formatPrice(coin.price, false)} ${root.formatChange(coin.change24h)}`
                    onClicked: root.toggleExpanded(coin.coinId)

                    background: Item {}

                    contentItem: RowLayout {
                        spacing: 10

                        CoinLogo {
                            size: 26
                            source: coin.image
                            letter: coin.symbol
                            fallbackColor: root.settings.cardColor
                            letterColor: root.settings.popupSecondaryTextColor
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            Item {
                                Layout.fillWidth: true
                                implicitHeight: nameText.implicitHeight

                                Text {
                                    id: nameText

                                    width: Math.min(Math.ceil(implicitWidth),
                                        parent.width - (pinMark.visible ? pinMark.implicitWidth + 5 : 0))
                                    text: coin.name
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    color: root.settings.popupTextColor
                                    font: root.settings.popupFont
                                }

                                Text {
                                    id: pinMark

                                    x: nameText.width + 5
                                    anchors.verticalCenter: nameText.verticalCenter
                                    visible: coin.pinned
                                    text: root.settings.icons.pin
                                    textFormat: Text.PlainText
                                    color: root.settings.popupTertiaryTextColor
                                    font.family: root.settings.popupIconFont.family
                                    font.weight: root.settings.popupIconFont.weight
                                    font.variableAxes: root.settings.popupIconFont.variableAxes
                                    font.pixelSize: 10
                                    Accessible.name: qsTr("Pinned to the bar")
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                text: coin.rank > 0 ? `${coin.symbol} \u00b7 #${coin.rank}` : coin.symbol
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                color: root.settings.popupTertiaryTextColor
                                font: root.settings.smallFont
                            }
                        }

                        Sparkline {
                            Layout.preferredWidth: 64
                            Layout.preferredHeight: 24
                            visible: !coin.expanded && coin.values.length > 1
                            values: coin.values
                            lineColor: root.changeColor(coin.change7d)
                        }

                        ColumnLayout {
                            Layout.minimumWidth: 84
                            spacing: 0

                            Text {
                                Layout.alignment: Qt.AlignRight
                                text: root.formatPrice(coin.price, false)
                                textFormat: Text.PlainText
                                color: root.settings.popupTextColor
                                font: root.settings.priceFont
                            }

                            Text {
                                Layout.alignment: Qt.AlignRight
                                text: root.formatChange(coin.change24h)
                                textFormat: Text.PlainText
                                color: root.changeColor(coin.change24h)
                                font: root.settings.smallFont
                            }
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 8
                    Layout.rightMargin: 8
                    Layout.topMargin: 4
                    Layout.bottomMargin: 10
                    visible: coin.expanded
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true

                        Text {
                            Layout.fillWidth: true
                            text: qsTr("7 days")
                            textFormat: Text.PlainText
                            color: root.settings.popupTertiaryTextColor
                            font: root.settings.smallFont
                        }

                        Text {
                            text: root.formatChange(coin.change7d)
                            textFormat: Text.PlainText
                            color: root.changeColor(coin.change7d)
                            font: root.settings.smallFont
                        }
                    }

                    Sparkline {
                        Layout.fillWidth: true
                        Layout.preferredHeight: root.settings.chartHeight
                        visible: coin.values.length > 1
                        values: coin.values
                        lineColor: root.changeColor(coin.change7d)
                        filled: true
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: coin.values.length < 2
                        text: qsTr("No chart yet")
                        textFormat: Text.PlainText
                        horizontalAlignment: Text.AlignHCenter
                        color: root.settings.popupTertiaryTextColor
                        font: root.settings.smallFont
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        columns: 3
                        columnSpacing: 6
                        rowSpacing: 6
                        uniformCellWidths: true

                        Stat {
                            label: qsTr("1h")
                            value: root.formatChange(coin.change1h)
                            valueColor: root.changeColor(coin.change1h)
                        }

                        Stat {
                            label: qsTr("24h")
                            value: root.formatChange(coin.change24h)
                            valueColor: root.changeColor(coin.change24h)
                        }

                        Stat {
                            label: qsTr("7d")
                            value: root.formatChange(coin.change7d)
                            valueColor: root.changeColor(coin.change7d)
                        }

                        Stat {
                            label: qsTr("Market cap")
                            value: root.formatLarge(coin.marketCap)
                        }

                        Stat {
                            label: qsTr("Volume 24h")
                            value: root.formatLarge(coin.volume)
                        }

                        Stat {
                            label: qsTr("Rank")
                            value: coin.rank > 0 ? `#${coin.rank}` : "\u2013"
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        visible: !isNaN(coin.low) && !isNaN(coin.high) && coin.high > coin.low
                        spacing: 5

                        RowLayout {
                            Layout.fillWidth: true

                            Text {
                                Layout.fillWidth: true
                                text: qsTr("24h low %1").arg(root.formatPrice(coin.low, false))
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                color: root.settings.popupTertiaryTextColor
                                font: root.settings.smallFont
                            }

                            Text {
                                text: qsTr("high %1").arg(root.formatPrice(coin.high, false))
                                textFormat: Text.PlainText
                                color: root.settings.popupTertiaryTextColor
                                font: root.settings.smallFont
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                            implicitHeight: 8

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width
                                height: 4
                                radius: 2
                                color: root.settings.popupDividerColor
                            }

                            Rectangle {
                                readonly property real at: Math.max(0, Math.min(1, (coin.price - coin.low) / (coin.high - coin.low)))

                                x: at * (parent.width - width)
                                width: 8
                                height: 8
                                radius: 4
                                color: root.settings.popupTextColor
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        ActionButton {
                            highlighted: coin.pinned
                            glyph: coin.pinned ? root.settings.icons.unpin : root.settings.icons.pin
                            text: coin.pinned ? qsTr("Unpin from bar") : qsTr("Pin to bar")
                            onClicked: CryptoStore.setPinned(coin.coinId, !coin.pinned)
                        }

                        ActionButton {
                            glyph: root.settings.icons.website
                            text: qsTr("CoinGecko")
                            onClicked: Qt.openUrlExternally(`https://www.coingecko.com/en/coins/${coin.coinId}`)
                        }

                        IconButton {
                            enabled: coin.index > 0
                            glyph: root.settings.icons.up
                            tip: qsTr("Move up")
                            onClicked: CryptoStore.move(coin.coinId, -1)
                        }

                        IconButton {
                            enabled: coin.index < CryptoStore.rows.count - 1
                            glyph: root.settings.icons.down
                            tip: qsTr("Move down")
                            onClicked: CryptoStore.move(coin.coinId, 1)
                        }

                        IconButton {
                            glyph: root.settings.icons.remove
                            tip: qsTr("Remove")
                            onClicked: {
                                root.expandedId = ""
                                CryptoStore.remove(coin.coinId)
                            }
                        }
                    }
                }
            }
        }
    }

    Component {
        id: resultRow

        ItemDelegate {
            id: result

            required property string coinId
            required property string name
            required property string symbol
            required property string thumb
            required property int rank
            readonly property bool added: CryptoStore.coins.includes(coinId)

            width: ListView.view.width
            leftInset: 8
            rightInset: 8
            topInset: 1
            bottomInset: 1
            leftPadding: 16
            rightPadding: 14
            topPadding: 6
            bottomPadding: 6
            hoverEnabled: true
            focusPolicy: Qt.NoFocus
            Accessible.name: added ? qsTr("%1, on your list").arg(name) : qsTr("Add %1").arg(name)
            onClicked: {
                if (!added)
                    root.addCoin(coinId, name, symbol, thumb)
            }

            background: Rectangle {
                radius: 4
                color: result.hovered && !result.added ? root.settings.popupHoverColor : "transparent"
            }

            contentItem: RowLayout {
                spacing: 10

                CoinLogo {
                    size: 22
                    source: result.thumb
                    letter: result.symbol
                    fallbackColor: root.settings.cardColor
                    letterColor: root.settings.popupSecondaryTextColor
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    Text {
                        Layout.fillWidth: true
                        text: result.name
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: root.settings.popupTextColor
                        font: root.settings.popupFont
                    }

                    Text {
                        Layout.fillWidth: true
                        text: result.rank > 0 ? `${result.symbol} \u00b7 #${result.rank}` : result.symbol
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: root.settings.popupTertiaryTextColor
                        font: root.settings.smallFont
                    }
                }

                Text {
                    text: result.added ? root.settings.icons.added : root.settings.icons.add
                    textFormat: Text.PlainText
                    color: result.added ? root.settings.accentColor : root.settings.popupSecondaryTextColor
                    font.family: root.settings.popupIconFont.family
                    font.weight: root.settings.popupIconFont.weight
                    font.variableAxes: root.settings.popupIconFont.variableAxes
                    font.pixelSize: 12
                }
            }
        }
    }

    BackdropPopup {
        id: panel

        property real reveal: 0

        title: qsTr("Crypto")
        width: root.settings.popupWidth
        height: popupContent.implicitHeight
        anchor: root
        font: root.settings.popupFont
        theme: root.theme
        backdropItem: surface
        enter: NumberAnimation { target: panel; property: "reveal"; to: 1; duration: root.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: panel; property: "reveal"; to: 0; duration: root.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onVisibleChanged: {
            if (visible)
                return
            reveal = 0
            field.clear()
            currencyBox.popup.close()
        }

        Rectangle {
            id: surface

            anchors.fill: parent
            radius: root.settings.popupRadius
            color: root.settings.popupColor
            border.width: 1
            border.color: root.settings.popupBorderColor
            opacity: panel.reveal
            scale: 0.85 + panel.reveal * 0.15
            transformOrigin: root.edge === "bottom" ? Item.Bottom : Item.Top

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
                    spacing: 4

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        Text {
                            text: qsTr("Crypto")
                            textFormat: Text.PlainText
                            color: root.settings.popupTextColor
                            font: root.settings.popupTitleFont
                        }

                        Text {
                            Layout.fillWidth: true
                            text: CryptoStore.error !== "" ? CryptoStore.error : root.updatedText()
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            color: CryptoStore.error !== "" ? root.settings.downColor : root.settings.popupTertiaryTextColor
                            font: root.settings.smallFont
                        }
                    }

                    ComboBox {
                        id: currencyBox

                        Layout.preferredWidth: 84
                        focusPolicy: Qt.NoFocus
                        model: root.settings.currencies
                        currentIndex: root.settings.currencies.indexOf(CryptoStore.currency)
                        displayText: CryptoStore.currency.toUpperCase()
                        font: root.settings.smallFont
                        Accessible.name: qsTr("Currency")
                        onActivated: index => CryptoStore.setCurrency(root.settings.currencies[index])
                        readonly property int rowHeight: 36

                        popup.popupType: Popup.Item
                        popup.x: currencyBox.width - root.settings.currencyListWidth
                        popup.y: currencyBox.height + 4
                        popup.width: root.settings.currencyListWidth
                        popup.enter: Transition {
                            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 100; easing.type: Easing.OutCubic }
                        }
                        popup.contentItem: ListView {
                            id: currencyList

                            clip: true
                            implicitHeight: contentHeight
                            highlightMoveDuration: 0
                            boundsBehavior: Flickable.StopAtBounds
                            model: currencyBox.delegateModel
                            currentIndex: currencyBox.highlightedIndex
                            ScrollBar.vertical: ScrollBar {}
                        }

                        delegate: ItemDelegate {
                            id: option

                            required property string modelData
                            required property int index
                            readonly property string currencyName: CryptoStore.currencyInfo[modelData]?.name ?? ""

                            width: ListView.view.width
                            height: currencyBox.rowHeight
                            highlighted: currencyBox.highlightedIndex === index
                            hoverEnabled: currencyBox.hoverEnabled
                            Accessible.name: currencyName !== "" ? `${modelData.toUpperCase()}, ${currencyName}`
                                : modelData.toUpperCase()

                            contentItem: RowLayout {
                                spacing: 10

                                Text {
                                    Layout.preferredWidth: 40
                                    text: option.modelData.toUpperCase()
                                    textFormat: Text.PlainText
                                    color: root.settings.popupTextColor
                                    font: root.settings.priceFont
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: option.currencyName
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    color: root.settings.popupSecondaryTextColor
                                    font: root.settings.popupFont
                                }
                            }
                        }

                        Connections {
                            target: currencyBox.popup
                            function onAboutToShow() {
                                const popup = currencyBox.popup
                                const top = currencyBox.mapToItem(surface, 0, popup.y).y
                                const rows = currencyBox.count * currencyBox.rowHeight + popup.topPadding + popup.bottomPadding
                                const room = surface.height - top - 8
                                popup.height = Math.max(Math.min(rows, root.settings.currencyListHeight, room),
                                    Math.min(rows, currencyBox.rowHeight * 3))
                            }
                        }
                    }

                    IconButton {
                        glyph: root.settings.icons.refresh
                        tip: qsTr("Refresh")
                        onClicked: CryptoStore.refresh(30000)
                    }
                }

                LoadingLine {
                    Layout.fillWidth: true
                    running: CryptoStore.loading || CryptoStore.searching
                    trackColor: root.settings.popupDividerColor
                }

                TextField {
                    id: field

                    Layout.fillWidth: true
                    Layout.leftMargin: 12
                    Layout.rightMargin: 12
                    Layout.topMargin: 10
                    Layout.bottomMargin: 6
                    placeholderText: qsTr("Add a coin")
                    color: root.settings.popupTextColor
                    placeholderTextColor: root.settings.popupTertiaryTextColor
                    font: root.settings.popupFont
                    Accessible.name: qsTr("Search coins")
                    onTextChanged: {
                        if (text.trim().length < 2)
                            CryptoStore.search("")
                        else
                            searchDelay.restart()
                    }
                    onAccepted: {
                        if (searchDelay.running || CryptoStore.results.count === 0)
                            return
                        const first = CryptoStore.results.get(0)
                        if (!CryptoStore.has(first.coinId))
                            root.addCoin(first.coinId, first.name, first.symbol, first.thumb)
                    }
                    Keys.onShortcutOverride: event => event.accepted = event.key === Qt.Key_Escape && text !== ""
                    Keys.onEscapePressed: event => {
                        clear()
                        event.accepted = true
                    }
                }

                ListView {
                    id: resultList

                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(contentHeight, root.settings.listMaxHeight)
                    visible: field.text.trim().length >= 2
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: CryptoStore.results
                    delegate: resultRow
                    ScrollBar.vertical: ScrollBar {}
                }

                Text {
                    Layout.fillWidth: true
                    Layout.margins: 16
                    visible: resultList.visible && resultList.count === 0 && !CryptoStore.searching && !searchDelay.running
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: CryptoStore.searchError !== "" ? CryptoStore.searchError : qsTr("No coins found")
                    textFormat: Text.PlainText
                    color: root.settings.popupSecondaryTextColor
                    font: root.settings.popupFont
                }

                ListView {
                    id: coinList

                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(contentHeight, root.settings.listMaxHeight)
                    visible: !resultList.visible
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: CryptoStore.rows
                    delegate: coinRow
                    ScrollBar.vertical: ScrollBar {}
                }

                Text {
                    Layout.fillWidth: true
                    Layout.margins: 16
                    visible: coinList.visible && coinList.count === 0
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: qsTr("Search for a coin to add it to your list")
                    textFormat: Text.PlainText
                    color: root.settings.popupSecondaryTextColor
                    font: root.settings.popupFont
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.topMargin: 6
                    implicitHeight: 1
                    color: root.settings.popupDividerColor
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16
                    Layout.rightMargin: 16
                    Layout.topMargin: 8
                    Layout.bottomMargin: 10
                    spacing: 8

                    Text {
                        id: pace

                        Layout.fillWidth: true
                        text: CryptoStore.apiKey !== "" ? qsTr("Every %1 min").arg(CryptoStore.interval)
                            : qsTr("Every %1 min \u00b7 no API key").arg(CryptoStore.interval)
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: root.settings.popupTertiaryTextColor
                        font: root.settings.smallFont

                        HoverHandler {
                            id: paceHover
                        }

                        ToolTip.visible: paceHover.hovered && CryptoStore.apiKey === ""
                        ToolTip.delay: 300
                        ToolTip.text: qsTr("Without a key, everyone on your network shares CoinGecko's limit. For a limit of your own, put a free CoinGecko Demo key in YASB's .env file as COINGECKO_API_KEY=your-key, then restart YASB.")
                    }

                    Text {
                        text: qsTr("Data by CoinGecko")
                        textFormat: Text.PlainText
                        color: creditArea.containsMouse ? root.settings.accentColor : root.settings.popupTertiaryTextColor
                        font.family: root.settings.smallFont.family
                        font.pixelSize: root.settings.smallFont.pixelSize
                        font.underline: creditArea.containsMouse
                        Accessible.role: Accessible.Link
                        Accessible.name: text

                        MouseArea {
                            id: creditArea

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Qt.openUrlExternally("https://www.coingecko.com/en/api")
                        }
                    }
                }
            }
        }
    }
}
