import QtQuick
import Quickshell
import "Pins.js" as Pins

StateFile {
  required property var defaults
  // Follow the dock until the first edit. An explicitly empty list is not a reset.
  readonly property var records: custom === null ? defaults : custom
  readonly property var keys: records.map(Pins.idOf)
  readonly property var groups: Pins.groupNames(records)
  path: Quickshell.env("HOME") + "/.config/omarchy/switchboard-pins.json"
  validate: Pins.validate

  function groupOf(id) {
    const index = keys.indexOf(id)
    return index < 0 ? "" : Pins.groupOf(records[index])
  }
  function toggle(id) {
    save(keys.includes(id) ? records.filter((item, i) => keys[i] !== id) : records.concat(id))
  }
  function rename(id, name) {
    if (keys.includes(id) && Pins.isShortcut(id)) save(Pins.change(records, id, { name }))
  }
  function setGroup(id, group) {
    if (keys.includes(id)) save(Pins.change(records, id, { group }))
  }
  function renameGroup(from, to) { save(Pins.renameGroup(records, from, to)) }
  function move(id, target) { save(Pins.move(records, id, target)) }
}
