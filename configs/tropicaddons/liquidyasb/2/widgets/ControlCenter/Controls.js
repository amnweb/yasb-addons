.pragma library
// Which controls the Control Center has, how large each can be, and where they go. Six small cells make a row, so a
// control is as large as a finger needs it and no larger.
var columns = 6
// The sizes of each control, the one it is added with first. "3x1" is three cells wide and one high.
var switches = ["1x1", "3x1", "2x2"], tiles = ["3x1", "1x1", "2x2"], gauges = ["2x2", "3x1", "1x1", "2x1", "3x2"], cards = ["3x3", "3x1", "1x1", "3x2", "6x2", "6x3"]
var catalog = {
    network: tiles,
    bluetooth: tiles,
    airplane: switches,
    focus: switches,
    appearance: switches,
    volume: ["1x2", "1x3", "2x2", "2x3", "3x1", "6x1", "1x1"],
    brightness: ["1x2", "1x3", "2x2", "2x3", "3x1", "6x1"],
    media: ["3x3", "3x2", "3x1", "2x2", "6x1", "6x2"],
    power: tiles,
    saver: switches,
    microphone: switches,
    record: tiles,
    chatgpt: cards,
    claude: cards,
    screenshot: switches,
    calculator: switches,
    lock: switches,
    output: tiles,
    timer: gauges,
    weather: gauges,
    cpu: gauges,
    memory: gauges,
    gpu: gauges,
    disk: gauges,
    battery: gauges,
    traffic: ["2x2", "3x1", "2x1"],
    wallpaper: switches,
    notes: ["1x1", "3x1", "2x2", "3x2"],
    bin: switches,
    files: switches,
    camera: switches
}
// How the gallery puts them together
var groups = [
    { title: "Controls", names: ["network", "bluetooth", "airplane", "focus", "appearance", "volume", "brightness", "output", "media", "microphone", "power", "saver"] },
    { title: "At a glance", names: ["weather", "timer", "cpu", "memory", "gpu", "disk", "battery", "traffic", "chatgpt", "claude"] },
    { title: "Shortcuts", names: ["screenshot", "record", "notes", "calculator", "wallpaper", "files", "bin", "camera", "lock"] }
]
// What the panel starts with. The first entry says for which grid the sizes are.
var mark = "grid:6"
// Six by five cells without a gap
var standard = [mark, "network:3x1@0,0", "media:3x3@3,0", "bluetooth:3x1@0,1", "focus:3x1@0,2", "brightness:1x2@0,3", "volume:1x2@1,3",
    "output:3x1@2,3", "microphone:1x1@5,3", "appearance:1x1@2,4", "screenshot:3x1@3,4"]
// The arrangements a new bar can start with. The settings keep the name until a control is changed, so the panel can
// still follow what the PC has. `more` are full rows below.
var gauged = [mark, "cpu:3x1@0,0", "memory:3x1@3,0", "gpu:3x1@0,1", "traffic:3x1@3,1"]
var starts = {
    plain: { first: standard, more: [] },
    music: { first: [mark, "media:6x2@0,0", "network:3x1@0,2", "bluetooth:3x1@3,2", "focus:3x1@0,3", "output:3x1@3,3", "brightness:1x2@0,4", "volume:1x2@1,4",
        "screenshot:3x1@2,4", "microphone:1x1@5,4", "appearance:3x1@2,5", "calculator:1x1@5,5"], more: [] },
    gauges: { first: standard, more: gauged }
}
// The same without Bluetooth and brightness. Laid out by hand, as tidying up leaves a gap.
var bare = [mark, "network:3x1@0,0", "media:3x3@3,0", "focus:3x1@0,1", "output:3x1@0,2", "volume:2x2@0,3", "screenshot:3x1@2,3",
    "microphone:1x1@5,3", "appearance:3x1@2,4", "calculator:1x1@5,4"]
