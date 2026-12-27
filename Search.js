// Search text is only a filter. Commands and their arguments are fixed here.
function summon(target, payload) {
  return ["omarchy-shell", "shell", "summon", target, JSON.stringify(payload || {})]
}

// Captures wait until the launcher has left the screen.
function afterClosing(command) { return ["bash", "-c", "sleep 0.3; exec " + command] }

// [group, key, glyph, aliases, command]. No command means the session ends, so
// the board asks first.
const shortcuts = [
  ["quick", "wifi", "", "network wifi wi-fi internet", summon("omarchy.network")],
  ["quick", "audio", "", "audio sound volume microphone", summon("omarchy.audio")],
  ["quick", "bluetooth", "󰂯", "bluetooth", summon("omarchy.bluetooth")],
  ["quick", "display", "", "display monitor screen resolution", summon("omarchy.monitor")],
  ["quick", "mute", "󰖁", "mute unmute silence volume", ["omarchy-audio-output-volume", "mute-toggle"]],
  ["quick", "micMute", "󰍭", "mute unmute mic microphone", ["omarchy-audio-input-mute"]],
  ["quick", "nightlight", "󰔎", "night light nightlight blue warm", ["omarchy-toggle-nightlight"]],
  ["quick", "dnd", "󰂛", "do not disturb dnd silence notifications", ["omarchy-toggle-notification-silencing"]],
  ["quick", "awake", "󰅶", "stay awake caffeine idle sleep", ["omarchy-toggle-idle"]],
  ["capture", "screenshot", "", "screenshot capture print screen", afterClosing("omarchy-capture-screenshot")],
  ["capture", "record", "", "screen record recording video capture", afterClosing("omarchy-capture-screenrecording")],
  ["capture", "copyText", "󰴑", "ocr text capture extract", afterClosing("omarchy-capture-text")],
  ["capture", "pickColor", "󰃉", "color colour picker eyedropper hex", afterClosing("hyprpicker -a")],
  ["look", "wallpaper", "", "wallpaper background", summon("omarchy.image-picker", { source: "backgrounds" })],
  ["look", "reel", "󰋩", "wallpaper reel live video playlist", ["omarchy-shell", "foxems.wallpaper-reel", "open"]],
  ["look", "themePicker", "", "theme themes", summon("omarchy.image-picker", { source: "themes" })],
  ["look", "themes", "", "browse get more themes", ["omarchy-launch-browser", "https://themes.omarchy.org/"]],
  ["look", "plugins", "", "browse get more plugins", ["omarchy-launch-browser", "https://plugins.omarchy.org/"]],
  ["system", "taskManager", "󰐰", "taskline task manager tasks processes cpu ram", summon("foxems.taskline")],
  ["system", "settings", "", "settings setup preferences", summon("omarchy.menu", { menu: "setup" })],
  ["system", "shortcuts", "", "keyboard shortcuts keybindings", summon("omarchy.menu", { mode: "keybindings" })],
  ["system", "clipboard", "󰅇", "clipboard history paste copy", summon("omarchy.clipboard")],
  ["system", "emoji", "", "emoji emojis smiley symbols", summon("omarchy.emojis")],
  ["system", "update", "󰚰", "update upgrade packages", ["omarchy-launch-floating-terminal-with-presentation", "omarchy-update"]],
  ["power", "lock", "", "lock screen", ["omarchy-system-lock"]],
  ["power", "logout", "󰍃", "log out logout sign out", null],
  ["power", "reboot", "󰜉", "restart reboot", null],
  ["power", "shutdown", "󰐥", "shut down shutdown power off poweroff turn off", null]
]

function normalize(text) {
  return text.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "")
}

function examples(query, translate) {
  const filter = normalize(query.slice(1).trim())
  return [
    ["currency", "€25 to CZK"], ["color", "#e95438"], ["ratio", "2560:1440"],
    ["subscription", "€9.99 * 12 to CZK"], ["basket", "$50 + 20 EUR to CZK"],
    ["vat", "1599 without 21% VAT"], ["change", "800 -> 920"],
    ["transfer", "100 GB at 50 Mbps"], ["speed", "50 Mbps to MB/s"],
    ["frame", "144 Hz to ms"], ["scale", "1920x1080 at 150%"],
    ["base", "255 to hex"], ["css", "24 px to rem"], ["discount", "1200 - 15%"],
    ["storage", "2.5 GiB to MiB"], ["temperature", "32 F to C"],
    ["places", "~"], ["windows", "@"], ["actions", ">"]
  ].map(([key, example]) => ({ title: example, example, detail: translate(key), glyph: "" }))
    .filter(row => normalize(row.detail + " " + row.example).includes(filter))
}

