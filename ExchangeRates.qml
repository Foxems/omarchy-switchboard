import QtQuick
import Quickshell
import Quickshell.Io
import "Currency.js" as Currency

Item {
  id: root
  property var table: null
  property string errorKey: ""
  property alias cachePath: cache.path
  readonly property bool busy: request.running

  function refresh() {
    if (busy) return
    errorKey = ""
    request.running = true
  }

  FileView {
    id: cache
    path: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/switchboard-ecb.json"
    printErrors: false
    atomicWrites: true
    onLoaded: {
      if (root.table || text().length > 4096) return
      try {
        root.table = Currency.validate(JSON.parse(text()))
      } catch (error) {
        root.errorKey = "invalidCache"
      }
    }
    onSaveFailed: root.errorKey = "cacheError"
  }

  Process {
    id: request
    command: ["curl", "-q", "--fail", "--silent", "--max-time", "8", "--max-filesize", "32768",
      "https://www.ecb.europa.eu/stats/eurofxref/eurofxref-daily.xml"]
    stdout: StdioCollector { id: response }
    onExited: exitCode => {
      const next = exitCode === 0 ? Currency.readFeed(response.text) : null
      if (!next || (root.table && next.date < root.table.date)) {
        root.errorKey = "rateError"
        return
      }
      root.table = next
      cache.setText(JSON.stringify(next) + "\n")
    }
  }
}