var bareMusic = [mark, "media:6x2@0,0", "network:3x1@0,2", "focus:3x1@3,2", "output:3x1@0,3", "appearance:3x1@3,3", "volume:3x1@0,4",
    "microphone:1x1@3,4", "screenshot:1x1@4,4", "calculator:1x1@5,4"]
// Without Bluetooth alone
var wired = [mark, "network:3x1@0,0", "media:3x3@3,0", "focus:3x1@0,1", "output:3x1@0,2", "brightness:1x2@0,3", "volume:1x2@1,3",
    "screenshot:3x1@2,3", "microphone:1x1@5,3", "appearance:3x1@2,4", "calculator:1x1@5,4"]
var wiredMusic = [mark, "media:6x2@0,0", "network:3x1@0,2", "focus:3x1@3,2", "brightness:1x2@0,3", "volume:1x2@1,3", "output:3x1@2,3",
    "microphone:1x1@5,3", "appearance:1x1@2,4", "screenshot:3x1@3,4"]
// Lists saved when a row had four large cells
var before = { "1x1": "1x1", "2x1": "3x1", "1x2": "1x2", "2x2": "3x3", "4x1": "6x1" }
var names = Object.keys(catalog)

function cells(size) { return { w: Number(size[0]), h: Number(size[2]) } }
function box(item) { var size = cells(item.size); return { x: item.x, y: item.y, w: size.w, h: size.h } }
function meet(a, b) { return a.x < b.x + b.w && b.x < a.x + a.w && a.y < b.y + b.h && b.y < a.y + a.h }
function at(item, x, y) { return { name: item.name, size: item.size, x: x, y: y } }
function indexOf(items, name) {
    for (var i = 0; i < items.length; ++i) if (items[i].name === name) return i
    return -1
}
function rowsOf(items) {
    return items.reduce(function (most, item) { return Math.max(most, item.y + cells(item.size).h) }, 0)
}
function free(items, spot) {
    return spot.x >= 0 && spot.y >= 0 && spot.x + spot.w <= columns && items.every(function (item) { return !meet(box(item), spot) })
}
function holes(items) {
    return items.reduce(function (left, item) { var size = cells(item.size); return left - size.w * size.h }, rowsOf(items) * columns)
}
// The first free place from the top, or the free place closest to one
function firstFree(items, size) {
    for (var y = 0; ; ++y)
        for (var x = 0; x + size.w <= columns; ++x)
            if (free(items, { x: x, y: y, w: size.w, h: size.h })) return { x: x, y: y }
}
function closestFree(items, size, x, y) {
    var best = null, nearest = Infinity, end = rowsOf(items)
    for (var j = 0; j <= end; ++j)
        for (var i = 0; i + size.w <= columns; ++i) {
            // A row that would have to be added is the last choice
            var far = Math.hypot(i - x, (j - y) * 1.2) + Math.max(0, j + size.h - end) * 4
            if (far < nearest && free(items, { x: i, y: j, w: size.w, h: size.h })) { best = { x: i, y: j }; nearest = far }
        }
    return best
}

// The saved list, "name:size@x,y" each, without what is unknown or there twice. One without a place gets the first free one.
function read(list) {
    var seen = {}, all = [], old = list[0] !== mark
    for (var i = 0; i < list.length; ++i) {
        var parts = /^(\w+):(\dx\d)(?:@(\d),(\d+))?$/.exec(String(list[i])), sizes = parts && catalog.hasOwnProperty(parts[1]) ? catalog[parts[1]] : null
        if (!sizes || seen[parts[1]]) continue
        seen[parts[1]] = true
        var size = old ? before[parts[2]] : parts[2]
        all.push({ name: parts[1], size: sizes.indexOf(size) < 0 ? sizes[0] : size, x: parts[3] === undefined ? -1 : Number(parts[3]), y: parts[3] === undefined ? -1 : Number(parts[4]) })
    }
    var placed = [], result = []
    all.forEach(function (item) { if (item.x >= 0 && item.y < 40 && free(placed, box(item))) placed.push(item) })
    all.forEach(function (item) {
        if (placed.indexOf(item) < 0) {
            var spot = firstFree(placed, cells(item.size))
            item = at(item, spot.x, spot.y)
            placed.push(item)
        }
        result.push(item)
    })
    return squeezed(result)
}
function write(items) { return [mark].concat(items.map(function (item) { return item.name + ":" + item.size + "@" + item.x + "," + item.y })) }

