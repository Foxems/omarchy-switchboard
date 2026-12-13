import QtQuick
import Quickshell

StateFile {
  required property var defaults
  // Follow the dock until the first edit. An explicitly empty list is not a reset.
  readonly property var records: custom === null ? defaults : custom
  readonly property var keys: records.map(item => typeof item === "string" ? item : item.id)
  path: Quickshell.env("HOME") + "/.config/omarchy/switchboard-pins.json"
  validate: ids => {
    if (!Array.isArray(ids)) throw new Error("Expected a pin list")
    const unique = new Map()
    for (const item of ids) {
      if (typeof item === "string" && item) unique.set(item, item)
      else if (typeof item?.id === "string" && item.id.startsWith("switchboard://") &&
               typeof item.name === "string" && item.name.length <= 64)
        unique.set(item.id, { id: item.id, name: item.name })
      else throw new Error("Invalid pin")
    }
    return Array.from(unique.values())
  }

  function toggle(id) {
    save(keys.includes(id) ? records.filter((item, i) => keys[i] !== id) : records.concat(id))
  }

  function rename(id, text) {
    const index = keys.indexOf(id)
    if (index < 0 || !id.startsWith("switchboard://")) return
    const next = records.slice()
    const name = text.trim().slice(0, 64)
    next[index] = name ? { id, name } : id
    save(next)
  }

  function move(id, target) {
    const from = keys.indexOf(id)
    const to = keys.indexOf(target)
    if (from < 0 || to < 0 || from === to) return
    const next = records.slice()
    const moved = next.splice(from, 1)[0]
    next.splice(to, 0, moved)
    save(next)
  }
}
