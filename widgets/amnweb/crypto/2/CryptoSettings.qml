pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: page

    required property var host
    readonly property var settings: host.settings

    function reset() {
        field.clear()
        currencyBox.popup.close()
    }

    function parseAmount(text: string): real {
        const value = Number(text.trim().replace(",", "."))
        return text.trim() !== "" && isFinite(value) ? value : NaN
    }

    function alertText(alert: var): string {
        const coin = CryptoStore.row(alert.coinId)
        const symbol = coin?.symbol ?? alert.coinId
        const price = alert.currency === host.currency ? host.formatPrice(alert.price, false)
            : `${alert.price.toLocaleString(host.numberLocale, "f", 2)} ${alert.currency.toUpperCase()}`
        return alert.above ? qsTr("%1 above %2").arg(symbol).arg(price) : qsTr("%1 below %2").arg(symbol).arg(price)
    }

    function alertStatus(alert: var): string {
        if (!alert.on)
            return qsTr("Off")
        if (alert.reached)
            return qsTr("Reached")
        return alert.currency === host.currency ? qsTr("Waiting") : qsTr("Waits for %1").arg(alert.currency.toUpperCase())
    }

    function addCoin(id: string, name: string, symbol: string, image: string) {
        CryptoStore.add(id, name, symbol, image)
        field.clear()
    }

    component DropDown: ComboBox {
        id: box

        readonly property int rowHeight: 36
        property real listWidth: width

        Layout.preferredWidth: page.width / 2 - 12
        focusPolicy: Qt.NoFocus
        font: page.settings.smallFont

        popup.popupType: Popup.Item
        popup.x: box.width - box.listWidth
        popup.y: box.height + 4
        popup.width: box.listWidth
        popup.enter: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 100; easing.type: Easing.OutCubic }
        }
        popup.contentItem: ListView {
            clip: true
            implicitHeight: contentHeight
            highlightMoveDuration: 0
            boundsBehavior: Flickable.StopAtBounds
            model: box.delegateModel
            currentIndex: box.highlightedIndex
            ScrollBar.vertical: ScrollBar {}
        }

        delegate: ItemDelegate {
            id: item

            required property var model
            required property int index
            readonly property string label: box.textRole !== "" ? model[box.textRole] : model.modelData

            width: ListView.view.width
            height: box.rowHeight
            highlighted: box.highlightedIndex === index
            hoverEnabled: box.hoverEnabled
            Accessible.name: label

            contentItem: Text {
                text: item.label
                textFormat: Text.PlainText
                elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter
                color: page.settings.popupTextColor
                font: page.settings.popupFont
            }
        }

        Connections {
            target: box.popup
            function onAboutToShow() {
                const popup = box.popup
                const top = box.mapToItem(page, 0, popup.y).y
                const rows = box.count * box.rowHeight + popup.topPadding + popup.bottomPadding
                const room = page.height - top - 8
                popup.height = Math.max(Math.min(rows, page.settings.currencyListHeight, room),
                    Math.min(rows, box.rowHeight * 3))
            }
        }
    }

    component Choice: RowLayout {
        id: choice

        required property string label
        required property var names
        required property var values
        required property var current
        property alias listWidth: list.listWidth

        signal picked(var value)

        Layout.fillWidth: true
        Layout.leftMargin: 24
        Layout.rightMargin: 12
        spacing: 10

        Text {
            Layout.fillWidth: true
            text: choice.label
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: page.settings.popupTextColor
            font: page.settings.popupFont
        }

        DropDown {
            id: list

            model: choice.names
            currentIndex: choice.values.indexOf(choice.current)
            displayText: currentIndex < 0 ? qsTr("Custom") : currentText
            Accessible.name: choice.label
            onActivated: index => choice.picked(choice.values[index])
        }
    }

    spacing: 0

    Timer {
        id: searchDelay

        interval: 450
        onTriggered: CryptoStore.search(field.text)
    }

    TabBar {
        id: tabs

        Layout.fillWidth: true
        Layout.leftMargin: 12
        Layout.rightMargin: 12
        font: page.settings.popupFont
        background: Item {}

        TabButton {
            text: qsTr("General")
            width: implicitWidth
        }

        TabButton {
            text: qsTr("Coins")
            width: implicitWidth
        }

        TabButton {
            text: qsTr("Alerts")
            width: implicitWidth
        }

        TabButton {
            text: qsTr("Portfolio")
            width: implicitWidth
        }
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 1
        color: page.settings.popupDividerColor
    }

    StackLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        currentIndex: tabs.currentIndex

        Flickable {
            id: general

            clip: true
            contentHeight: generalColumn.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar {}

            ColumnLayout {
                id: generalColumn

                width: general.width
                spacing: 12

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 24
                        Layout.rightMargin: 12
                        Layout.topMargin: 12
                        spacing: 10

                        Text {
                            Layout.fillWidth: true
                            text: qsTr("Currency")
                            textFormat: Text.PlainText
                            color: page.settings.popupTextColor
                            font: page.settings.popupFont
                        }

                        DropDown {
                            id: currencyBox

                            listWidth: page.settings.currencyListWidth
                            model: page.settings.currencies
                            currentIndex: page.settings.currencies.indexOf(CryptoStore.currency)
                            displayText: CryptoStore.currency.toUpperCase()
                            Accessible.name: qsTr("Currency")
                            onActivated: index => CryptoStore.setCurrency(page.settings.currencies[index])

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
                                        color: page.settings.popupTextColor
                                        font: page.settings.priceFont
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: option.currencyName
                                        textFormat: Text.PlainText
                                        elide: Text.ElideRight
                                        color: page.settings.popupSecondaryTextColor
                                        font: page.settings.popupFont
                                    }
                                }
                            }
                        }
                    }

                Choice {
                    readonly property var minutes: [1, 5, 10, 15, 30].filter(m => m >= CryptoStore.minInterval)

                    label: qsTr("Update every")
                    values: minutes
                    names: minutes.map(m => qsTr("%1 min").arg(m))
                    current: CryptoStore.updateInterval
                    onPicked: value => CryptoStore.setOption("updateInterval", value)
                }

                Text {
                    Layout.fillWidth: true
                    Layout.leftMargin: 24
                    Layout.rightMargin: 24
                    visible: CryptoStore.apiKey === ""
                    wrapMode: Text.Wrap
                    text: qsTr("Without an API key, everyone on your network shares CoinGecko's limit, so prices update every 10 min at most. For a limit of your own, put a free CoinGecko Demo key in YASB's .env file as COINGECKO_API_KEY=your-key, then restart YASB.")
                    textFormat: Text.PlainText
                    color: page.settings.popupTertiaryTextColor
                    font: page.settings.smallFont
                }

                Text {
                    Layout.fillWidth: true
                    Layout.leftMargin: 24
                    Layout.rightMargin: 24
                    Layout.topMargin: 8
                    text: qsTr("On the bar")
                    textFormat: Text.PlainText
                    color: page.settings.popupTertiaryTextColor
                    font: page.settings.labelFont
                }

                Choice {
                    label: qsTr("Show")
                    values: ["{symbol} {price}", "{name} {price}", "{price}", ""]
                    names: [qsTr("Symbol and price"), qsTr("Name and price"), qsTr("Price only"), qsTr("Nothing")]
                    current: CryptoStore.barLabel
                    onPicked: value => CryptoStore.setOption("label", value)
                }

                Choice {
                    label: qsTr("Price format")
                    listWidth: page.settings.currencyListWidth
                    values: ["short", "full", "compact"]
                    names: values.map(format => `${page.host.formatBarPrice(97512.3, format)}  ${page.host.formatBarPrice(0.00000357, format)}`)
                    current: CryptoStore.barFormat
                    onPicked: value => CryptoStore.setOption("format", value)
                }

                Choice {
                    label: qsTr("Change")
                    values: ["", "1h", "24h", "7d"]
                    names: [qsTr("None"), qsTr("1h"), qsTr("24h"), qsTr("7d")]
                    current: CryptoStore.barChange
                    onPicked: value => CryptoStore.setOption("change", value)
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 24
                    Layout.rightMargin: 12
                    spacing: 10

                    Text {
                        Layout.fillWidth: true
                        text: qsTr("Logo")
                        textFormat: Text.PlainText
                        color: page.settings.popupTextColor
                        font: page.settings.popupFont
                    }

                    Switch {
                        checked: CryptoStore.barLogo
                        focusPolicy: Qt.NoFocus
                        Accessible.name: qsTr("Logo")
                        onToggled: CryptoStore.setOption("logo", checked)
                    }
                }

                Choice {
                    Layout.bottomMargin: 12
                    label: qsTr("Pinned coins")
                    values: [0, 5, 10, 30]
                    names: [qsTr("Side by side"), qsTr("Every 5 s"), qsTr("Every 10 s"), qsTr("Every 30 s")]
                    current: CryptoStore.barCycle
                    onPicked: value => CryptoStore.setOption("cycle", value)
                }
            }
        }

        ColumnLayout {
            spacing: 0

            TextField {
                id: field

                Layout.fillWidth: true
                Layout.leftMargin: 12
                Layout.rightMargin: 12
                Layout.topMargin: 10
                Layout.bottomMargin: 6
                placeholderText: qsTr("Search coins")
                color: page.settings.popupTextColor
                placeholderTextColor: page.settings.popupTertiaryTextColor
                font: page.settings.popupFont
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
                        page.addCoin(first.coinId, first.name, first.symbol, first.thumb)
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
                Layout.fillHeight: true
                visible: field.text.trim().length >= 2
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: CryptoStore.results
                delegate: resultRow
                ScrollBar.vertical: ScrollBar {}

                Text {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: 24
                    y: 16
                    visible: resultList.count === 0 && !CryptoStore.searching && !searchDelay.running
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: CryptoStore.searchError !== "" ? CryptoStore.searchError : qsTr("No coins found")
                    textFormat: Text.PlainText
                    color: page.settings.popupSecondaryTextColor
                    font: page.settings.popupFont
                }
            }

            ListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: !resultList.visible
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: CryptoStore.rows
                delegate: manageRow
                ScrollBar.vertical: ScrollBar {}
            }
        }

        ColumnLayout {
            spacing: 0

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 12
                Layout.rightMargin: 12
                Layout.topMargin: 10
                Layout.bottomMargin: 4
                enabled: CryptoStore.rows.count > 0
                spacing: 6

                DropDown {
                    id: alertCoin

                    Layout.fillWidth: true
                    Layout.preferredWidth: -1
                    model: CryptoStore.rows
                    textRole: "symbol"
                    font: page.settings.popupFont
                    Accessible.name: qsTr("Coin")
                    onCountChanged: if (currentIndex < 0 && count > 0) currentIndex = 0
                    Component.onCompleted: if (currentIndex < 0 && count > 0) currentIndex = 0
                }

                DropDown {
                    id: alertSide

                    Layout.preferredWidth: 92
                    model: [qsTr("Above"), qsTr("Below")]
                    font: page.settings.popupFont
                    Accessible.name: qsTr("Above or below")
                }

                TextField {
                    id: alertPrice

                    Layout.preferredWidth: 96
                    placeholderText: alertCoin.currentIndex >= 0
                        ? CryptoStore.rows.get(alertCoin.currentIndex)?.price?.toFixed(2) ?? "" : ""
                    color: page.settings.popupTextColor
                    placeholderTextColor: page.settings.popupTertiaryTextColor
                    font: page.settings.popupFont
                    inputMethodHints: Qt.ImhFormattedNumbersOnly
                    validator: RegularExpressionValidator { regularExpression: /^\d*[.,]?\d*$/ }
                    Accessible.name: qsTr("Price")
                    onAccepted: addAlert.clicked()
                }

                IconButton {
                    id: addAlert

                    enabled: !isNaN(page.parseAmount(alertPrice.text)) && alertCoin.currentIndex >= 0
                    glyph: page.settings.icons.add
                    tip: qsTr("Add alert")
                    iconFont: page.settings.popupIconFont
                    glyphColor: page.settings.popupTextColor
                    onClicked: {
                        if (!enabled)
                            return
                        CryptoStore.addAlert(CryptoStore.rows.get(alertCoin.currentIndex).coinId,
                            alertSide.currentIndex === 0, page.parseAmount(alertPrice.text))
                        alertPrice.clear()
                    }
                }
            }

            ListView {
                id: alertList

                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: CryptoStore.alerts
                delegate: alertRow
                ScrollBar.vertical: ScrollBar {}

                Text {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: 24
                    y: 16
                    visible: alertList.count === 0
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: qsTr("Get a Windows notification when a coin goes above or below a price")
                    textFormat: Text.PlainText
                    color: page.settings.popupSecondaryTextColor
                    font: page.settings.popupFont
                }
            }
        }

        ColumnLayout {
            spacing: 0

            ListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.topMargin: 6
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: CryptoStore.rows
                delegate: holdingRow
                ScrollBar.vertical: ScrollBar {}
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 24
                Layout.rightMargin: 24
                Layout.topMargin: 6
                Layout.bottomMargin: 6
                visible: CryptoStore.rows.count > 0

                Text {
                    Layout.fillWidth: true
                    text: qsTr("Total")
                    textFormat: Text.PlainText
                    color: page.settings.popupTextColor
                    font: page.settings.priceFont
                }

                Text {
                    text: page.host.formatPrice(page.host.portfolio.any ? page.host.portfolio.total : 0, false)
                    textFormat: Text.PlainText
                    color: page.settings.popupTextColor
                    font: page.settings.priceFont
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
            readonly property bool added: CryptoStore.coins.includes(coinId)

            width: ListView.view.width
            leftInset: 12
            rightInset: 12
            topInset: 1
            bottomInset: 1
            leftPadding: 24
            rightPadding: 24
            topPadding: 6
            bottomPadding: 6
            hoverEnabled: true
            focusPolicy: Qt.NoFocus
            Accessible.name: added ? qsTr("%1, on your list").arg(name) : qsTr("Add %1").arg(name)
            onClicked: {
                if (!added)
                    page.addCoin(coinId, name, symbol, thumb)
            }

            background: Rectangle {
                radius: 4
                color: result.hovered && !result.added ? page.settings.popupHoverColor : "transparent"
            }

            contentItem: RowLayout {
                spacing: 10

                CoinLogo {
                    size: 24
                    source: result.thumb
                    letter: result.coinId.startsWith("rwa:") ? result.name : result.symbol
                    fallbackColor: page.settings.cardColor
                    letterColor: page.settings.popupSecondaryTextColor
                    fontFamily: page.settings.popupFont.family
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    Text {
                        Layout.fillWidth: true
                        text: result.name
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: page.settings.popupTextColor
                        font: page.settings.popupFont
                    }

                    Text {
                        Layout.fillWidth: true
                        text: result.symbol
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: page.settings.popupTertiaryTextColor
                        font: page.settings.smallFont
                    }
                }

                IconButton {
                    enabled: !result.added
                    glyph: result.added ? page.settings.icons.added : page.settings.icons.add
                    tip: result.added ? "" : qsTr("Add")
                    iconFont: page.settings.popupIconFont
                    glyphColor: page.settings.popupTextColor
                    onClicked: page.addCoin(result.coinId, result.name, result.symbol, result.thumb)
                }
            }
        }
    }

    Component {
        id: manageRow

        Item {
            id: managed

            required property string coinId
            required property string symbol
            required property string name
            required property string image
            required property bool pinned
            required property int index

            width: ListView.view.width
            implicitHeight: 46

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 24
                anchors.rightMargin: 24
                spacing: 4

                CoinLogo {
                    Layout.rightMargin: 6
                    size: 24
                    source: managed.image
                    letter: managed.coinId.startsWith("rwa:") ? managed.name : managed.symbol
                    fallbackColor: page.settings.cardColor
                    letterColor: page.settings.popupSecondaryTextColor
                    fontFamily: page.settings.popupFont.family
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    Text {
                        Layout.fillWidth: true
                        text: managed.name
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: page.settings.popupTextColor
                        font: page.settings.popupFont
                    }

                    Text {
                        Layout.fillWidth: true
                        text: managed.pinned ? qsTr("%1 · on the bar").arg(managed.symbol) : managed.symbol
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: page.settings.popupTertiaryTextColor
                        font: page.settings.smallFont
                    }
                }



                IconButton {
                    enabled: managed.index > 0
                    glyph: page.settings.icons.up
                    tip: qsTr("Move up")
                    iconFont: page.settings.popupIconFont
                    glyphColor: page.settings.popupTextColor
                    onClicked: CryptoStore.move(managed.coinId, -1)
                }

                IconButton {
                    enabled: managed.index < CryptoStore.rows.count - 1
                    glyph: page.settings.icons.down
                    tip: qsTr("Move down")
                    iconFont: page.settings.popupIconFont
                    glyphColor: page.settings.popupTextColor
                    onClicked: CryptoStore.move(managed.coinId, 1)
                }

                IconButton {
                    glyph: page.settings.icons.pin
                    tip: managed.pinned ? qsTr("Unpin from bar") : qsTr("Pin to bar")
                    iconFont: page.settings.popupIconFont
                    glyphColor: managed.pinned ? page.settings.accentColor : page.settings.popupTextColor
                    onClicked: CryptoStore.setPinned(managed.coinId, !managed.pinned)
                }
                
                IconButton {
                    glyph: page.settings.icons.remove
                    tip: qsTr("Remove")
                    iconFont: page.settings.popupIconFont
                    glyphColor: page.settings.popupTextColor
                    onClicked: CryptoStore.remove(managed.coinId)
                }
            }
        }
    }

    Component {
        id: holdingRow

        Item {
            id: holding

            required property string coinId
            required property string symbol
            required property string name
            required property string image
            required property real price
            readonly property real amount: CryptoStore.holdings[coinId] ?? 0

            width: ListView.view.width
            implicitHeight: 50

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 24
                anchors.rightMargin: 24
                spacing: 10

                CoinLogo {
                    size: 24
                    source: holding.image
                    letter: holding.coinId.startsWith("rwa:") ? holding.name : holding.symbol
                    fallbackColor: page.settings.cardColor
                    letterColor: page.settings.popupSecondaryTextColor
                    fontFamily: page.settings.popupFont.family
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    Text {
                        Layout.fillWidth: true
                        text: holding.name
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: page.settings.popupTextColor
                        font: page.settings.popupFont
                    }

                    Text {
                        Layout.fillWidth: true
                        text: holding.amount > 0 ? page.host.formatPrice(holding.amount * holding.price, false) : holding.symbol
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: page.settings.popupTertiaryTextColor
                        font: page.settings.smallFont
                    }
                }

                TextField {
                    Layout.preferredWidth: 120
                    text: holding.amount > 0 ? String(holding.amount) : ""
                    placeholderText: qsTr("Amount")
                    horizontalAlignment: TextInput.AlignRight
                    color: page.settings.popupTextColor
                    placeholderTextColor: page.settings.popupTertiaryTextColor
                    font: page.settings.popupFont
                    inputMethodHints: Qt.ImhFormattedNumbersOnly
                    validator: RegularExpressionValidator { regularExpression: /^\d*[.,]?\d*$/ }
                    Accessible.name: qsTr("Amount of %1").arg(holding.name)
                    onEditingFinished: CryptoStore.setHolding(holding.coinId, page.parseAmount(text) || 0)
                }
            }
        }
    }

    Component {
        id: alertRow

        Item {
            id: alert

            required property var modelData
            readonly property var coin: CryptoStore.row(modelData.coinId)

            width: ListView.view.width
            implicitHeight: 50

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 24
                anchors.rightMargin: 24
                spacing: 10

                CoinLogo {
                    size: 24
                    source: alert.coin?.image ?? ""
                    letter: alert.modelData.coinId.startsWith("rwa:") ? alert.coin?.name ?? "?" : alert.coin?.symbol ?? "?"
                    fallbackColor: page.settings.cardColor
                    letterColor: page.settings.popupSecondaryTextColor
                    fontFamily: page.settings.popupFont.family
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    Text {
                        Layout.fillWidth: true
                        text: page.alertText(alert.modelData)
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: page.settings.popupTextColor
                        font: page.settings.popupFont
                    }

                    Text {
                        Layout.fillWidth: true
                        text: page.alertStatus(alert.modelData)
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: !alert.modelData.on ? page.settings.popupTertiaryTextColor
                            : alert.modelData.reached ? page.settings.upColor : page.settings.popupSecondaryTextColor
                        font: page.settings.smallFont
                    }
                }

                Switch {
                    checked: alert.modelData.on
                    focusPolicy: Qt.NoFocus
                    Accessible.name: qsTr("Alert on")
                    onToggled: CryptoStore.setAlertOn(alert.modelData.key, checked)
                }

                IconButton {
                    glyph: page.settings.icons.remove
                    tip: qsTr("Remove alert")
                    iconFont: page.settings.popupIconFont
                    glyphColor: page.settings.popupTextColor
                    onClicked: CryptoStore.removeAlert(alert.modelData.key)
                }
            }
        }
    }
}
