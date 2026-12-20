.pragma library

function textDefaults(vertical) {
    return {
        ActiveWindow: !vertical, Bluetooth: false, Clock: true, Drives: !vertical,
        KomorebiLayout: !vertical, Media: !vertical, Notes: false, Notifications: true,
        SystemUpdates: false, Todo: false, Volume: !vertical, Weather: true
    }
}

function textKey(name, vertical) {
    return (vertical ? "vertical:" : "horizontal:") + name
}

function widgetText(vertical, overrides) {
    const labels = textDefaults(vertical)
    for (const name of Object.keys(labels)) {
        const value = overrides[textKey(name, vertical)]
        if (typeof value === "boolean")
            labels[name] = value
    }
    return labels
}

// Store only exceptions to the original pairs, independent of order and position.
const tools = ["Notes", "Todo", "local.clipboardhistory", "Wallpapers"]
const defaultPairs = ["Clock|Weather", "KomorebiLayout|KomorebiWorkspaces", "AudioVisualizer|Media", "Media|Volume"]

function linkKey(a, b) {
    return a < b ? a + "|" + b : b + "|" + a
}

function linked(a, b, overrides) {
    const key = linkKey(a, b)
    const standard = defaultPairs.includes(key) || (tools.includes(a) && tools.includes(b))
    return standard !== overrides.includes(key)
}

