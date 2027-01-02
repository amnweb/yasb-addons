.pragma library
// The notes as they are saved: { notes: [{ id, text, ink, at }], open, front }, the newest first.
// A line that starts with "- " can be ticked; a ticked one starts with "✓ " instead. There is no other markup.
var inks = ["#ffd76e", "#ff9fc0", "#8fc1ff", "#8fe0b0"]
var todo = "- ", done = "✓ "

function blank(text) { return text.trim() === "" }
// Whatever the file holds as usable notes. One of before 2027 has four sheets: each that is not empty becomes a note.
function clean(saved) {
    var notes = [], seen = {}
    if (saved && Array.isArray(saved.notes))
        saved.notes.forEach(function (note, index) {
            if (!note || typeof note.text !== "string") return
            var id = typeof note.id === "string" && note.id && !seen[note.id] ? note.id : "n" + index
            while (seen[id]) id += "_"
            seen[id] = true
            notes.push({ id: id, text: note.text, ink: inkOf(note.ink), at: typeof note.at === "number" && isFinite(note.at) ? note.at : 0 })
        })
    else if (isOld(saved))
        // When they were written is not known
        saved.texts.forEach(function (text, index) { if (typeof text === "string" && !blank(text)) notes.push({ id: "sheet" + index, text: text, ink: index % inks.length, at: 0 }) })
    notes = notes.map(function (note, index) { return [note, index] })
        .sort(function (a, b) { return b[0].at - a[0].at || a[1] - b[1] }).map(function (pair) { return pair[0] })
    var open = saved && Array.isArray(saved.notes) ? saved.open : isOld(saved) ? "sheet" + saved.sheet : ""
    return { notes: notes, open: find(notes, open) ? open : notes.length > 0 ? notes[0].id : "", front: saved && find(notes, saved.front) ? saved.front : "" }
}
function isOld(saved) { return !!saved && Array.isArray(saved.texts) && !Array.isArray(saved.notes) }
function inkOf(ink) { return typeof ink === "number" && ink % 1 === 0 && ink >= 0 && ink < inks.length ? ink : 0 }
function find(notes, id) {
    for (var i = 0; i < notes.length; ++i) if (notes[i].id === id) return notes[i]
    return null
}
// { text, item, ticked, line } for each line
function lines(text) {
    return text.split("\n").map(function (line, index) {
        var ticked = line.indexOf(done) === 0, item = ticked || line.indexOf(todo) === 0
        return { text: item ? line.slice(2) : line, item: item, ticked: ticked, line: index }
    })
}
function written(text) { return lines(text).filter(function (line) { return !blank(line.text) }) }
function title(text) { var all = written(text); return all.length > 0 ? all[0].text.trim() : "" }
function left(text) { return lines(text).filter(function (line) { return line.item && !line.ticked && !blank(line.text) }).length }
function items(text) { return lines(text).filter(function (line) { return line.item && !blank(line.text) }).length }
function ticked(text, index) {
    return text.split("\n").map(function (line, at) {
        if (at !== index) return line
        return line.indexOf(done) === 0 ? todo + line.slice(2) : line.indexOf(todo) === 0 ? done + line.slice(2) : line
    }).join("\n")
}
function changed(saved, id, part) {
    return { open: saved.open, front: saved.front, notes: saved.notes.map(function (note) { return note.id === id ? Object.assign({}, note, part) : note }) }
}
