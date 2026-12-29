.pragma library

// refresh() asks every app to register again, even on the other monitors.
let lastRefresh = 0

function request(tray, manual = false) {
    const now = Date.now()
    if (!manual && now >= lastRefresh && now - lastRefresh < 60000)
        return
    lastRefresh = now
    tray.refresh()
}
