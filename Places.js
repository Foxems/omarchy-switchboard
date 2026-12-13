// A slash cannot occur in a desktop ID. Keeping the destination in the pin
// itself makes shortcuts reorderable with the existing list of desktop IDs.
const prefix = "switchboard://"

function shortcut(target, name) {
  if (typeof target !== "string" || target.length > 2048 || /[\x00-\x1f\x7f]/.test(target)) return null
  const site = /^https:\/\/([a-z0-9.-]+)(?::\d{1,5})?(?:[/?#][^\s\\]*)?$/i.exec(target)
  if (!site && !target.startsWith("/")) return null
  if (!site && target !== "/") target = target.replace(/\/+$/, "") || "/"
  const title = name || (site ? site[1] : target.split("/").pop() || "/")
  const entry = { id: prefix + target, name: title, target, web: !!site }
  return { entry, title, glyph: site ? "" : "" }
}

function fromInput(text, home) {
  if (text.startsWith("~/")) text = home + text.slice(1)
  if (text.startsWith("file:///")) {
    try { text = decodeURIComponent(text.slice(7)) } catch (error) { return null }
  }
  return shortcut(text)
}

function fromPin(key, name) {
  return key.startsWith(prefix) ? shortcut(key.slice(prefix.length), name) : null
}

function drives(text) {
  if (!text || text.length > 65536) return []
  let devices
  try { devices = JSON.parse(text).blockdevices } catch (error) { return [] }
  if (!Array.isArray(devices)) return []
  const rows = []
  for (const device of devices.slice(0, 128)) {
    const path = device?.mountpoint
    if (typeof path !== "string" || !/^\/(?:run\/media\/|media\/|mnt\/|data(?:\/|$))/.test(path)) continue
    const label = typeof device.label === "string" ? device.label.slice(0, 64) : ""
    const row = shortcut(path, label)
    if (!row) continue
    row.glyph = ""
    if (Number.isFinite(device.fsavail) && device.fsavail >= 0) row.free = device.fsavail / 1e9
    rows.push(row)
  }
  return rows
}
