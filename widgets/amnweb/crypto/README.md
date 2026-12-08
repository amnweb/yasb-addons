# Crypto

Crypto prices on your bar from CoinGecko, with a watchlist, 7-day charts and 1h, 24h and 7d changes

```
yasbc addons install amnweb.crypto
```

Crypto prices on your bar from CoinGecko. Pin the coins you follow to see their price and change on the bar, and click it for your watchlist.

**In the popup**
- Each coin's price, 24h change and a 7-day sparkline
- Click a coin for its 7-day chart, 1h, 24h and 7d changes, market cap, 24h volume, rank and where the price is between the day's low and high
- Pin a coin to the bar, move it up or down, or remove it
- Search to add any coin CoinGecko lists
- 15 currencies with their names, and more with the `currencies` option

**Options** (in `Settings` at the top of Crypto.qml)
- `label`: each coin's text on the bar, from `{symbol}`, `{name}` and `{price}`; `""` shows only its logo and change
- `change`: the change shown after it, `"1h"`, `"24h"`, `"7d"` or `""` for none
- `cycleInterval`: seconds each pinned coin shows before the next; `0` shows them side by side
- `updateInterval`: minutes between updates, 10 by default
- `hotkey`: keys that open the popup

Prices update every 10 minutes through CoinGecko's keyless API, whose limit of about 5 requests a minute everyone on your network shares. For a limit of your own (10,000 requests a month), make a free Demo key at coingecko.com/en/api/pricing, add it to the `.env` file in your config folder, and restart YASB:

`COINGECKO_API_KEY=your-key`

**What it reads and sends**
- Prices, searches and currency names from api.coingecko.com, with your key when one is set, and only while the widget is visible
- Coin logos from coingecko.com
- Your watchlist, the last prices and the currency names are kept in `%LOCALAPPDATA%\YASB\data\amnweb.crypto`

<!-- changes -->
## Changes

### Version 1 (2026-12-08)

Initial release
