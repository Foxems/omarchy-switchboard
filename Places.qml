import QtQuick
import QtCore
import Quickshell
import Quickshell.Io
import qs.Commons as Commons
import "Places.js" as Paths

Item {
  id: root
  required property bool browsing
  required property var strings
  signal launch(var argv)
  readonly property string home: Quickshell.env("HOME")
  property var volumes: []
  property string missing: ""
  readonly property var rows: {
    if (!browsing) return []
    const paths = [
      ["home", home],
      ["downloads", StandardPaths.writableLocation(StandardPaths.DownloadLocation)],
      ["documents", StandardPaths.writableLocation(StandardPaths.DocumentsLocation)],
      ["pictures", StandardPaths.writableLocation(StandardPaths.PicturesLocation)]
    ]
    const seen = new Set()
    const result = []
    for (const [key, url] of paths) {
      const row = Paths.fromInput(String(url), home)
      if (!row || seen.has(row.entry.id)) continue
      seen.add(row.entry.id)
      row.title = strings.t(key)
      result.push(row)
    }
    for (const volume of volumes) {
      if (seen.has(volume.entry.id)) continue
      seen.add(volume.entry.id)
      const detail = volume.free === undefined ? "" : strings.t("free").arg(Commons.I18n.formatNumber(volume.free, 1))
      result.push(Object.assign({}, volume, { detail }))
    }
    return result
  }

  onBrowsingChanged: if (browsing) scan.running = true
  Process {
    id: scan
    command: ["lsblk", "--json", "--list", "--bytes", "--output", "MOUNTPOINT,LABEL,FSAVAIL"]
    stdout: StdioCollector { id: volumesText }
    onExited: code => root.volumes = code === 0 ? Paths.drives(volumesText.text) : []
  }

  function open(entry, mode) {
    if (entry.web) {
      launch(["omarchy-launch-browser", entry.target])
      return
    }
    if (check.running) return
    missing = ""
    check.path = entry.target
    check.mode = mode || "files"
    check.running = true
  }

  // Avoid starting a terminal in the wrong directory when a drive is detached.
  Process {
    id: check
    property string path
    property string mode
    command: ["test", "-d", path]
    onExited: code => {
      if (code !== 0) root.missing = path
      else if (mode === "terminal") root.launch(["omarchy-launch-terminal", "--dir=" + path])
      else if (mode === "editor") root.launch(["omarchy-launch-editor", path])
      else root.launch(["xdg-open", path])
    }
  }
}