function taskFilter(query) {
  const match = /^>\s*tasks\s+(.+)$/i.exec(query.trim())
  return match ? match[1].trim().slice(0,128) : ""
}

// Edits between two words, counting swapped neighbours as one.
function distance(a, b) {
  let before = []
  let row = Array.from({ length: b.length + 1 }, (unused, i) => i)
  for (let i = 1; i <= a.length; i++) {
    const next = [i]
    for (let j = 1; j <= b.length; j++) {
      next[j] = Math.min(row[j] + 1, next[j - 1] + 1, row[j - 1] + (a[i - 1] === b[j - 1] ? 0 : 1))
      if (i > 1 && j > 1 && a[i - 1] === b[j - 2] && a[i - 2] === b[j - 1]) next[j] = Math.min(next[j], before[j - 2] + 1)
    }
    before = row
    row = next
  }
  return row[b.length]
}

// How far a mistyped word is from a text, or -1. The first letter has to be right
// and longer words may have two mistakes. Unfinished words count too. The shell's
// engine has no Unicode classes, so words are split at common punctuation.
function typo(term, text) {
  const allowed = term.length < 3 ? 0 : term.length < 6 ? 1 : 2
  let best = -1
  for (const word of normalize(text).split(/[\s&·.,:;\/()_-]+/)) {
    if (!word || word[0] !== term[0]) continue
    for (const part of new Set([word, word.slice(0, term.length), word.slice(0, term.length + 1)])) {
      if (Math.abs(part.length - term.length) > allowed) continue
      const edits = distance(term, part)
      if (edits <= allowed && (best < 0 || edits < best)) best = edits
    }
  }
  return best
}

function typos(terms, text) {
  let total = 0
  for (const term of terms) {
    const edits = typo(term, text)
    if (edits < 0) return -1
    total += edits
  }
  return total
}

// Rows carry a kind, which the list shows as a heading. Rows of one kind are
// always next to each other.
function search(query, apps, items, byId, translate, hasTaskline, hasReel) {
  const windowsOnly = query.startsWith("@")
  const actionsOnly = query.startsWith(">")
  const filter = normalize(query.replace(/^[@>]/, "").trim())
  const terms = filter.split(/\s+/).filter(Boolean)
  const task = taskFilter(query)
  function matches(text) {
    const haystack = normalize(text)
    return terms.every(term => haystack.includes(term))
  }

  const all = []
  if (!windowsOnly) {
    for (const [group, key, glyph, aliases, command] of shortcuts) {
      if (key === "taskManager" && !hasTaskline) continue
      if (key === "reel" && !hasReel) continue
      const title = translate(key)
      const row = { title, glyph, text: title + " " + aliases, kind: actionsOnly ? group : "actions" }
      if (command) row.command = command
      else row.power = key
      row.exact = normalize(title) === filter || aliases.split(" ").includes(filter)
      if (task && key === "taskManager") {
        row.title += " · " + task
        row.text = filter
      }
      all.push(row)
    }
  }
  const actions = all.filter(row => matches(row.text))
  if (actionsOnly && actions.length) return actions

  const open = []
  if (!actionsOnly) {
    for (const item of items) {
      const app = byId.get(item.key)?.entry
      for (const win of item.windows) {
        if (!win.toplevel) continue
        const title = win.toplevel.title || app?.name || item.key
        open.push({ title, win, app, text: title + " " + (app?.name || item.key), kind: windowsOnly ? "" : "windows" })
      }
    }
  }
  const windows = open.filter(row => matches(row.text))
  if (windowsOnly && windows.length) return windows

  const found = actionsOnly || windowsOnly ? [] : apps.map(row => ({ entry: row.entry, kind: "apps" }))
  if (!found.length && !windows.length && !actions.length) {
    if (!terms.length) return []
    const candidates = all.concat(open)
    if (!actionsOnly && !windowsOnly) {
      for (const row of byId.values()) candidates.push({ entry: row.entry, text: (row.entry.name || "") + " " + (row.entry.genericName || "") })
    }
    return candidates.map(row => ({ row, edits: typos(terms, row.text) })).filter(guess => guess.edits >= 0)
      .sort((a, b) => a.edits - b.edits).slice(0, 6).map(guess => Object.assign(guess.row, { kind: "guess" }))
  }

  // Keep the shell's app ranking, but don't bury open documents under long lists.
  const rest = windows.length || actions.length ? found.splice(5) : []
  for (const row of rest) row.kind = "moreApps"
  // "wifi" leads with the action, but "text" still leads with Text Editor.
  const exact = actions.some(row => row.exact) && !found.some(row => normalize(row.entry.name || "").startsWith(filter))
  if (exact) actions.sort((a, b) => b.exact - a.exact)
  return exact ? actions.concat(found, windows, rest) : found.concat(windows, actions, rest)
}
