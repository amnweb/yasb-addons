pragma Singleton

import QtQuick
import Yasb
import Yasb.Common

QtObject {
    id: store

    readonly property DataFolder dataFolder: DataFolder {}
    readonly property string apiBase: "https://api.coingecko.com/api/v3"

    property string apiKey: ""
    property int watchers: 0

    readonly property int minInterval: apiKey !== "" ? 1 : 10
    readonly property int interval: Math.max(minInterval, _state.updateInterval)
    readonly property ListModel rows: ListModel {}
    readonly property ListModel results: ListModel {}
    readonly property var barCoins: _barCoins
    readonly property var coins: _state.coins
    readonly property string currency: _state.currency
    readonly property bool loading: _pending !== null
    readonly property bool searching: _searchRequest !== null
    readonly property string error: _error
    readonly property string searchError: _searchError
    readonly property double updated: _updated
    readonly property var currencyInfo: _currencyInfo
    readonly property var holdings: _state.holdings
    readonly property var alerts: _state.alerts
    readonly property int updateInterval: _state.updateInterval
    readonly property string barLabel: _state.label
    readonly property string barFormat: _state.format
    readonly property string barChange: _state.change
    readonly property bool barLogo: _state.logo
    readonly property int barCycle: _state.cycle

    property var _state: ({ coins: [], pinned: [], currency: "usd", holdings: {}, alerts: [], updateInterval: 10,
        label: "{symbol} {price}", format: "short", change: "24h", logo: true, cycle: 0 })
    property var _currencyInfo: ({})
    property double _currencyUpdated: 0
    property double _currencyRetryAt: 0
    property var _currencyRequest: null
    property bool _ratePending: false
    property var _barCoins: []
    property bool _ready: false
    property var _request: null
    property var _pending: null
    property var _searchRequest: null
    property bool _again: false
    property string _error: ""
    property string _searchError: ""
    property double _updated: 0
    property double _blockedUntil: 0
    property int _failures: 0

    readonly property Timer _timer: Timer {
        interval: store.interval * 60000
        running: store._ready && store.watchers > 0
        repeat: true
        triggeredOnStart: true
        onTriggered: store.refresh(store.interval * 60000 - 10000)
    }

    readonly property Timer _retry: Timer {
        onTriggered: {
            if (store.watchers > 0)
                store.refresh(0)
        }
    }

    readonly property Timer _timeout: Timer {
        interval: 20000
        onTriggered: store._cancel()
    }

    function init(coins: var, pinned: var, currency: string, options: var) {
        if (_ready)
            return
        const saved = _parse(FileStore.read(dataFolder.file("crypto.json")))
        const state = {
            coins: Array.isArray(saved?.coins) ? saved.coins.filter(id => typeof id === "string") : coins.slice(),
            pinned: Array.isArray(saved?.pinned) ? saved.pinned : pinned.slice(),
            currency: typeof saved?.currency === "string" ? saved.currency : currency.toLowerCase(),
            holdings: typeof saved?.holdings === "object" && saved.holdings !== null ? saved.holdings : {},
            alerts: Array.isArray(saved?.alerts) ? saved.alerts : [],
            updateInterval: Number.isInteger(saved?.updateInterval) ? saved.updateInterval : options.updateInterval,
            label: typeof saved?.label === "string" ? saved.label : options.label,
            format: typeof saved?.format === "string" ? saved.format : options.format,
            change: typeof saved?.change === "string" ? saved.change : options.change,
            logo: typeof saved?.logo === "boolean" ? saved.logo : options.logo,
            cycle: Number.isInteger(saved?.cycle) ? saved.cycle : options.cycle
        }
        const cache = _parse(FileStore.read(dataFolder.file("cache.json")))
        const cached = cache?.currency === state.currency ? cache.rows ?? {} : {}
        rows.clear()
        for (const id of state.coins)
            rows.append(Object.assign(_emptyRow(id), _clean(cached[id]), { coinId: id, pinned: state.pinned.includes(id) }))
        if (cache?.currency === state.currency)
            _updated = Number(cache.updated) || 0
        const currencies = _parse(FileStore.read(dataFolder.file("currencies.json")))
        if (typeof currencies?.rates === "object" && currencies.rates !== null) {
            _currencyInfo = currencies.rates
            _currencyUpdated = Number(currencies.updated) || 0
        }
        _state = state
        _syncBar()
        _ready = true
    }

    function refreshCurrencies() {
        const now = Date.now()
        if (!_ready || _currencyRequest !== null || now < _blockedUntil || now < _currencyRetryAt
                || now - _currencyUpdated < 24 * 3600000 && typeof _currencyInfo.usd?.value === "number")
            return
        _currencyRequest = _get(`${apiBase}/exchange_rates`, xhr => {
            if (xhr !== _currencyRequest)
                return
            _currencyRequest = null
            const rates = xhr.status === 200 ? _parse(xhr.responseText)?.rates : null
            if (typeof rates !== "object" || rates === null) {
                _currencyRetryAt = Date.now() + 600000
                return
            }
            const info = {}
            for (const code in rates) {
                const r = rates[code]
                if (typeof r?.name === "string")
                    info[code] = { name: r.name, unit: typeof r.unit === "string" ? r.unit : "", value: r.value }
            }
            _currencyInfo = info
            _currencyUpdated = Date.now()
            FileStore.write(dataFolder.file("currencies.json"),
                JSON.stringify({ updated: _currencyUpdated, rates: info }))
            if (_ratePending) {
                _ratePending = false
                refresh(0)
            }
        })
    }

    function _rate(currency: string): real {
        return currency === "usd" ? 1 : (_currencyInfo[currency]?.value ?? NaN) / (_currencyInfo.usd?.value ?? NaN)
    }

    function refresh(minAge: real) {
        if (!_ready)
            return
        if (_request !== null) {
            if (minAge === 0)
                _again = true
            return
        }
        const now = Date.now()
        if (_state.coins.length === 0 || now < _blockedUntil || now - _updated < minAge)
            return
        const assets = _state.coins.filter(id => id.startsWith("rwa:"))
        const currency = _state.currency
        if (assets.length > 0 && isNaN(_rate(currency))) {
            refreshCurrencies()
            if (_currencyRequest !== null) {
                _ratePending = true
                return
            }
        }
        _pending = {
            currency: currency,
            coins: assets.length < _state.coins.length ? null : [],
            assets: assets.length > 0 ? null : []
        }
        _fetchNext()
    }

    function _fetchNext() {
        const p = _pending
        let url
        if (p.coins === null) {
            const ids = _state.coins.filter(id => !id.startsWith("rwa:")).map(encodeURIComponent).join(",")
            url = `${apiBase}/coins/markets?vs_currency=${encodeURIComponent(p.currency)}&ids=${ids}`
                + "&order=market_cap_desc&per_page=250&page=1&sparkline=true&price_change_percentage=1h,24h,7d"
        } else if (p.assets === null) {
            const ids = _state.coins.filter(id => id.startsWith("rwa:")).map(id => encodeURIComponent(id.slice(4))).join(",")
            url = `${apiBase}/rwas/markets?ids=${ids}&sparkline=true&price_change_percentage=1h,24h,7d`
        } else {
            if (p.currency === _state.currency)
                _apply(p.coins.concat(p.assets.map(a => _fromAsset(a, _rate(p.currency)))))
            _done()
            refreshCurrencies()
            return
        }
        _request = _get(url, xhr => {
            if (xhr !== _request)
                return
            _request = null
            _timeout.stop()
            if (xhr.status !== 200) {
                _fail(xhr)
                _done()
                return
            }
            const data = _parse(xhr.responseText)
            if (p.coins === null && Array.isArray(data)) {
                p.coins = data
            } else if (p.coins !== null && Array.isArray(data)) {
                p.assets = data
            } else {
                _error = qsTr("CoinGecko sent something unexpected")
                _done()
                return
            }
            _fetchNext()
        })
        _timeout.restart()
    }

    function _done() {
        const currency = _pending?.currency
        _pending = null
        if (_again || currency !== _state.currency) {
            _again = false
            refresh(0)
        }
    }

    function _fromAsset(asset: var, rate: real): var {
        const m = asset.tokenized_market_data ?? {}
        return {
            id: `rwa:${asset.id}`,
            symbol: asset.symbol,
            name: asset.name,
            image: "",
            current_price: _times(m.current_price, rate),
            price_change_percentage_1h_in_currency: m.price_change_percentage_1h_in_currency,
            price_change_percentage_24h_in_currency: m.price_change_percentage_24h_in_currency ?? m.price_change_percentage_24h,
            price_change_percentage_7d_in_currency: m.price_change_percentage_7d_in_currency,
            market_cap: _times(m.market_cap, rate),
            total_volume: _times(m.total_volume, rate),
            high_24h: _times(m.high_24h, rate),
            low_24h: _times(m.low_24h, rate),
            sparkline_in_7d: { price: (m.sparkline_in_7d?.price ?? []).map(price => _times(price, rate)) }
        }
    }

    function setHolding(id: string, amount: real) {
        const holdings = Object.assign({}, _state.holdings)
        if (amount > 0)
            holdings[id] = amount
        else
            delete holdings[id]
        _setState({ holdings: holdings })
    }

    function addAlert(id: string, above: bool, price: real) {
        const alert = { key: Date.now(), coinId: id, above: above, price: price, currency: _state.currency, on: true, reached: false }
        _setState({ alerts: _state.alerts.concat([alert]) })
        _checkAlerts()
    }

    function setAlertOn(key: real, on: bool) {
        _setState({ alerts: _state.alerts.map(a => a.key === key ? Object.assign({}, a, { on: on, reached: false }) : a) })
        _checkAlerts()
    }

    function removeAlert(key: real) {
        _setState({ alerts: _state.alerts.filter(a => a.key !== key) })
    }

    function _checkAlerts() {
        let changed = false
        const alerts = _state.alerts.map(a => {
            const i = _indexOf(a.coinId)
            if (!a.on || a.currency !== _state.currency || i < 0)
                return a
            const row = rows.get(i)
            if (!row.loaded || isNaN(row.price))
                return a
            const past = a.above ? row.price >= a.price : row.price <= a.price
            if (past === a.reached)
                return a
            changed = true
            if (past) {
                const price = `${a.price.toLocaleString(Qt.locale(), "f", 2)} ${a.currency.toUpperCase()}`
                Notifier.toast(row.name, a.above ? qsTr("Above %1").arg(price) : qsTr("Below %1").arg(price))
            }
            return Object.assign({}, a, { reached: past })
        })
        if (changed)
            _setState({ alerts: alerts })
    }

    function search(query: string) {
        const q = query.trim()
        if (_searchRequest !== null) {
            const old = _searchRequest
            _searchRequest = null
            old.abort()
        }
        _searchError = ""
        if (q.length < 2) {
            results.clear()
            return
        }
        _searchRequest = _get(`${apiBase}/search?query=${encodeURIComponent(q)}`, xhr => {
            if (xhr !== _searchRequest)
                return
            _searchRequest = null
            results.clear()
            if (xhr.status !== 200) {
                _searchError = xhr.status === 429 ? qsTr("CoinGecko is busy. Try again in a minute.")
                    : xhr.status === 0 ? qsTr("Can't reach CoinGecko") : qsTr("Search failed (%1)").arg(xhr.status)
                return
            }
            const data = _parse(xhr.responseText)
            const assets = (data?.rwas ?? []).filter(r => r.asset_type === "commodity")
                .map(r => ({ id: `rwa:${r.id}`, name: r.name, symbol: r.symbol }))
            for (const c of assets.concat(data?.coins ?? []).slice(0, 8)) {
                results.append({
                    coinId: String(c.id),
                    name: String(c.name ?? c.id),
                    symbol: String(c.symbol ?? "").toUpperCase(),
                    thumb: _smallImage(c.large ?? c.thumb ?? ""),
                    rank: Number(c.market_cap_rank) || 0
                })
            }
        })
    }

    function row(id: string): var {
        const i = _indexOf(id)
        return i >= 0 ? rows.get(i) : null
    }

    function has(id: string): bool {
        return _state.coins.includes(id)
    }

    function add(id: string, name: string, symbol: string, image: string) {
        if (has(id))
            return
        rows.append(Object.assign(_emptyRow(id), { name: name, symbol: symbol, image: image }))
        _setState({ coins: _state.coins.concat([id]) })
        refresh(0)
    }

    function remove(id: string) {
        const i = _indexOf(id)
        if (i >= 0)
            rows.remove(i)
        const holdings = Object.assign({}, _state.holdings)
        delete holdings[id]
        _setState({
            coins: _state.coins.filter(c => c !== id),
            pinned: _state.pinned.filter(c => c !== id),
            holdings: holdings,
            alerts: _state.alerts.filter(a => a.coinId !== id)
        })
    }

    function setPinned(id: string, pinned: bool) {
        const i = _indexOf(id)
        if (i < 0)
            return
        rows.setProperty(i, "pinned", pinned)
        const others = _state.pinned.filter(c => c !== id)
        _setState({ pinned: pinned ? others.concat([id]) : others })
    }

    function move(id: string, by: int) {
        const from = _indexOf(id)
        const to = from + by
        if (from < 0 || to < 0 || to >= rows.count)
            return
        rows.move(from, to, 1)
        const order = _state.coins.slice()
        order.splice(to, 0, order.splice(from, 1)[0])
        _setState({ coins: order })
    }

    function setCurrency(currency: string) {
        if (currency === _state.currency)
            return
        for (let i = 0; i < rows.count; i++)
            rows.set(i, { price: NaN, marketCap: NaN, volume: NaN, high: NaN, low: NaN, spark: "", loaded: false })
        _updated = 0
        _setState({ currency: currency })
        refresh(0)
    }

    function setOption(name: string, value: var) {
        if (_state[name] === value)
            return
        const change = {}
        change[name] = value
        _setState(change)
    }

    function _setState(change: var) {
        _state = Object.assign({}, _state, change)
        FileStore.write(dataFolder.file("crypto.json"), JSON.stringify(_state, null, 2))
        _syncBar()
    }

    function _apply(list: var) {
        const byId = {}
        for (const c of list)
            byId[c.id] = c
        const cache = {}
        for (let i = 0; i < rows.count; i++) {
            const id = rows.get(i).coinId
            const c = byId[id]
            if (c === undefined)
                continue
            const row = {
                symbol: String(c.symbol ?? "").toUpperCase(),
                name: String(c.name ?? id),
                image: _smallImage(c.image ?? ""),
                price: _number(c.current_price),
                change1h: _number(c.price_change_percentage_1h_in_currency),
                change24h: _number(c.price_change_percentage_24h_in_currency ?? c.price_change_percentage_24h),
                change7d: _number(c.price_change_percentage_7d_in_currency),
                rank: Number(c.market_cap_rank) || 0,
                marketCap: _number(c.market_cap),
                volume: _number(c.total_volume),
                high: _number(c.high_24h),
                low: _number(c.low_24h),
                spark: (c.sparkline_in_7d?.price ?? []).filter(p => typeof p === "number" && isFinite(p))
                    .map(p => Number(p.toPrecision(6))).join(","),
                loaded: true
            }
            rows.set(i, row)
            cache[id] = row
        }
        _updated = Date.now()
        _error = ""
        _failures = 0
        _blockedUntil = 0
        _syncBar()
        _checkAlerts()
        FileStore.write(dataFolder.file("cache.json"),
            JSON.stringify({ currency: _state.currency, updated: _updated, rows: cache }))
    }

    function _fail(xhr: var) {
        _failures++
        let wait = 60 * Math.pow(2, Math.min(_failures - 1, 4))
        if (xhr.status === 429) {
            wait = Math.max(wait, parseInt(xhr.getResponseHeader("retry-after")) || 0)
            _blockedUntil = Date.now() + wait * 1000
            _error = qsTr("CoinGecko is busy. Trying again in %1 min").arg(Math.ceil(wait / 60))
        } else if (xhr.status === 401 || xhr.status === 403) {
            _error = apiKey !== "" ? qsTr("CoinGecko didn't accept the API key") : qsTr("CoinGecko refused the request")
        } else if (xhr.status === 0) {
            _error = qsTr("Can't reach CoinGecko")
        } else {
            _error = qsTr("CoinGecko answered %1").arg(xhr.status)
        }
        if (wait < interval * 60) {
            _retry.interval = wait * 1000
            _retry.restart()
        }
    }

    function _cancel() {
        if (_request === null)
            return
        const old = _request
        _request = null
        _pending = null
        old.abort()
        _fail({ status: 0, getResponseHeader: () => "" })
    }

    function _get(url: string, done: var): var {
        const xhr = new XMLHttpRequest()
        xhr.onreadystatechange = () => {
            if (xhr.readyState === XMLHttpRequest.DONE)
                done(xhr)
        }
        xhr.open("GET", url)
        xhr.setRequestHeader("Accept", "application/json")
        if (apiKey !== "")
            xhr.setRequestHeader("x-cg-demo-api-key", apiKey)
        xhr.send()
        return xhr
    }

    function _syncBar() {
        const all = []
        for (let i = 0; i < rows.count; i++) {
            const r = rows.get(i)
            all.push({
                coinId: r.coinId, symbol: r.symbol, name: r.name, image: r.image, price: r.price,
                change1h: r.change1h, change24h: r.change24h, change7d: r.change7d, pinned: r.pinned, loaded: r.loaded
            })
        }
        const pinned = all.filter(c => c.pinned)
        _barCoins = pinned.length > 0 ? pinned : all.slice(0, 1)
    }

    function _emptyRow(id: string): var {
        const plain = id.replace(/^rwa:/, "")
        return {
            coinId: id, symbol: plain.toUpperCase(), name: plain, image: "", price: NaN, change1h: NaN, change24h: NaN,
            change7d: NaN, rank: 0, marketCap: NaN, volume: NaN, high: NaN, low: NaN, spark: "", pinned: false,
            loaded: false
        }
    }

    function _clean(row: var): var {
        if (typeof row !== "object" || row === null)
            return {}
        const out = {}
        for (const key of ["symbol", "name", "image", "spark"]) {
            if (typeof row[key] === "string")
                out[key] = row[key]
        }
        for (const key of ["price", "change1h", "change24h", "change7d", "marketCap", "volume", "high", "low"])
            out[key] = _number(row[key])
        out.rank = Number(row.rank) || 0
        out.loaded = typeof row.price === "number"
        return out
    }

    function _indexOf(id: string): int {
        for (let i = 0; i < rows.count; i++) {
            if (rows.get(i).coinId === id)
                return i
        }
        return -1
    }

    function _times(value: var, rate: real): real {
        return typeof value === "number" ? value * rate : NaN
    }

    function _number(value: var): real {
        return typeof value === "number" && isFinite(value) ? value : NaN
    }

    function _smallImage(url: string): string {
        return String(url).replace(/\/(large|thumb)\//, "/small/")
    }

    function _parse(text: string): var {
        if (!text)
            return null
        try {
            return JSON.parse(text)
        } catch (e) {
            return null
        }
    }
}
