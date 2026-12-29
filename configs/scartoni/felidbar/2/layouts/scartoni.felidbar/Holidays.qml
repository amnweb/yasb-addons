pragma Singleton

import QtQml
import Yasb

QtObject {
    readonly property string country: (Qt.locale().name.split("_")[1] ?? "").toUpperCase()
    readonly property string file: Storage.file("holidays.json")
    property var years: ({})
    property var pending: ({})

    function readCache() {
        try {
            const saved = FileStore.exists(file) ? JSON.parse(FileStore.read(file)) : null
            if (saved && typeof saved === "object" && !Array.isArray(saved))
                return saved
        } catch (error) {
            // A damaged cache can be rebuilt from the next successful response.
        }
        return {}
    }

    function index(list, year) {
        const dates = {}
        for (const item of list) {
            if (typeof item?.date !== "string" || !item.date.startsWith(`${year}-`)
                    || !/^\d{4}-\d{2}-\d{2}$/.test(item.date) || typeof item.name !== "string")
                return null
            dates[item.date] = item.name
        }
        return dates
    }

    function load(year: int) {
        if (!/^[A-Z]{2}$/.test(country) || year < 1000 || year > 9999 || years[year] || pending[year])
            return
        const key = `${country}-${year}`
        const cached = readCache()[key]
        const dates = Array.isArray(cached) ? index(cached, year) : null
        if (dates) {
            years = Object.assign({}, years, { [year]: dates })
            return
        }

        const xhr = new XMLHttpRequest()
        pending = Object.assign({}, pending, { [year]: xhr })
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return
            const remaining = Object.assign({}, pending)
            delete remaining[year]
            pending = remaining
            if (xhr.status !== 200 && xhr.status !== 204 && xhr.status !== 404)
                return
            let list = []
            if (xhr.status === 200) {
                try {
                    list = JSON.parse(xhr.responseText).filter(item => item.global === true)
                        .map(item => ({ date: item.date, name: item.localName || item.name }))
                } catch (error) {
                    return
                }
            }
            const result = index(list, year)
            if (!result)
                return
            years = Object.assign({}, years, { [year]: result })
            // Other years can finish while this request is in flight.
            const saved = readCache()
            saved[key] = list
            FileStore.write(file, JSON.stringify(saved))
        }
        xhr.open("GET", `https://date.nager.at/api/v3/PublicHolidays/${year}/${country}`)
        xhr.send()
    }

    function nameOn(day: date): string {
        return years[day.getFullYear()]?.[Qt.formatDate(day, "yyyy-MM-dd")] ?? ""
    }

    function inMonth(year: int, month: int): var {
        const dates = years[year] ?? {}
        const prefix = `${year}-${String(month + 1).padStart(2, "0")}-`
        return Object.keys(dates).filter(date => date.startsWith(prefix)).sort()
            .map(date => ({ day: Number(date.slice(8)), name: dates[date] }))
    }
}