// Rows with nothing in them are taken out. Gaps beside a control stay, so nothing moves that was not touched.
function squeezed(items) {
    for (var y = rowsOf(items) - 1; y >= 0; --y)
        if (free(items, { x: 0, y: y, w: columns, h: 1 }))
            items = items.map(function (item) { return item.y > y ? at(item, item.x, item.y - 1) : item })
    return items
}
// `item` takes its place. What is in the way goes to the closest free one.
function pushed(items, item) {
    var spot = box(item), fixed = [item], away = []
    items.forEach(function (other) { if (other.name !== item.name) (meet(box(other), spot) ? away : fixed).push(other) })
    away.sort(function (a, b) { var one = cells(a.size), two = cells(b.size); return two.w * two.h - one.w * one.h || a.y - b.y || a.x - b.x })
    away.forEach(function (other) {
        var next = closestFree(fixed, cells(other.size), other.x, other.y)
        fixed.push(at(other, next.x, next.y))
    })
    return inOrder(items, fixed)
}
function inOrder(items, changed) {
    return items.map(function (item) { return changed[indexOf(changed, item.name)] })
}
// Two blocks of the same size change places with all that is in them, or null if one cuts through a control
function swapped(items, a, b) {
    if (meet(a, b)) return null
    var result = []
    for (var i = 0; i < items.length; ++i) {
        var item = items[i], spot = box(item), from = meet(spot, a) ? a : meet(spot, b) ? b : null
        if (!from) { result.push(item); continue }
        if (spot.x < from.x || spot.y < from.y || spot.x + spot.w > from.x + from.w || spot.y + spot.h > from.y + from.h) return null
        var to = from === a ? b : a
        result.push(at(item, item.x - from.x + to.x, item.y - from.y + to.y))
    }
    return result
}
// The panel with one control moved to a place: of all ways to make room, the one that leaves the fewest gaps
// and moves the others the least
function dropped(items, name, x, y) {
    var item = items[indexOf(items, name)]
    if (!item) return items
    var size = cells(item.size), own = box(item)
    x = Math.max(0, Math.min(columns - size.w, Math.round(x)))
    y = Math.max(0, Math.min(rowsOf(items), Math.round(y)))
    if (x === item.x && y === item.y) return items
    var best = null, least = Infinity
    function weigh(next) {
        if (!next) return
        next = squeezed(next)
        var cost = holes(next) * 0.8
        for (var i = 0; i < next.length; ++i) {
            var far = next[i].name === name ? Math.hypot(next[i].x - x, next[i].y - y) * 3 : Math.hypot(next[i].x - items[i].x, next[i].y - items[i].y) * 0.3
            cost += far
        }
        if (cost < least - 0.001) { least = cost; best = next }
    }
    weigh(pushed(items, at(item, x, y)))
    weigh(swapped(items, own, { x: x, y: y, w: size.w, h: size.h }))
    // Held over a larger one, the control changes places with it together with its neighbours
    items.forEach(function (other) {
        var big = box(other)
        if (other.name === name || !meet(big, { x: x, y: y, w: size.w, h: size.h }) || big.w < size.w || big.h < size.h) return
        for (var j = Math.max(0, own.y + own.h - big.h); j <= own.y; ++j)
            for (var i = Math.max(0, own.x + own.w - big.w); i <= Math.min(own.x, columns - big.w); ++i)
                weigh(swapped(items, { x: i, y: j, w: big.w, h: big.h }, big))
    })
    return best
}
function resized(items, name, size) {
    var item = items[indexOf(items, name)]
    if (!item || item.size === size || catalog[name].indexOf(size) < 0) return items
    var was = cells(item.size), now = cells(size), best = null, least = Infinity
    // It grows to the right and down, or to the left where that leaves less disorder. A narrower one stays where it is.
    for (var x = Math.max(0, Math.min(item.x, item.x + was.w - now.w)); x <= item.x; ++x) {
        if (x + now.w > columns) continue
        var next = squeezed(pushed(items, { name: name, size: size, x: x, y: item.y })), cost = holes(next) + (item.x - x) * 0.5
        for (var i = 0; i < next.length; ++i) if (next[i].name !== name) cost += Math.hypot(next[i].x - items[i].x, next[i].y - items[i].y) * 0.3
        if (cost < least - 0.001) { least = cost; best = next }
    }
    return best || items
}
// The size closest to one that was pulled to, in cells. The one it has is kept until another is clearly closer.
function nearestSize(name, w, h, kept) {
    var sizes = catalog[name], best = sizes[0], nearest = Infinity
    for (var i = 0; i < sizes.length; ++i) {
        var size = cells(sizes[i]), far = Math.hypot(size.w - w, size.h - h) - (sizes[i] === kept ? 0.15 : 0)
        if (far < nearest) { nearest = far; best = sizes[i] }
    }
    return best
}
function area(size) { return cells(size).w * cells(size).h }
// The sizes of a control, the smallest first
function sizesOf(name) { return (catalog[name] || []).slice().sort(function (a, b) { return area(a) - area(b) || cells(a).w - cells(b).w }) }
function nextSize(name, size) { var order = sizesOf(name); return order[(order.indexOf(size) + 1) % order.length] }
function without(items, name) { return squeezed(items.filter(function (item) { return item.name !== name })) }
// A saved arrangement without a control the PC has nothing for. If it had no gaps the rest closes up.
function leftOut(items, name) {
    if (indexOf(items, name) < 0) return items
    return holes(items) === 0 ? tidied(without(items, name)) : without(items, name)
}
// What to save when that one was changed from `shown` to `next`: the control goes back to where it was, and so does
// all that only closed up. Where that is no longer free it gets the closest place.
function putBack(items, name, shown, next) {
    var own = items[indexOf(items, name)]
    if (!own || indexOf(next, name) >= 0) return next
    var all = [own], fits = next.every(function (item) {
        var was = shown[indexOf(shown, item.name)], old = items[indexOf(items, item.name)]
        if (was && old && was.size === item.size && was.x === item.x && was.y === item.y) item = old
        return free(all, box(item)) && all.push(item)
    })
    if (fits) return squeezed(all)
    var spot = closestFree(next, cells(own.size), own.x, own.y)
    return next.concat([at(own, spot.x, spot.y)])
}
// The free places, each as large as it can be, from the top
function gaps(items) {
    var result = [], rows = rowsOf(items)
    function open(x, y, w, h) {
        var spot = { x: x, y: y, w: w, h: h }
        return free(items, spot) && result.every(function (other) { return !meet(other, spot) })
    }
    for (var y = 0; y < rows; ++y)
        for (var x = 0; x < columns; ++x) {
            if (!open(x, y, 1, 1)) continue
            var w = 1, h = 1
            while (x + w < columns && w < 3 && open(x, y, w + 1, 1)) ++w
            while (y + h < rows && h < 3 && open(x, y, w, h + 1)) ++h
            result.push({ x: x, y: y, w: w, h: h })
        }
    return result
}
// A new control goes into the gap it was chosen for, as large as fits there, or into the first gap that takes it as it is
function added(items, name, gap) {
    if (indexOf(items, name) >= 0) return items
    var order = sizesOf(name).reverse()
    if (gap) for (var i = 0; i < order.length; ++i) {
        var size = cells(order[i])
        if (size.w <= gap.w && size.h <= gap.h && free(items, { x: gap.x, y: gap.y, w: size.w, h: size.h }))
            return items.concat([{ name: name, size: order[i], x: gap.x, y: gap.y }])
    }
    var spot = firstFree(items, cells(catalog[name][0]))
    return items.concat([{ name: name, size: catalog[name][0], x: spot.x, y: spot.y }])
}

