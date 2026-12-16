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
        property string pin
        property string remove
        property string up
        property string down
        property string add
        property string added
        property string back
        property string settings
    }

    component Settings: QtObject {
        required property Theme theme

        // A free CoinGecko Demo key (coingecko.com/en/api), read from COINGECKO_API_KEY in YASB's .env file.
        // "" uses CoinGecko's keyless API, which allows fewer requests
        property string apiKey: Environment.value("COINGECKO_API_KEY")
        // Minutes between two updates; at least 1 with a key and 10 without. With a key, every 5 minutes uses about
        // 8,640 of its 10,000 requests a month
        property int updateInterval: 10
        // The first start's choices; Settings changes them after that, as it does updateInterval, label, priceFormat, change, showLogo and cycleInterval
        // Coins are CoinGecko ids, the last part of a coin's address on coingecko.com
        property var coins: ["bitcoin", "ethereum", "solana"]
        property var pinned: ["bitcoin"]
        property string currency: "usd"
        // Currencies in the popup's list, as CoinGecko names them
        property var currencies: ["usd", "eur", "gbp", "jpy", "cny", "inr", "idr", "krw", "brl", "cad", "aud", "chf",
            "try", "pln", "btc", "eth"]
        // Each coin's text on the bar: {symbol}, {name} and {price}. "" for the logo and change alone
        property string label: "{symbol} {price}"
        // Prices on the bar: "short" for $97,512 and $0.0₅357, where ₅ counts the zeros, "full" for every digit, or
        // "compact" for $97.5K
        property string priceFormat: "short"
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
        property color upBackgroundColor: theme.dark ? "#393D1B" : "#DFF6DD"
        property color downBackgroundColor: theme.dark ? "#442726" : "#FDE7E9"
        property font font
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        property int iconSize: theme.bar.iconFont.pixelSize
        readonly property Icons icons: Icons {
            crypto: "\ueafc"
            refresh: "\ue72c"
            pin: "\ue718"
            remove: "\ue74d"
            up: "\ue70e"
            down: "\ue70d"
            add: "\ue710"
            added: "\ue73e"
            back: "\ue72b"
            settings: "\ue713"
        }
        property int popupWidth: 400
        property int popupHeight: 520
        property int chartHeight: 72
        // Drop-down lists scroll past this height
        property int currencyListWidth: 250
        property int currencyListHeight: 300
        property color popupColor: theme.popup.background
        property color popupBorderColor: theme.popup.border
        property color popupTextColor: theme.colors.text
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color popupTertiaryTextColor: theme.colors.textTertiary
        property color popupDividerColor: theme.colors.divider
        property color popupHoverColor: theme.colors.hover
        property color cardColor: theme.colors.card
        property color cardBorderColor: theme.colors.cardBorder
        property color accentColor: theme.colors.accent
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
        property font labelFont
        labelFont.family: theme.popup.font.family
        labelFont.pixelSize: 10
        labelFont.weight: 600
        labelFont.capitalization: Font.AllUppercase
        property font totalFont
        totalFont.family: theme.popup.font.family
        totalFont.pixelSize: 22
        totalFont.weight: 600
        property font popupIconFont
        popupIconFont.family: theme.popup.iconFont.family
        popupIconFont.weight: theme.popup.iconFont.weight
        popupIconFont.variableAxes: theme.popup.iconFont.variableAxes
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
                fillGradient: LinearGradient {
                    y2: sparkline.height

                    GradientStop {
                        position: 0
                        color: Qt.alpha(sparkline.lineColor, 100 / 255)
                    }

                    GradientStop {
                        position: 1
                        color: Qt.alpha(sparkline.lineColor, 10 / 255)
                    }
                }

                PathPolyline {
                    path: sparkline.filled && sparkline.points.length > 1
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

    component Stat: Rectangle {
        id: stat

        property string label
        property string value
        property color valueColor: root.settings.popupTextColor

        Layout.fillWidth: true
        implicitHeight: statColumn.implicitHeight + 12
        radius: 8
        color: root.settings.cardColor
        border.width: 1
        border.color: root.settings.cardBorderColor

        Column {
            id: statColumn

            x: 12
            y: 6
            width: parent.width - 24
            spacing: 1

            Text {
                width: parent.width
                text: stat.label
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: root.settings.popupTertiaryTextColor
                font: root.settings.labelFont
            }

            Text {
                width: parent.width
                text: stat.value
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: stat.valueColor
                font: root.settings.priceFont
            }
        }
    }

    component ChangePill: Rectangle {
        id: pill

        property real value: NaN
        property string amount

        implicitWidth: pillText.implicitWidth + 12
        implicitHeight: pillText.implicitHeight + 4
        radius: 4
        color: root.changeBackground(value)

        Text {
            id: pillText

            anchors.centerIn: parent
            text: {
                if (isNaN(pill.value))
                    return "\u2013"
                const percent = `${Math.abs(pill.value).toLocaleString(root.numberLocale, "f", 2)}%`
                const arrow = pill.value >= 0 ? "\u25b2" : "\u25bc"
                return pill.amount !== "" ? `${arrow} ${pill.amount} \u00b7 ${percent}` : `${arrow} ${percent}`
            }
            textFormat: Text.PlainText
            color: root.changeColor(pill.value)
            font: root.settings.smallFont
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
    readonly property bool cycling: CryptoStore.barCycle > 0 && CryptoStore.barCoins.length > 1
    property int cycleIndex: 0
    property string expandedId: ""
    property bool settingsOpen: false
    readonly property var portfolio: portfolioOf(CryptoStore.holdings, CryptoStore.updated)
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

    function formatBarPrice(value: real, format: string): string {
        const size = Math.abs(value)
        if (format === "compact" && size >= 1000)
            return formatLarge(value)
        if (format === "full" || !(size > 0 && size < 0.0001))
            return formatPrice(value, format !== "full")
        const [digits, power] = value.toExponential(2).split("e-")
        const zeros = String(power - 1).replace(/\d/g, digit => String.fromCharCode(0x2080 + Number(digit)))
        const text = `0${numberLocale.decimalPoint}0${zeros}${digits.replace(".", "")}`
        return currencySymbol ? currencySymbol + text : `${text} ${currency.toUpperCase()}`
    }

    function formatChange(value: real): string {
        if (isNaN(value))
            return "\u2013"
        return (value >= 0 ? "+" : "-") + Math.abs(value).toLocaleString(numberLocale, "f", 2) + "%"
    }

    function changeBackground(value: real): color {
        return isNaN(value) ? "transparent" : value >= 0 ? settings.upBackgroundColor : settings.downBackgroundColor
    }

    function changeColor(value: real): color {
        return isNaN(value) ? settings.popupTertiaryTextColor : value >= 0 ? settings.upColor : settings.downColor
    }

    function barChange(coin: var): real {
        return CryptoStore.barChange === "1h" ? coin.change1h : CryptoStore.barChange === "7d" ? coin.change7d : coin.change24h
    }

    function barLabel(coin: var): string {
        return CryptoStore.barLabel.replace("{symbol}", coin.symbol).replace("{name}", coin.name)
            .replace("{price}", formatBarPrice(coin.price, CryptoStore.barFormat))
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

    function portfolioOf(holdings: var, updated: real): var {
        let total = 0
        let before = 0
        let any = false
        for (let i = 0; i < CryptoStore.rows.count; i++) {
            const r = CryptoStore.rows.get(i)
            const amount = holdings[r.coinId] ?? 0
            if (amount <= 0 || isNaN(r.price))
                continue
            any = true
            total += amount * r.price
            before += amount * r.price / (1 + (isNaN(r.change24h) ? 0 : r.change24h) / 100)
        }
        return { any: any, total: total, change: total - before, percent: before > 0 ? (total / before - 1) * 100 : NaN }
    }

    function toggleExpanded(id: string) {
        sliding = true
        slideEnd.restart()
        expandedId = expandedId === id ? "" : id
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
        CryptoStore.init(settings.coins, settings.pinned, settings.currency, {
            updateInterval: settings.updateInterval,
            label: settings.label,
            format: settings.priceFormat,
            change: settings.change,
            logo: settings.showLogo,
            cycle: settings.cycleInterval
        })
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
        interval: Math.max(1, CryptoStore.barCycle) * 1000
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
                    visible: CryptoStore.barLogo
                    size: root.settings.logoSize
                    source: barCoin.modelData.image
                    letter: barCoin.modelData.coinId.startsWith("rwa:") ? barCoin.modelData.name : barCoin.modelData.symbol
                    fallbackColor: Qt.alpha(root.settings.textColor, 0.15)
                    letterColor: root.settings.textColor
                    fontFamily: root.settings.popupFont.family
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
                    visible: CryptoStore.barChange !== ""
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
            required property real marketCap
            required property real volume
            required property real high
            required property real low
            required property string spark
            required property bool pinned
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
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                anchors.topMargin: 1
                anchors.bottomMargin: 1
                radius: 8
                color: coin.expanded || head.hovered ? root.settings.popupHoverColor : "transparent"
            }

            ColumnLayout {
                id: body

                x: 12
                y: 1
                width: parent.width - 24
                spacing: 0

                ItemDelegate {
                    id: head

                    Layout.fillWidth: true
                    implicitHeight: Math.max(52, implicitContentHeight + topPadding + bottomPadding)
                    leftPadding: 12
                    rightPadding: 12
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
                            size: 28
                            source: coin.image
                            letter: coin.coinId.startsWith("rwa:") ? coin.name : coin.symbol
                            fallbackColor: root.settings.cardColor
                            letterColor: root.settings.popupSecondaryTextColor
                            fontFamily: root.settings.popupFont.family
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
                                    font: root.settings.priceFont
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
                                text: coin.symbol
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                color: root.settings.popupTertiaryTextColor
                                font: root.settings.smallFont
                            }
                        }

                        Sparkline {
                            Layout.preferredWidth: 72
                            Layout.preferredHeight: 26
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

                            ChangePill {
                                Layout.alignment: Qt.AlignRight
                                Layout.topMargin: 2
                                value: coin.change24h
                            }
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 12
                    Layout.rightMargin: 12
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

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Stat {
                                Layout.preferredWidth: 1
                                label: qsTr("1h")
                                value: root.formatChange(coin.change1h)
                                valueColor: root.changeColor(coin.change1h)
                            }

                            Stat {
                                Layout.preferredWidth: 1
                                label: qsTr("24h")
                                value: root.formatChange(coin.change24h)
                                valueColor: root.changeColor(coin.change24h)
                            }

                            Stat {
                                Layout.preferredWidth: 1
                                label: qsTr("7d")
                                value: root.formatChange(coin.change7d)
                                valueColor: root.changeColor(coin.change7d)
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Stat {
                                Layout.preferredWidth: 1
                                label: qsTr("Market cap")
                                value: root.formatLarge(coin.marketCap)
                            }

                            Stat {
                                Layout.preferredWidth: 1
                                label: qsTr("Volume 24h")
                                value: root.formatLarge(coin.volume)
                            }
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

                }
            }
        }
    }

    BackdropPopup {
        id: panel

        property real reveal: 0

        title: qsTr("Crypto")
        width: root.settings.popupWidth
        height: Math.min(root.settings.popupHeight, root.Screen.height - 40)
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
            root.settingsOpen = false
            settingsPage.reset()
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

                anchors.fill: parent
                spacing: 0

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: root.settingsOpen ? 12 : 24
                    Layout.rightMargin: 12
                    Layout.topMargin: 10
                    Layout.bottomMargin: 8
                    spacing: 4

                    IconButton {
                        visible: root.settingsOpen
                        glyph: root.settings.icons.back
                        tip: qsTr("Back")
                        iconFont: root.settings.popupIconFont
                        glyphColor: root.settings.popupTextColor
                        onClicked: root.settingsOpen = false
                    }

                    Text {
                        Layout.fillWidth: true
                        text: root.settingsOpen ? qsTr("Settings") : qsTr("Crypto")
                        textFormat: Text.PlainText
                        color: root.settings.popupTextColor
                        font: root.settings.popupTitleFont
                    }

                    IconButton {
                        visible: !root.settingsOpen
                        glyph: root.settings.icons.refresh
                        tip: qsTr("Refresh")
                        iconFont: root.settings.popupIconFont
                        glyphColor: root.settings.popupTextColor
                        onClicked: CryptoStore.refresh(30000)
                    }

                    IconButton {
                        visible: !root.settingsOpen
                        glyph: root.settings.icons.settings
                        tip: qsTr("Settings")
                        iconFont: root.settings.popupIconFont
                        glyphColor: root.settings.popupTextColor
                        onClicked: root.settingsOpen = true
                    }
                }

                LoadingLine {
                    Layout.fillWidth: true
                    running: CryptoStore.loading || CryptoStore.searching
                    trackColor: root.settings.popupDividerColor
                }

                ColumnLayout {
                    id: mainView

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: !root.settingsOpen
                    spacing: 0

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.leftMargin: 12
                        Layout.rightMargin: 12
                        Layout.topMargin: 10
                        visible: root.portfolio.any
                        implicitHeight: portfolioRow.implicitHeight + 20
                        radius: 8
                        color: root.settings.cardColor
                        border.color: root.settings.cardBorderColor

                        RowLayout {
                            id: portfolioRow

                            anchors.fill: parent
                            anchors.margins: 10
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0

                                Text {
                                    text: qsTr("Portfolio")
                                    textFormat: Text.PlainText
                                    color: root.settings.popupTertiaryTextColor
                                    font: root.settings.labelFont
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: root.formatPrice(root.portfolio.total, false)
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    color: root.settings.popupTextColor
                                    font: root.settings.totalFont
                                }
                            }

                            ChangePill {
                                Layout.alignment: Qt.AlignRight | Qt.AlignBottom
                                value: root.portfolio.percent
                                amount: root.formatPrice(Math.abs(root.portfolio.change), false)
                            }
                        }
                    }

                    ListView {
                        id: coinList

                        Layout.fillWidth: true
                        Layout.topMargin: 6
                        Layout.fillHeight: true
                        visible: count > 0
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        model: CryptoStore.rows
                        delegate: coinRow
                        ScrollBar.vertical: ScrollBar {}
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.margins: 24
                        visible: coinList.count === 0
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        wrapMode: Text.Wrap
                        text: qsTr("Add coins in Settings")
                        textFormat: Text.PlainText
                        color: root.settings.popupSecondaryTextColor
                        font: root.settings.popupFont
                    }
                }

                CryptoSettings {
                    id: settingsPage

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: root.settingsOpen
                    host: root
                }

                RowLayout {
                    Layout.fillWidth: false
                    Layout.alignment: Qt.AlignHCenter
                    Layout.maximumWidth: popupContent.width - 48
                    Layout.topMargin: 8
                    Layout.bottomMargin: 10
                    spacing: 6

                    Rectangle {
                        implicitWidth: 6
                        implicitHeight: 6
                        radius: 3
                        color: CryptoStore.error !== "" ? root.settings.downColor : root.settings.upColor
                    }

                    Text {
                        Layout.preferredWidth: Math.ceil(implicitWidth)
                        Layout.minimumWidth: 0
                        text: CryptoStore.error !== "" ? CryptoStore.error : root.updatedText()
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: root.settings.popupTertiaryTextColor
                        font: root.settings.smallFont
                    }

                    Text {
                        text: "\u00b7"
                        textFormat: Text.PlainText
                        color: root.settings.popupTertiaryTextColor
                        font: root.settings.smallFont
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
