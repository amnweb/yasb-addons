// Brazilian national holidays, including those based on Easter.
// Optional government holidays (pontos facultativos) are excluded.

function easter(year) {
    const a = year % 19
    const b = Math.floor(year / 100)
    const c = year % 100
    const d = Math.floor(b / 4)
    const e = b % 4
    const f = Math.floor((b + 8) / 25)
    const g = Math.floor((b - f + 1) / 3)
    const h = (19 * a + b - d - g + 15) % 30
    const i = Math.floor(c / 4)
    const k = c % 4
    const l = (32 + 2 * e + 2 * i - h - k + 7 * 100) % 7
    const m = Math.floor((a + 11 * h + 22 * l) / 451)
    const month = Math.floor((h + l - 7 * m + 114) / 31)
    const day = (h + l - 7 * m + 114) % 31 + 1
    return new Date(year, month - 1, day, 12)
}

function forYear(year, region) {
    if (region !== "BR")
        return []
    const entries = []
    function add(month, day, nameKey, scopeKey) {
        entries.push({ month: month, day: day, nameKey: nameKey, scopeKey: scopeKey })
    }

    add(0, 1, "holiday.newYearsDay", "holiday.scopeNational")
    add(3, 21, "holiday.tiradentes", "holiday.scopeNational")
    add(4, 1, "holiday.laborDay", "holiday.scopeNational")
    add(8, 7, "holiday.brazilianIndependenceDay", "holiday.scopeNational")
    add(9, 12, "holiday.ourLadyOfAparecida", "holiday.scopeNational")
    add(10, 2, "holiday.allSoulsDay", "holiday.scopeNational")
    add(10, 15, "holiday.proclamationOfTheRepublic", "holiday.scopeNational")
    add(10, 20, "holiday.blackAwarenessDay", "holiday.scopeNational")
    add(11, 25, "holiday.christmasDay", "holiday.scopeNational")

    const sunday = easter(year)
    const friday = new Date(year, sunday.getMonth(), sunday.getDate() - 2, 12)
    add(friday.getMonth(), friday.getDate(), "holiday.goodFriday", "holiday.scopeNational")

    return entries.sort((left, right) => left.month - right.month || left.day - right.day)
}

function forMonth(year, month, region) {
    return forYear(year, region).filter(entry => entry.month === month)
}

function onDate(date, region) {
    return forYear(date.getFullYear(), region).find(entry =>
        entry.month === date.getMonth() && entry.day === date.getDate()) || null
}
