import QtQuick
import "../_optical/LiquidStrings.js" as Strings
import "Holidays.js" as Data

// The public holidays of one land. Made when the calendar is first opened, and only that land is read from the list.
QtObject {
    id: book

    // Two letters as Windows has them, empty or unknown for none
    property string land: ""
    readonly property var days: read(land)

    function read(land) {
        const found = { always: {}, years: {} }
        if (!Object.prototype.hasOwnProperty.call(Data.lands, land)) return found
        const split = Data.lands[land].indexOf("|")
        const spoken = Data.lands[land].slice(0, split)
        const put = (into, dates, entry) => {
            // Days of the same name in a row are numbered, and tell so only when they are more than one
            let run = [], last = 0
            const close = () => { run.forEach((code, at) => (into[code] = into[code] ?? []).push(Object.assign({ day: run.length > 1 && !entry.moved ? at + 1 : 0 }, entry))); run = [] }
            for (let at = 0; at < dates.length; at += 2) {
                const code = dates.slice(at, at + 2)
                const time = Date.UTC(2028, parseInt(code[0], 32) - 1, parseInt(code[1], 32))
                if (time - last !== 86400000) close()
                run.push(code)
                last = time
            }
            close()
        }
        Data.lands[land].slice(split + 1).split(";").forEach(row => {
            const [name, own, dates] = row.split(":")
            const entry = { text: title(parseInt(name), own === "" ? parseInt(name) : parseInt(own), spoken), moved: name.endsWith("+"), estimated: false }
            if (!dates.includes(",")) return put(found.always, dates, entry)
            dates.split(",").slice(0, Data.last - Data.first + 1).forEach((list, at) => {
                const guess = list.startsWith("~")
                put(found.years[Data.first + at] = found.years[Data.first + at] ?? {}, guess ? list.slice(1) : list, Object.assign({}, entry, { estimated: guess }))
            })
        })
        return found
    }
    // In the user's language: the land's own name if that is the one, a translation, or else English
    function title(name, own, spoken) {
        const locale = Qt.locale()
        const first = Strings.baseLanguage(locale.uiLanguages[0] ?? locale.name)
        if ((first === "nb" || first === "nn" ? "no" : first) === spoken) return Data.names[own]
        const at = Strings.supported.indexOf(Strings.chooseLanguage(locale.uiLanguages, locale.name))
        return at >= 0 && Data.words[name] ? Data.words[name].split("|")[at] || Data.names[name] : Data.names[name]
    }
    function on(date) {
        const code = (date.getMonth() + 1).toString(32) + date.getDate().toString(32)
        return (days.always[code] ?? []).concat(days.years[date.getFullYear()]?.[code] ?? [])
    }
    // The bar speaks English where it does not know the user's language. A name in that language then stands apart from
    // what is added to it, and is not numbered.
    readonly property bool mixed: {
        const locale = Qt.locale()
        return Strings.chooseLanguage(locale.uiLanguages, locale.name) !== Strings.baseLanguage(locale.uiLanguages[0] ?? locale.name)
    }
    function text(date) {
        return on(date).map(entry => {
            const name = mixed ? `\u2068${entry.text}\u2069` : entry.day ? Strings.tr("%1, day %2").arg(entry.text).arg(entry.day) : entry.text
            return entry.moved && entry.estimated ? Strings.tr("%1 (substitute day, estimated)").arg(name)
                : entry.moved ? Strings.tr("%1 (substitute day)").arg(name) : entry.estimated ? Strings.tr("%1 (estimated)").arg(name) : name
        }).join(" · ")
    }
}
