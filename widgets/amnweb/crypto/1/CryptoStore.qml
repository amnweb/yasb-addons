pragma Singleton

import QtQuick
import Yasb
import Yasb.Common

QtObject {
    id: store

    readonly property DataFolder dataFolder: DataFolder {}
    readonly property string apiBase: "https://api.coingecko.com/api/v3"

    property string apiKey: ""
    property int updateInterval: 10
    property int watchers: 0

    readonly property int interval: Math.max(apiKey !== "" ? 1 : 10, updateInterval)
    readonly property ListModel rows: ListModel {}
    readonly property ListModel results: ListModel {}
    readonly property var barCoins: _barCoins
    readonly property var coins: _state.coins
    readonly property string currency: _state.currency
    readonly property bool loading: _request !== null
    readonly property bool searching: _searchRequest !== null
    readonly property string error: _error
    readonly property string searchError: _searchError
    readonly property double updated: _updated
    readonly property var currencyInfo: _currencyInfo

    property var _state: ({ coins: [], pinned: [], currency: "usd" })
    property var _currencyInfo: ({})
    property double _currencyUpdated: 0
    property double _currencyRetryAt: 0
    property var _currencyRequest: null
    property var _barCoins: []
    property bool _ready: false
    property var _request: null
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

    function init(coins: var, pinned: var, currency: string) {
        if (_ready)
            return
        const saved = _parse(FileStore.read(dataFolder.file("crypto.json")))
        const state = {
            coins: Array.isArray(saved?.coins) ? saved.coins.filter(id => typeof id === "string") : coins.slice(),
            pinned: Array.isArray(saved?.pinned) ? saved.pinned : pinned.slice(),
            currency: typeof saved?.currency === "string" ? saved.currency : currency.toLowerCase()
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
        if (!_ready || _currencyRequest !== null || now - _currencyUpdated < 30 * 24 * 3600000
                || now < _blockedUntil || now < _currencyRetryAt)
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
                    info[code] = { name: r.name, unit: typeof r.unit === "string" ? r.unit : "" }
            }
            _currencyInfo = info
            _currencyUpdated = Date.now()
            FileStore.write(dataFolder.file("currencies.json"),
                JSON.stringify({ updated: _currencyUpdated, rates: info }))
        })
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
        const ids = _state.coins.map(encodeURIComponent).join(",")
        const currency = _state.currency
        _request = _get(`${apiBase}/coins/markets?vs_currency=${encodeURIComponent(currency)}&ids=${ids}`
            + "&order=market_cap_desc&per_page=250&page=1&sparkline=true&price_change_percentage=1h,24h,7d",
            xhr => {
                if (xhr !== _request)
                    return
                _request = null
                _timeout.stop()
                if (xhr.status === 200 && currency === _state.currency) {
                    const list = _parse(xhr.responseText)
                    if (Array.isArray(list))
                        _apply(list)
                    else
                        _error = qsTr("CoinGecko sent something unexpected")
                } else if (xhr.status !== 200) {
                    _fail(xhr)
                }
                if (_again || currency !== _state.currency) {
                    _again = false
                    refresh(0)
                }
            })
        _timeout.restart()
    }

    function refreshStale() {
        refresh(apiKey !== "" ? 60000 : 180000)
        refreshCurrencies()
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
            const found = _parse(xhr.responseText)?.coins ?? []
            for (const c of found.slice(0, 8)) {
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
        _setState({ coins: _state.coins.filter(c => c !== id), pinned: _state.pinned.filter(c => c !== id) })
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
                spark: (c.sparkline_in_7d?.price ?? []).filter(p => typeof p === "number")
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
        return {
            coinId: id, symbol: id.toUpperCase(), name: id, image: "", price: NaN, change1h: NaN, change24h: NaN,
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
