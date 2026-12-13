import QtQuick
import Quickshell
import "Currency.js" as Currency

StateFile {
  path: Quickshell.env("HOME") + "/.config/omarchy/switchboard.json"
  readonly property var values: custom || validate({})
  validate: data => {
    if (!data || typeof data !== "object" || Array.isArray(data)) throw new Error("Expected preferences")
    return {
      currency: Currency.codes.includes(data.currency) ? data.currency : "CZK",
      columns: [4, 5, 6].includes(data.columns) ? data.columns : 4,
      dim: [0, 0.5, 1].includes(data.dim) ? data.dim : 1,
      links: data.links !== false,
      indicators: data.indicators !== false
    }
  }
  function change(key, value) {
    const next = Object.assign({}, values)
    next[key] = value
    save(next)
  }
}
