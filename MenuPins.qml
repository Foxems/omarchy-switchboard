import QtQuick
import Quickshell

StateFile {
  required property var defaults
  // Follow the dock until the first edit. An explicitly empty list is not a reset.
  readonly property var keys: custom === null ? defaults : custom
  path: Quickshell.env("HOME") + "/.config/omarchy/switchboard-pins.json"
  validate: ids => {
    if (!Array.isArray(ids) || !ids.every(id => typeof id === "string" && id.length > 0))
      throw new Error("Expected desktop IDs")
    return Array.from(new Set(ids))
  }

  function toggle(id) {
    save(keys.includes(id) ? keys.filter(key => key !== id) : keys.concat(id))
  }

  function move(id, target) {
    const from = keys.indexOf(id)
    const to = keys.indexOf(target)
    if (from < 0 || to < 0 || from === to) return
    const next = keys.slice()
    next.splice(from, 1)
    next.splice(to, 0, id)
    save(next)
  }
}
