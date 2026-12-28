import QtQuick
import Quickshell
import qs.Commons
import "plugin" as Plugin

// Every page of the board with made-up apps and windows. With FILM set, it
// saves the frames of a few transitions instead.
ShellRoot {
  id: host
  signal appsChanged()
  signal removalNeedsTerminal()
  readonly property string out: Quickshell.env("SHOTS")
  readonly property var catalog: [["Agent", "omarchy-agent"], ["Browser", "omarchy-browser"], ["Discord", "discord"], ["Folio", "folio"],
    ["Media Player", "mpv"], ["Sober", "org.vinegarhq.Sober"], ["Steam", "steam"], ["Terminal", "omarchy-terminal"]].map(([name, icon]) =>
      ({ entry: { id: name, name, icon, actions: name === "Browser" ? ["New Window", "New Incognito Window"].map(name => ({ name, execute: () => {} })) : [] } }))
  function win(workspaceId, title, minimized) { return { workspaceId, minimized: !!minimized, toplevel: { title } } }
  readonly property var items: [
    { key: "Browser", windows: [win(2, "Omarchy Manual"), win(5, "Foxems / Switchboard - GitHub")] },
    { key: "Terminal", windows: [win(1, "~/Projects")] },
    { key: "Discord", windows: [win(3, "Discord")] },
    { key: "Steam", windows: [win(4, "Steam", true)] }
  ]
  readonly property var itemsByKey: items.reduce((all, item) => Object.assign(all, { [item.key]: item }), {})
  property string runningVersion: Quickshell.env("VERSION")
  readonly property var exchange: ({ busy: false, errorKey: "", table: { date: new Date().toISOString().slice(0, 10), rates: { EUR: 1, CZK: 24.3 } }, refresh: () => {} })
  readonly property var preferences: Plugin.Preferences { path: host.out + "/settings.json" }
  readonly property var menuPins: Plugin.MenuPins { path: host.out + "/pins.json"; defaults: ["Browser", "Terminal", "Agent", "Discord", "Folio", "Steam",
    { id: "switchboard:///home/you/Projects", name: "Projects" }, { id: "switchboard://https://github.com/you", name: "GitHub" }] }
  readonly property var grouped: ["Browser", "Terminal", "Agent", "Media Player"].concat(
    ["Discord", "Steam", "Sober"].map(id => ({ id, group: "Play" })),
    [{ id: "Folio", group: "Work" }, { id: "switchboard:///home/you/Projects", name: "Projects", group: "Work" },
      { id: "switchboard://https://github.com/you", name: "GitHub", group: "Work" }])
  function isPinned(id) { return id === "Terminal" }
  function entryName(entry) { return entry.name }
  function iconSource(icon) { return Quickshell.iconPath(icon, true) }
  function sortedEntries(query) { return catalog.filter(row => row.entry.name.toLowerCase().includes(query.toLowerCase())) }

  FloatingWindow {
    visible: true
    implicitWidth: 760
    implicitHeight: 720
    Plugin.Board {
      id: board
      dock: host
      library: host
      width: implicitWidth
      height: implicitHeight
    }
  }

  function at(x, y) { return Qt.point(board.width * x, board.height * y) }
  readonly property var pages: [
    ["preview", () => {}],
    ["pinned", () => menuPins.custom = grouped],
    ["app-menu", () => board.openActions(board.pins[0].entry, at(0.2, 0.33))],
    ["groups", () => { board.closeActions(); board.openActions(board.pins[0].entry); board.showPage("groups") }],
    ["project", () => { board.closeActions(); board.openActions(board.pins[8].entry, at(0.4, 0.5)) }],
    ["power", () => { board.closeActions(); board.showPage("power", at(0.96, 0.89), true) }],
    ["all", () => { board.closeActions(); board.openSection("all") }],
    ["search", () => board.filterBy("er")],
    ["empty", () => board.filterBy("qqqq")],
    ["actions", () => board.filterBy(">")],
    ["calculator", () => board.filterBy("2.5 GiB to MiB")],
    ["color", () => board.filterBy("#e95438")],
    ["currency", () => board.filterBy("€25 to CZK")],
    ["preferences", () => { board.filterBy(""); board.openSection("pins"); board.configuring = true }]
  ]
  readonly property var films: [
    ["tabs", () => board.openSection("actions")],
    ["menu", () => { board.openSection("pins"); board.openActions(board.pins[0].entry, at(0.2, 0.33)) }],
    ["page", () => board.showPage("groups")],
    ["preferences", () => { board.closeActions(); board.configuring = true }]
  ]
  readonly property bool filming: !!Quickshell.env("FILM")
  readonly property var script: filming ? films : pages
  property int step: 0
  property int frame: 0

  function save(name, next) {
    board.grabToImage(result => {
      if (!result.saveToFile(out + "/" + name + ".png")) console.warn("Could not save", name)
      next()
    })
  }
  function advance() {
    if (step === script.length) {
      console.log("Gallery ready")
      Qt.quit()
      return
    }
    script[step][1]()
    frame = 0
    if (filming) film()
    else settle.start()
  }
  function film() {
    const start = Date.now()
    save(script[step][0] + "-" + frame, () => {
      console.log("frame", script[step][0], frame, Date.now() - start, "ms")
      if (++frame < 8) film()
      else { step++; settle.start() }
    })
  }
  Timer {
    id: settle
    interval: 350
    onTriggered: {
      if (host.filming) host.advance()
      else host.save(host.script[host.step][0], () => { host.step++; host.advance() })
    }
  }
  Timer {
    interval: 300
    running: true
    onTriggered: {
      Style.cornerRadius = Number(Quickshell.env("ROUNDING") || 0)
      board.focusSearch()
      if (host.filming) host.menuPins.custom = host.grouped
      host.advance()
    }
  }
}
