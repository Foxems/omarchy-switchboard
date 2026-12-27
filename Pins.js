// A pin is a desktop ID, or { id, name, group } once it has a custom name or group.
function clean(text, length) {
  return typeof text === "string" ? text.replace(/[\x00-\x1f\x7f]/g, " ").trim().slice(0, length) : ""
}

function idOf(item) { return typeof item === "string" ? item : item.id }
function groupOf(item) { return typeof item === "string" ? "" : item.group || "" }
function isShortcut(id) { return id.startsWith("switchboard://") }

function compact(id, name, group) {
  const item = { id }
  if (name) item.name = name
  if (group) item.group = group
  return name || group ? item : id
}

// Ungrouped pins come first, then groups in order of appearance, so the saved
// order is always the order on screen.
function order(items) {
  const byGroup = new Map([["", []]])
  for (const item of items) {
    const group = groupOf(item)
    if (!byGroup.has(group)) byGroup.set(group, [])
    byGroup.get(group).push(item)
  }
  return [].concat(...byGroup.values())
}

function validate(items) {
  if (!Array.isArray(items)) throw new Error("Expected a pin list")
  const unique = new Map()
  for (const item of items) {
    const id = typeof item === "string" ? item : item && item.id
    if (typeof id !== "string" || !id) throw new Error("Invalid pin")
    if (typeof item !== "string") {
      if (item.name !== undefined && (typeof item.name !== "string" || item.name.length > 64)) throw new Error("Invalid pin name")
      if (item.group !== undefined && typeof item.group !== "string") throw new Error("Invalid pin group")
    }
    if (!unique.has(id)) unique.set(id, compact(id, isShortcut(id) ? clean(item.name, 64) : "", clean(item.group, 32)))
  }
  return order(Array.from(unique.values()))
}

function change(items, id, values) {
  return order(items.map(item => {
    if (idOf(item) !== id) return item
    const next = Object.assign({ name: item.name || "", group: groupOf(item) }, values)
    return compact(id, isShortcut(id) ? clean(next.name, 64) : "", clean(next.group, 32))
  }))
}

// Dropping onto a pin takes its place and joins its group.
function move(items, id, target) {
  const from = items.findIndex(item => idOf(item) === id)
  const to = items.findIndex(item => idOf(item) === target)
  if (from < 0 || to < 0 || from === to) return items
  const next = items.slice()
  const group = groupOf(items[to])
  const crossing = group !== groupOf(items[from])
  const moved = next.splice(from, 1)[0]
  next.splice(crossing && from < to ? to - 1 : to, 0, compact(id, moved.name, group))
  return order(next)
}

function renameGroup(items, from, to) {
  const name = clean(to, 32)
  return order(items.map(item => groupOf(item) === from ? compact(idOf(item), item.name, name) : item))
}

function groupNames(items) {
  return Array.from(new Set(items.map(groupOf))).filter(Boolean)
}
