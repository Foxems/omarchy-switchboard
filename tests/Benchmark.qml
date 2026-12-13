import QtQuick
import Quickshell
import "plugin" as Plugin
import "AppSearch.js" as Search

ShellRoot {
  id: host
  signal appsChanged()
  signal removalNeedsTerminal()
  property var appLibrary: host
  property var shellConfig: ({})
  property var defaultsConfig: ({})
  property var bar: null
  property string pluginId: "foxems.switchboard"
  property var catalog: DesktopEntries.applications.values
  function sortedEntries(query) { return Search.sortedEntries(catalog, query) }
  function entryName(entry) { return Search.entryName(entry) }
  function iconSource(icon) { return Quickshell.iconPath(icon, true) }
  function version(entry) { return "" }
  function refreshVersions() {}
  function refreshIcons() {}

  Plugin.Dock { id: dock; shell: host }
  property bool stock: Quickshell.env("BENCH_CASE") === "stock"
  property var component
  property var panel
  property int iteration: 0
  property double start
  property var opens: []
  property var searches: []

  function measure() {
    start = Date.now()
    panel = stock ? dock.benchGrid : component.createObject(dock, { shell: host, service: dock })
    panel.open()
    const elapsed = Date.now() - start
    if (iteration >= 5) opens.push(elapsed)
    panel.benchOverlay.contentRevealedChanged.connect(reveal)
    settle.start()
  }
  property var reveals: []
  function reveal() {
    if (!panel || !panel.benchOverlay.contentRevealed) return
    if (iteration >= 5) reveals.push(Date.now() - start)
    panel.benchOverlay.contentRevealedChanged.disconnect(reveal)
  }
  Timer {
    id: settle
    interval: 90
    onTriggered: {
      if (!host.panel.benchOverlay.contentRevealed) {
        console.error("Overlay did not reveal")
        Qt.quit()
        return
      }
      const start = Date.now()
      for (const query of ["t", "te", "ter", "term", "terminal"]) {
        if (host.stock) host.panel.setFilter(query)
        else host.panel.benchBoard.filterBy(query)
      }
      if (host.iteration >= 5) host.searches.push(Date.now() - start)
      host.panel.close()
      if (!host.stock) host.panel.destroy()
      host.panel = null
      host.iteration++
      if (host.iteration === 25) console.log("MIDPOINT")
      next.start()
    }
  }
  Timer {
    id: next
    interval: 35
    onTriggered: {
      if (host.iteration < 55) host.measure()
      else {
        console.log("RESULT", JSON.stringify({ apps: host.sortedEntries("").length, open: host.opens, reveal: host.reveals, search: host.searches }))
        console.log("IDLE")
        stop.start()
      }
    }
  }
  Timer { id: stop; interval: 4000; onTriggered: Qt.quit() }
  Timer {
    interval: 800
    running: true
    onTriggered: {
      if (!host.stock) host.component = Qt.createComponent("plugin/Menu.qml")
      console.log("START")
      host.measure()
    }
  }
}
