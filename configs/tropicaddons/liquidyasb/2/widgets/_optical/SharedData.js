.pragma library
// The stores of one file on every screen, so all of them show the same
var rooms = {}
function join(path, store) { rooms[path] = (rooms[path] || []).concat([store]) }
function leave(path, store) { rooms[path] = (rooms[path] || []).filter(function (other) { return other !== store }) }
function share(path, value) { (rooms[path] || []).forEach(function (store) { store.value = value }) }
function first(path) { return (rooms[path] || [])[0] }
function read(text) {
    try { return { value: JSON.parse(text), damaged: false } } catch (error) { return { value: null, damaged: String(text).trim() !== "" } }
}