function namedBar(text, name) {
    if (!/^[a-zA-Z0-9_-]+$/.test(name))
        return null
    const bars = /^bars:[ \t]*(?:#[^\r\n]*)?\r?\n((?:^[ \t]+[^\r\n]*\r?\n?|^#[^\r\n]*\r?\n?|^\r?\n)*)/m.exec(text)
    if (!bars)
        return null
    const bar = new RegExp("^  " + name
        + ":[ \\t]*(?:#[^\\r\\n]*)?\\r?\\n((?:^ {4}[^\\r\\n]*\\r?\\n?|^[ \\t]*(?:#[^\\r\\n]*)?\\r?\\n)*)", "m").exec(bars[1])
    if (!bar)
        return null
    return {
        body: bar[1],
        offset: bars.index + bars[0].length - bars[1].length + bar.index + bar[0].length - bar[1].length
    }
}

function systemOptions(text, name) {
    const newline = text.includes("\r\n") ? "\r\n" : "\n"
    const bar = namedBar(text, name)
    let screens = null
    if (bar) {
        const headers = bar.body.match(/^ {4}(?:screens|"screens"|'screens')[ \t]*:/gm) ?? []
        if (headers.length === 0) {
            screens = { value: "all", token: "", offset: bar.offset, prefix: "    screens:" + newline + "      - ", suffix: newline }
        } else if (headers.length === 1) {
            const inline = /^( {4}(?:screens|"screens"|'screens')[ \t]*:[ \t]*\[[ \t]*)(primary|"primary"|'primary'|"\*\*?"|'\*\*?')[ \t]*\][ \t]*(?:#[^\r\n]*)?\r?$/m
            const block = /^ {4}(?:screens|"screens"|'screens')[ \t]*:[ \t]*(?:#[^\r\n]*)?\r?\n((?:^ {5,}[^\r\n]*\r?\n?|^[ \t]*(?:#[^\r\n]*)?\r?\n)*)/m.exec(bar.body)
            const item = /^( {6}-[ \t]+)(primary|"primary"|'primary'|"\*\*?"|'\*\*?')[ \t]*(?:#[^\r\n]*)?\r?$/m
            const list = block ? block[1] : ""
            const entry = block ? item.exec(list) : inline.exec(bar.body)
            if (entry && (!block || list.replace(item, "").split(/\r?\n/).every(line => /^[ \t]*(?:#.*)?$/.test(line)))) {
                const start = block ? block.index + block[0].length - list.length : 0
                const token = entry[2]
                const offset = bar.offset + start + entry.index + entry[1].length
                screens = { value: token.includes("primary") ? "primary" : "all", token: token, offset: offset }
            }
        }
    }

    const updateHeaders = text.match(/^(?:update_check|"update_check"|'update_check')[ \t]*:/gm) ?? []
    const update = /^((?:update_check|"update_check"|'update_check')[ \t]*:[ \t]*)(true|false)[ \t]*(?:#[^\r\n]*)?\r?$/m.exec(text)
    const barsOffset = text.search(/^bars[ \t]*:/m)
    const updates = updateHeaders.length === 1 && update
        ? { value: update[2] === "true", token: update[2], offset: update.index + update[1].length }
        : updateHeaders.length === 0 && barsOffset >= 0
            ? { value: true, token: "", offset: barsOffset, prefix: "update_check: ", suffix: newline }
            : null
    return { screens: screens, updates: updates }
}

function withSystemOptions(text, current, screens, updates) {
    const edits = []
    if (current.screens && screens !== current.screens.value)
        edits.push({ field: current.screens, token: screens === "primary" ? "primary" : '"*"' })
    if (current.updates && updates !== current.updates.value)
        edits.push({ field: current.updates, token: String(updates) })
    for (const { field, token } of edits.sort((a, b) => b.field.offset - a.field.offset)) {
        text = text.slice(0, field.offset) + (field.prefix ?? "") + token + (field.suffix ?? "")
            + text.slice(field.offset + field.token.length)
    }
    return text
}

var disabledMarker = "# yasb-disabled: "
var widgetLine = /^( {8})(# yasb-disabled: )?(-[ \t]+(["']?)([A-Za-z0-9_.-]+)\4(?:[ \t]+#[^\r]*)?[ \t]*)(\r?)$/
var slotLine = /^( {6}(["']?)(left|center|right|top|bottom)\2:)([ \t]+\[\])?([ \t]*(?:#[^\r]*)?)(\r?)$/

function slotNames(vertical) {
    return vertical ? ["top", "center", "bottom"] : ["left", "center", "right"]
}

function marginKeys(edge) {
    const vertical = edge === "left" || edge === "right"
    const opposite = { top: "bottom", bottom: "top", left: "right", right: "left" }
    return [edge, opposite[edge], vertical ? "top" : "left", vertical ? "bottom" : "right"]
}

function marginLine(key) {
    return new RegExp("^( {6}(?:" + key + "|'" + key + "'|\"" + key + "\"):[ \\t]*)(\\d+)([ \\t]*(?:#[^\\r\\n]*)?)(\\r?)$", "m")
}

// Preserve comments and line endings instead of serializing the whole configuration.
function margins(text, name) {
    const bar = namedBar(text, name)
    const block = bar && /^    margin:[ \t]*(?:#[^\r\n]*)?\r?\n((?:^ {6}[^\r\n]*\r?\n?|^[ \t]*(?:#[^\r\n]*)?\r?\n)*)/m.exec(bar.body)
    if (!block)
        return null
    const values = {}
    for (const key of ["top", "bottom", "left", "right"]) {
        const line = marginLine(key).exec(block[1])
        if (!line || !Number.isSafeInteger(Number(line[2])))
            return null
        values[key] = Number(line[2])
        // Early previews included the Windows taskbar in the bottom margin.
        if (key === "bottom") {
            values.bottom -= Number(/ # yasb-workarea:(\d+)$/.exec(line[3])?.[1] ?? 0)
            if (values.bottom < 0)
                return null
        }
    }
    const offset = bar.offset + block.index + block[0].length - block[1].length
    return { text, offset, body: block[1], values }
}

function withMargins(current, edge, values) {
    let body = current.body
    marginKeys(edge).forEach((key, index) => {
        body = body.replace(marginLine(key), (_, prefix, value, suffix, newline) => {
            const comment = key === "bottom" ? suffix.replace(/ # yasb-workarea:\d+$/, "") : suffix
            return prefix + values[index] + comment + newline
        })
    })
    return current.text.slice(0, current.offset) + body + current.text.slice(current.offset + current.body.length)
}

var edgeField = /^(    edge:[ \t]*(["']?))(top|bottom|left|right)(?=\2[ \t]*(?:#[^\r\n]*)?\r?$)/m

function withEdge(text, name, oldEdge, edge) {
    const bar = namedBar(text, name)
    const widgets = widgetBlock(text, name)
    if (!bar || !widgets || edgeField.exec(bar.body)?.[3] !== oldEdge)
        return null
    const vertical = edge === "left" || edge === "right"
    if (vertical !== widgets.vertical) {
        const names = slotNames(vertical)
        for (const i of [0, 2]) {
            const line = widgets.groups[i].index
            widgets.lines[line] = widgets.lines[line].replace(/\w+/, names[i])
        }
    }
    const offset = widgets.offset - bar.offset
    const body = bar.body.slice(0, offset) + widgets.lines.join("\n") + bar.body.slice(offset + widgets.body.length)
    return text.slice(0, bar.offset) + body.replace(edgeField, "$1" + edge) + text.slice(bar.offset + bar.body.length)
}

function layoutProfile(text, name) {
    const block = widgetBlock(text, name)
    const edge = edgeField.exec(namedBar(text, name)?.body ?? "")?.[3]
    const margin = margins(text, name)
    const system = systemOptions(text, name)
    if (!block || !edge || !margin || !system.screens || !system.updates
            || block.vertical !== (edge === "left" || edge === "right"))
        return null
    const groups = block.groups.map(group => group.entries.map(entry => ({ name: entry.name, enabled: entry.enabled })))
    const ids = [].concat(...groups).map(entry => entry.name)
    if (new Set(ids).size !== ids.length)
        return null
    return { edge, margins: margin.values, screens: system.screens.value, updates: system.updates.value, groups }
}

function mergeLayout(text, name, profile) {
    const current = layoutProfile(text, name)
    if (!current || !["top", "bottom", "left", "right"].includes(profile?.edge)
            || !["all", "primary"].includes(profile.screens) || typeof profile.updates !== "boolean"
            || !Array.isArray(profile.groups) || profile.groups.length !== 3 || !profile.groups.every(Array.isArray))
        return null
    const values = marginKeys(profile.edge).map(key => profile.margins?.[key])
    if (!values.every(value => Number.isSafeInteger(value) && value >= 0))
        return null
    const block = widgetBlock(text, name)
    const available = new Map()
    for (const group of block.groups)
        for (const entry of group.entries)
            available.set(entry.name, entry)

    const selection = {}
    const seen = new Set()
    const groups = [[], [], []]
    for (let i = 0; i < groups.length; ++i) {
        for (const saved of profile.groups[i]) {
            if (typeof saved?.name !== "string" || typeof saved.enabled !== "boolean" || seen.has(saved.name))
                return null
            seen.add(saved.name)
            const entry = available.get(saved.name)
            if (entry) {
                groups[i].push(entry)
                selection[entry.index] = saved.enabled
            }
        }
    }
    // Anchor new widgets to the next surviving neighbor in their default slot.
    block.groups.forEach((group, i) => {
        const target = groups[i]
        let next = target.length
        for (let j = group.entries.length - 1; j >= 0; --j) {
            const entry = group.entries[j]
            if (!seen.has(entry.name))
                target.splice(next, 0, entry)
            else if (target.includes(entry))
                next = target.indexOf(entry)
        }
    })
    let result = withWidgets(text, block, groups, selection)
    result = withEdge(result, name, current.edge, profile.edge)
    const margin = result && margins(result, name)
    if (!margin)
        return null
    result = withMargins(margin, profile.edge, values)
    result = withSystemOptions(result, systemOptions(result, name), profile.screens, profile.updates)
    return layoutProfile(result, name) ? result : null
}

function widgetBlock(text, name) {
    const bar = namedBar(text, name)
    const block = bar && /^    widgets:[ \t]*(?:#[^\r\n]*)?\r?\n((?:^ {6}[^\r\n]*\r?\n?|^[ \t]*(?:#[^\r\n]*)?\r?\n)*)/m.exec(bar.body)
    if (!block)
        return null

    const lines = block[1].split("\n")
    const slots = {}
    let current = null
    for (let index = 0; index < lines.length; ++index) {
        const header = slotLine.exec(lines[index])
        if (header) {
            const slot = header[3]
            if (slots[slot])
                return null
            current = { index: index, empty: !!header[4], entries: [] }
            slots[slot] = current
            continue
        }
        const widget = widgetLine.exec(lines[index])
        if (widget && current) {
            if (current.empty && !widget[2])
                return null
            current.entries.push({ index: index, name: widget[5], enabled: !widget[2] })
        } else if (!/^[ \t]*(?:#[^\r]*)?\r?$/.test(lines[index])
                || lines[index].trim().startsWith(disabledMarker.trim())) {
            return null
        }
    }
    const vertical = !!slots.top
    const groups = slotNames(vertical).map(slot => slots[slot])
    if (Object.keys(slots).length !== 3 || groups.some(group => !group || group.empty === group.entries.some(widget => widget.enabled)))
        return null

    return {
        body: block[1], lines: lines, groups: groups, vertical: vertical,
        offset: bar.offset + block.index + block[0].length - block[1].length
    }
}

function withWidgets(text, block, groups, selection) {
    const lines = block.lines.slice()
    const edits = block.groups.map((group, index) => ({
        group: group, entries: groups[index]
    })).sort((a, b) => b.group.index - a.group.index)

    for (const { group, entries } of edits) {
        const header = slotLine.exec(lines[group.index])
        const hasEnabled = entries.some(entry => selection[entry.index] ?? entry.enabled)
        if (group.empty === hasEnabled) {
            lines[group.index] = header[1] + (hasEnabled ? "" : " []") + header[5] + header[6]
        }

        // Reuse existing list positions so standalone YAML comments stay in place.
        const reordered = entries.map(entry => {
            const line = widgetLine.exec(block.lines[entry.index])
            const enabled = selection[entry.index] ?? entry.enabled
            return line[1] + (enabled ? "" : disabledMarker) + line[3]
        })
        for (let index = 0; index < group.entries.length; ++index) {
            const position = group.entries[index].index
            const ending = block.lines[position].endsWith("\r") ? "\r" : ""
            lines[position] = index < reordered.length ? reordered[index] + ending : null
        }
        const overflow = reordered.slice(group.entries.length)
        if (overflow.length > 0) {
            const last = group.entries.length > 0 ? group.entries[group.entries.length - 1].index : group.index
            const ending = header[6] || (block.body.includes("\r\n") ? "\r" : "")
            if (last === block.lines.length - 1)
                lines[last] += ending
            lines.splice(last + 1, 0, ...overflow.map(line => line + ending))
        }
    }
    let body = lines.filter(line => line !== null).join("\n")
    if (!block.body.endsWith("\n"))
        body = body.replace(/\r?\n?$/, "")
    return text.slice(0, block.offset) + body + text.slice(block.offset + block.body.length)
}
