import QtQuick
import Quickshell
import Quickshell.Io

FileView {
  required property var defaults
  property var custom: null
  readonly property var keys: custom === null ? defaults : custom
  property bool ready: false
  property bool failed: false
  property var writing: null

  // Follow the dock until the first edit. An explicitly empty list is not a reset.
  path: Quickshell.env("HOME") + "/.config/omarchy/switchboard-pins.json"
  atomicWrites: true
  printErrors: false
  onLoaded: {
    try {
      const ids = JSON.parse(text())
      if (!Array.isArray(ids) || !ids.every(id => typeof id === "string" && id.length > 0))
        throw new Error("Expected desktop IDs")
      custom = Array.from(new Set(ids))
      ready = true
    } catch (error) {
      failed = true
      console.warn("Switchboard: cannot read pins", error)
    }
  }
  onLoadFailed: error => {
    ready = error === FileViewError.FileNotFound
    failed = !ready
  }
  onSaveFailed: {
    writing = null
    failed = true
  }
  onSaved: {
    failed = false
    const newer = JSON.stringify(writing) !== JSON.stringify(custom)
    writing = null
    if (newer) flush()
  }

  // Only one atomic rename may be in flight, even during rapid keyboard edits.
  function flush() {
    writing = custom
    setText(JSON.stringify(writing) + "\n")
  }

  function save(ids) {
    if (!ready) return
    custom = ids
    if (!writing) flush()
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
