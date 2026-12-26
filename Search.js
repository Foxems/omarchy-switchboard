// Search text is only a filter. Commands and their arguments are fixed here.
const shortcuts = [
  ["wifi", "", "network wifi wi-fi", "omarchy.network"],
  ["audio", "", "audio sound volume microphone", "omarchy.audio"],
  ["bluetooth", "󰂯", "bluetooth", "omarchy.bluetooth"],
  ["display", "", "display monitor screen", "omarchy.monitor"],
  ["wallpaper", "", "wallpaper background", "omarchy.image-picker", { source: "backgrounds" }],
  ["reel", "󰋩", "wallpaper reel live video playlist", "foxems.wallpaper-reel"],
  ["themePicker", "", "theme themes", "omarchy.image-picker", { source: "themes" }],
  ["shortcuts", "", "keyboard shortcuts keybindings", "omarchy.menu", { mode: "keybindings" }],
  ["settings", "", "settings setup", "omarchy.menu", { menu: "setup" }],
  ["taskManager", "󰐰", "taskline task manager tasks processes cpu ram", "foxems.taskline"],
  ["themes", "", "browse get more themes", "https://themes.omarchy.org/"],
  ["plugins", "", "browse get more plugins", "https://plugins.omarchy.org/"]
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

function search(query, apps, items, byId, translate, hasTaskline, hasReel) {
  const windowsOnly = query.startsWith("@")
  const actionsOnly = query.startsWith(">")
  const filter = normalize(query.replace(/^[@>]/, "").trim())
  const terms = filter.split(/\s+/)
  function matches(text) {
    const haystack = normalize(text)
    return terms.every(term => haystack.includes(term))
  }

  const actions = []
  const exact = []
  if (!windowsOnly) {
    for (const [key, glyph, aliases, target, payload] of shortcuts) {
      if (target === "foxems.taskline" && !hasTaskline) continue
      if (target === "foxems.wallpaper-reel" && !hasReel) continue
      const title = translate(key)
      const task = target === "foxems.taskline" && taskFilter(query)
      if (!task && !matches(title + " " + aliases)) continue
      const row = { title, glyph, command: ["omarchy-shell", "shell", "summon", target, JSON.stringify(payload || {})] }
      if (target === "foxems.wallpaper-reel") row.command = ["omarchy-shell", target, "open"]
      if (target.startsWith("https:")) row.command = ["omarchy-launch-browser", target]
      if (task) row.title += " · " + task
      if (actionsOnly || normalize(title) === filter || aliases.split(" ").includes(filter)) exact.push(row)
      else actions.push(row)
    }
    if (actionsOnly) return exact
  }

  const windows = []
  for (const item of items) {
    const app = byId.get(item.key)?.entry
    for (const win of item.windows) {
      if (!win.toplevel) continue
      const title = win.toplevel.title || app?.name || item.key
      if (!matches(title + " " + (app?.name || item.key))) continue
      windows.push({ title, win, app })
    }
  }
  if (windowsOnly) return windows
  // Keep the shell's app ranking, but don't bury open documents under long lists.
  return exact.concat(apps.slice(0, 3), windows, actions, apps.slice(3))
}
