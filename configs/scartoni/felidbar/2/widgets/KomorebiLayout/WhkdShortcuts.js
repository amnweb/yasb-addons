.pragma library

const binding = /^(\w+(?:\s*\+\s*\w+)*)\s*([:\[])\s*(.*)$/
const appCommand = /^([\w ]+)\s*:\s*(.+)$/
const keyLabels = {
    return: "Enter", escape: "Esc", back: "Backspace", capital: "Caps Lock",
    prior: "PgUp", next: "PgDn", snapshot: "PrtSc", control: "Ctrl", menu: "Alt",
    left: "←", right: "→", up: "↑", down: "↓", oem_1: ";", oem_2: "/",
    oem_3: "`", oem_4: "[", oem_5: "\\", oem_6: "]", oem_7: "'",
    oem_102: "\\", oem_plus: "+", oem_minus: "-", oem_comma: ",", oem_period: "."
}

const categoryLabels = {
    "reload whkd configuration": "reloadCategory",
    "app shortcuts - these require shell to be pwsh / powershell": "appShortcuts",
    "the apps will be focused if open, or launched if not open": "focusOrLaunchApps",
    "focus windows": "focusWindows",
    "move windows": "moveWindows",
    "stack windows": "stackWindows",
    resize: "resize",
    "manipulate windows": "manageWindows",
    "window manager options": "managerOptions",
    layouts: "layouts",
    workspaces: "workspaces",
    "move windows across workspaces": "moveAcrossWorkspaces"
}

const commandLabels = {
    "reload-configuration": "reloadKomorebi",
    "toggle-shortcuts": "toggleKomorebiShortcuts",
    close: "closeWindow",
    minimize: "minimizeWindow",
    promote: "promoteWindow",
    unstack: "unstackWindow",
    "toggle-float": "toggleFloat",
    "toggle-monocle": "toggleMonocle",
    retile: "retile",
    "toggle-pause": "toggleKomorebiPause",
    "toggle-title-bars": "toggleTitleBars"
}

function keyLabel(key) {
    const name = key.toLowerCase().replace(/^(vk_)+/, "")
    return keyLabels[name] ?? name.charAt(0).toUpperCase() + name.slice(1).replace(/_/g, " ")
}

function commandParts(line) {
    const hash = line.indexOf("#")
    return hash === -1 ? [line.trim(), ""] : [line.slice(0, hash).trim(), line.slice(hash + 1).trim()]
}

function parse(text, pauseLabel) {
    const rows = []
    let category = ""
    let block = null
    let commentedBlock = false

    for (const raw of text.split(/\r?\n/)) {
        const line = raw.trim()
        if (!line)
            continue
        if (line.startsWith("#")) {
            const comment = line.replace(/^#+\s*/, "")
            if (commentedBlock) {
                commentedBlock = !comment.startsWith("]")
            } else if (!block) {
                const disabled = comment.match(binding)
                if (disabled)
                    commentedBlock = disabled[2] === "["
                else
                    category = comment.replace(/^[-=*~\s]+|[-=*~\s]+$/g, "") || category
            }
            continue
        }
        commentedBlock = false
        const [code, note] = commandParts(line)
        if (block) {
            if (code.startsWith("]")) {
                if (block.commands.length) {
                    block.row.command = block.commands.join(" · ")
                    rows.push(block.row)
                }
                block = null
            } else {
                const app = code.match(appCommand)
                if (app)
                    block.commands.push(`${app[1].trim()}: ${app[2]}`)
            }
            continue
        }
        const pause = code.match(/^\.pause\s+(.+)$/)
        const shortcut = code.match(binding)
        if (!shortcut && !pause)
            continue
        const rawKeys = (pause ? pause[1] : shortcut[1]).split(/\s*\+\s*/)
        const row = { category, rawKeys, keys: rawKeys.map(keyLabel), note, command: "" }
        if (pause || shortcut[2] === ":") {
            row.command = pause ? pauseLabel : shortcut[3]
            if (row.command)
                rows.push(row)
        } else {
            const firstApp = shortcut[3].match(appCommand)
            block = { row, commands: firstApp ? [`${firstApp[1].trim()}: ${firstApp[2]}`] : [] }
        }
    }
    return rows
}

function normalize(text) {
    return text.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "")
}

function describe(command, t) {
    const text = command.toLowerCase()
    if (/^taskkill \/f \/im whkd\.exe;\s*start-process whkd -windowstyle hidden$/.test(text))
        return t("restartDaemon")
    if (/^if \(\$wshell\.appactivate\(['"]windows terminal['"]\) -eq \$false\) \{ start wt \}$/.test(text))
        return t("focusOrOpenTerminal")
    const komorebi = text.match(/^komorebic(?:\.exe)?\s+([\w-]+)(?:\s+(.+))?$/)
    if (!komorebi)
        return command
    const action = komorebi[1]
    const args = komorebi[2] || ""
    if (!args && Object.prototype.hasOwnProperty.call(commandLabels, action))
        return t(commandLabels[action])
    if (/^(focus|move|stack)$/.test(action) && /^(left|down|up|right)$/.test(args))
        return t(action + "Direction").arg(t(args))
    if (/^cycle-(focus|stack)$/.test(action) && /^(previous|next)$/.test(args))
        return t(action === "cycle-focus" ? "cycleFocus" : "cycleStack").arg(t(args))
    if (action === "flip-layout" && /^(horizontal|vertical)$/.test(args))
        return t("flipLayout").arg(t(args))
    if (/^(focus-workspace|move-to-workspace)$/.test(action) && /^\d+$/.test(args))
        return t(action === "focus-workspace" ? "focusWorkspace" : "moveToWorkspace").arg(String(Number(args) + 1))
    const resize = args.match(/^(horizontal|vertical) (increase|decrease)$/)
    if (action === "resize-axis" && resize)
        return t(resize[2]).arg(t(resize[1] === "horizontal" ? "width" : "height"))
    return command
}

function localize(rows, translate) {
    const t = key => translate(`komorebi.whkdText.${key}`)
    return rows.map(row => {
        const category = row.category.toLowerCase()
        const note = row.note.toLowerCase()
        const keyNote = note.match(/^(oem_\d+) is (.+)$/)
        return {
            category: Object.prototype.hasOwnProperty.call(categoryLabels, category) ? t(categoryLabels[category]) : row.category,
            originalCategory: row.category,
            rawKeys: row.rawKeys,
            keys: row.keys,
            command: row.command,
            description: describe(row.command, t),
            originalNote: row.note,
            note: note === "if shell is pwsh / powershell" ? t("powerShellNote")
                : keyNote ? t("keyNote").arg(keyNote[1]).arg(keyNote[2]) : row.note
        }
    })
}

function filter(rows, query) {
    const terms = normalize(query).trim().replace(/\s*\+\s*/g, "+").split(/\s+/).filter(term => term !== "")
    return terms.length ? rows.filter(row => {
        const searchable = normalize([row.category, row.originalCategory, row.command, row.description, row.note,
            row.originalNote, ...row.rawKeys, ...row.keys,
            row.rawKeys.join("+"), row.keys.join("+")].join(" "))
        return terms.every(term => searchable.includes(term))
    }) : rows
}