// The same controls with as few gaps as possible: put in another order, and what is next to a gap that is left grows into it
function tidied(items) {
    if (holes(items) === 0) return items
    var start = items.slice().sort(function (a, b) { return a.y - b.y || a.x - b.x })
    function laid(order) {
        var placed = []
        order.forEach(function (item) { var spot = firstFree(placed, cells(item.size)); placed.push(at(item, spot.x, spot.y)) })
        return placed
    }
    var best = null, order = start, least = Infinity, seed = 7
    function random(n) { seed = (seed * 48271) % 2147483647; return seed % n }
    function tryOne(next) {
        var set = laid(next), cost = holes(set) * 4
        set.forEach(function (item) { var was = items[indexOf(items, item.name)]; cost += Math.hypot(item.x - was.x, item.y - was.y) * 0.3 })
        if (cost < least) { least = cost; best = set; order = next }
    }
    tryOne(start)
    for (var n = 0; n < 260 && items.length > 1; ++n) {
        var next = order.slice()
        for (var k = random(3); k >= 0; --k) next.splice(random(items.length), 0, next.splice(random(items.length), 1)[0])
        tryOne(next)
    }
    best = grown(best)
    var where = grown(items)
    // Growing alone is enough if it leaves no more gaps, as then everything stays where it was
    return inOrder(items, holes(where) <= holes(best) ? where : best)
}
function grown(items) {
    for (var again = true; again;) {
        again = false
        var rows = rowsOf(items)
        search: for (var i = 0; i < items.length; ++i) {
            var others = items.filter(function (item, index) { return index !== i }), was = box(items[i]), order = sizesOf(items[i].name)
            for (var n = 0; n < order.length; ++n) {
                var now = cells(order[n])
                if (now.w < was.w || now.h < was.h || order[n] === items[i].size) continue
                for (var x = was.x + was.w - now.w; x <= was.x; ++x) for (var y = was.y + was.h - now.h; y <= was.y; ++y) {
                    if (y + now.h > rows || !free(others, { x: x, y: y, w: now.w, h: now.h })) continue
                    items = items.slice()
                    items[i] = { name: items[i].name, size: order[n], x: x, y: y }
                    again = true
                    break search
                }
            }
        }
    }
    return items
}

function startOf(list) { var found = /^start:(\w+)$/.exec(String(list[0])); return found && starts.hasOwnProperty(found[1]) ? found[1] : "" }
// One of the arrangements for this PC: without the controls it has nothing for, and with those of a laptop if it has a battery
function started(name, pc) {
    var start = starts[name], all = read(start.first), rows = start.more
    var items = all.filter(function (item) { return (item.name !== "bluetooth" || pc.bluetooth) && (item.name !== "brightness" || pc.brightness) })
    if (!pc.bluetooth && !pc.brightness) items = read(name === "music" ? bareMusic : bare)
    else if (!pc.bluetooth) items = read(name === "music" ? wiredMusic : wired)
    else if (items.length < all.length) items = tidied(squeezed(items))
    function below(list) { var end = rowsOf(items); items = items.concat(read(list).map(function (item) { return at(item, item.x, item.y + end) })) }
    if (rows.length) below(rows)
    if (pc.battery) below([mark, "battery:2x1@0,0", "saver:1x1@2,0", "airplane:3x1@3,0"])
    return items
}
