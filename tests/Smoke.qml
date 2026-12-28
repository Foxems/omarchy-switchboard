import QtQuick
import QtTest
import Quickshell
import qs.Commons
import "plugin" as Plugin

ShellRoot {
  id: host
  signal removalNeedsTerminal()
  property var apps: ["Files", "Editor", "Browser"].map(name => ({ entry: { id: name, name } }))
  property var items: [{ key: "Editor", windows: [
    { workspaceId: 1, toplevel: { title: "Notes" } },
    { workspaceId: 2, toplevel: { title: "<b>Draft</b>" } }
  ] }]
  property var exchange: Plugin.ExchangeRates {}
  property var preferences: Plugin.Preferences {
    path: Quickshell.env("XDG_CONFIG_HOME") + "/settings.json"
  }
  property string runningVersion: "test"
  property var itemsByKey: ({ Editor: host.items[0] })
  property var menuPins: Plugin.MenuPins {
    path: Quickshell.env("TEST_PINS")
    defaults: host.apps.map(row => row.entry.id)
  }
  property string activated: ""
  property bool openedTasks: false
  property int left: 0
  property string tasksFilter: ""
  function isPinned(id) { return false }
  function entryName(entry) { return entry.name }
  function iconSource(icon) { return "" }
  function sortedEntries(query) { return apps.filter(row => row.entry.id.includes(query)) }
  function launch(id, name) { activated = id }
  function bringForward(win) { activated = win.toplevel.title }
  function clickWindow(item) { return item?.windows[0] || null }

  FloatingWindow {
    visible: true
    implicitWidth: board.implicitWidth
    implicitHeight: board.implicitHeight + board.tileHeight * 2
    Plugin.Board {
      id: board
      anchors.centerIn: parent
      dock: host
      library: host
      onLeave: host.left++
      onTasksRequested: filter => { host.openedTasks = true; host.tasksFilter = filter }
    }
  }
  TestEvent { id: events }
  ShellIpc {
    id: taskline
    target: ""
    function embeddedVersion(): int { return 1 }
  }
  function check(ok, reason) {
    if (!ok) throw Error(reason)
  }
  function hasPlainTitle(item) {
    if (item.text === "<b>Draft</b>" && item.textFormat === Text.PlainText) return true
    return item.children.some(child => hasPlainTitle(child))
  }
  function hasVersionMismatch(item) {
    return item.mismatch === true || item.children.some(child => hasVersionMismatch(child))
  }
  Timer {
    property int step: 0
    interval: 100
    running: true
    repeat: true
    onTriggered: {
      try {
        switch (step++) {
        case 0:
          board.focusSearch()
          check(host.menuPins.ready && board.pins.length === 3, "Initial dock fallback")
          events.keyClick(Qt.Key_Right, Qt.ControlModifier, 0)
          break
        case 1:
          check(board.pins[0].entry.id === "Editor", "Keyboard reordering")
          events.keyClick(Qt.Key_F10, Qt.ShiftModifier, 0)
          check(board.contextEntry?.id === "Files", "Selection follows moved app")
          events.keyClick(Qt.Key_Escape, 0, 0)
          check(!board.contextEntry, "Escape dismisses actions")
          board.filterBy("@")
          break
        case 2:
          check(hasPlainTitle(board), "Window titles must be plain text")
          events.keyClick(Qt.Key_Down, 0, 0)
          events.keyClick(Qt.Key_Return, 0, 0)
          check(host.activated === "<b>Draft</b>", "Switch to selected window")
          events.keyClick(Qt.Key_Return, Qt.ShiftModifier, 0)
          check(host.activated === "Editor", "Open a new instance")
          board.filterBy("2.5 GiB to MiB")
          check(board.answer?.value === 2560 && !board.results.length, "Conversion suppresses app results")
          board.filterBy("20 EUR to CZK")
          check(board.pair && !host.exchange.busy && !board.answer, "Currency search alone stays offline")
          host.exchange.table = { date: "2025-01-03", rates: { EUR: 1, CZK: 25 } }
          check(board.answer.value === 500, "Currency result updates when rates arrive")
          board.filterBy("€9.99 * 12 to CZK")
          check(board.answer.value === 2997 && board.pair.terms, "Annual subscription")
          board.filterBy("100 GB at 50 Mbps")
          check(board.answerText() === "4 h 26 min 40 s", "Download estimate")
          board.filterBy("?color")
          board.activate(board.results[0], false)
          check(board.answer?.swatch === "#E95438", "Example inserts an editable color")
          board.filterBy("3840x2160")
          check(board.answerText() === "16:9", "Aspect ratios stay textual")
          board.filterBy("")
          break
        case 3:
          events.mouseClick(board, board.width * 0.15, board.height * 0.34, Qt.RightButton, 0, 0)
          check(board.contextEntry?.id === "Editor", "Right-click opens actions")
          board.closeActions()
          const x = board.width * 0.15
          const y = board.height * 0.34
          events.mouseMove(board, x, y + 2, 1, Qt.NoButton, 0)
          check(board.tileHint.startsWith("Ctrl+1  ·  ") && board.tileHint.includes("1, 2"), "Hover explains the tile numbers: " + board.tileHint)
          events.mousePress(board, x, y, Qt.LeftButton, 0, 0)
          events.mouseMove(board, x * 2.5, y, 1, Qt.LeftButton, 0)
          events.mouseRelease(board, x * 2.5, y, Qt.LeftButton, 0, 0)
          check(board.pins[0].entry.id === "Files", "Drag to reorder")
          break
        case 4:
          host.menuPins.toggle("Editor")
          host.menuPins.toggle("Browser")
          break
        case 5:
          if (host.menuPins.writing !== null) { step--; return }
          check(!host.menuPins.failed, "Pin writes complete")
          host.apps = host.apps.concat(["Prism Launcher", "Chat", "Music", "Steam", "Notes", "Audio"]
            .map(name => ({ entry: { id: name, name } })))
          host.menuPins.custom = host.apps.map(row => row.entry.id)
          break
        case 6:
          check(board.arrangement.slots.length === 9 && board.arrangement.height + Style.space(224) <= board.height, "The ninth pin must fit without scrolling")
          board.filterBy("~")
          check(board.results.length >= 1 && board.results[0].entry.target === Quickshell.env("HOME"), "Home folder")
          board.filterBy("/media/Example Drive/Projects")
          check(board.results.length === 1 && board.results[0].title === "Projects", "Folder paste")
          board.openActions(board.results[0].entry)
          check(board.contextEntry.target.endsWith("Projects"), "Folder actions")
          board.closeActions()
          board.filterBy("https://omarchy.org/manual/")
          check(board.results[0].entry.web, "HTTPS shortcut")
          events.keyClick(Qt.Key_Comma, Qt.ControlModifier, 0)
          check(board.configuring, "Preferences open by keyboard")
          host.preferences.change("currency", "EUR")
          break
        case 7:
          if (host.preferences.writing !== null) { step--; return }
          check(hasVersionMismatch(board), "Loaded QML differs from installed version")
          host.runningVersion = Quickshell.env("TEST_VERSION")
          check(!hasVersionMismatch(board), "Matching versions do not offer restart")
          events.keyClick(Qt.Key_Escape, 0, 0)
          check(!board.configuring, "Return to search")
          board.filterBy("1000 Kč")
          check(board.answer?.value === 40, "Custom currency applies immediately")
          board.filterBy(Quickshell.env("TEST_PINS") + "/missing")
          board.activate(board.results[0], true)
          break
        case 8:
          check(board.missingFolder.endsWith("/missing"), "Detached folder cannot launch a terminal")
          board.filterBy("~/Projects")
          break
        case 9:
          events.keyClick(Qt.Key_P, Qt.ControlModifier, 0)
          board.filterBy("projects")
          check(board.results[0].entry.target.endsWith("/Projects"), "Search a pinned folder by name")
          board.openActions(board.results[0].entry)
          board.renameShortcut()
          events.keyClick(Qt.Key_Z, 0, 0)
          events.keyClick(Qt.Key_Return, 0, 0)
          board.filterBy("z")
          check(board.results[0].title === "z", "Rename project and search by alias")
          events.keyClick(Qt.Key_2, Qt.ControlModifier, 0)
          check(host.activated === "Notes", "A number brings the running app forward")
          board.activate(board.pins[1], true)
          check(host.activated === "Editor", "Asking for a new window launches it")
          events.keyClick(Qt.Key_F1, 0, 0)
          check(board.help, "F1 opens examples")
          board.openActions({id: "Test", name: "Test", actions: [
            {name: "New document", execute: () => { host.activated = "document" }}
          ]})
          board.showDesktopActions()
          break
        case 10:
          events.keyClick(Qt.Key_Return, 0, 0)
          check(host.activated === "document", "Invoke the selected desktop action")
          board.closeActions()
          board.filterBy("shutdwn")
          check(board.results[0]?.kind === "guess" && board.results[0].power === "shutdown", "Find a mistyped action")
          events.keyClick(Qt.Key_Return, 0, 0)
          check(board.menuPage === "confirmPower" && board.menuRows[1].danger, "Ending the session asks first")
          events.keyClick(Qt.Key_Return, 0, 0)
          check(!board.menuPage && board.query === "shutdwn", "Enter lands on Cancel")
          board.filterBy("")
          const before = JSON.stringify(host.menuPins.records)
          events.keyClick(Qt.Key_P, Qt.ControlModifier, 0)
          check(host.menuPins.keys.length === JSON.parse(before).length - 1 && board.undo, "Unpinning offers undo")
          events.keyClick(Qt.Key_Z, Qt.ControlModifier, 0)
          check(JSON.stringify(host.menuPins.records) === before && !board.undo, "Undo restores the pin in place")
          board.openActions(board.pins[0].entry)
          board.editGroup("newGroup", "")
          events.keyClick(Qt.Key_W, 0, 0)
          events.keyClick(Qt.Key_Return, 0, 0)
          check(!board.menuPage && board.arrangement.heads[0]?.name === "w", "Create a group from the menu")
          check(board.pins[board.pins.length - 1].entry.id === "Files", "Groups follow loose pins")
          const loose = board.pins[0].pid
          board.movePin(0, board.pins.length - 1)
          check(host.menuPins.groupOf(loose) === "w" && board.pins[board.cursor].pid === loose, "Dropping on a group joins it")
          events.keyPress(Qt.Key_Control, Qt.ControlModifier, 0)
          check(board.ctrlHeld, "Holding Ctrl shows the numbers")
          events.keyRelease(Qt.Key_Control, 0, 0)
          check(!board.ctrlHeld, "Releasing Ctrl hides them")
          host.menuPins.save(["Files"])
          break
        case 11:
          if (host.menuPins.writing !== null) { step--; return }
          board.filterBy("> tasks")
          check(!board.hasTaskline && !board.results.length, "No Taskline without a live widget")
          taskline.target = "foxems.taskline"
          break
        case 12:
          check(board.hasTaskline && board.results[0]?.command[3] === "foxems.taskline", "Taskline registered")
          board.activate(board.results[0], false)
          check(host.openedTasks && board.query === "> tasks", "Open embedded Taskline without losing the search")
          board.filterBy("> tasks Firefox")
          board.activate(board.results[0], false)
          check(host.tasksFilter === "Firefox" && board.query === "> tasks Firefox", "Forward Taskline filter")
          taskline.target = ""
          board.filterBy("~")
          board.filterBy("Edit")
          check(board.results.some(row => row.entry?.id === "Editor"), "Apps return when plain text replaces a prefix")
          board.openSection("windows")
          check(board.query === "@Edit" && board.section === "windows" && board.results.length === 2, "Tabs keep plain search text")
          events.keyClick(Qt.Key_Tab, Qt.ControlModifier, 0)
          check(board.query === ">" && board.section === "actions", "Ctrl+Tab moves to the next tab")
          events.keyClick(Qt.Key_Backtab, Qt.ControlModifier | Qt.ShiftModifier, 0)
          check(board.section === "windows", "Ctrl+Shift+Tab moves back")
          board.openSection("all")
          check(board.section === "all" && !board.query, "All apps tab")
          board.openSection("pins")
          check(board.section === "pins" && !board.browsing, "Pinned tab")
          board.openActions(board.pins[0].entry)
          board.showPage("groups")
          events.keyClick(Qt.Key_Escape, 0, 0)
          check(board.menuPage === "app", "Escape returns to the first menu page")
          events.keyClick(Qt.Key_Escape, 0, 0)
          check(!board.menuPage && !host.left, "Escape closes the menu before the board")
          events.keyClick(Qt.Key_Escape, 0, 0)
          check(host.left === 1, "Escape leaves an empty search")
          check(board.whereabouts("Editor") === "1 2" && !board.whereabouts("Files"), "Workspace badges")
          board.filterBy("> tasks")
          break
        case 13:
          check(!board.hasTaskline && !board.results.length, "Taskline removed")
          console.log("Switchboard smoke passed")
          Qt.quit()
        }
      } catch (error) {
        console.warn(error)
        Qt.quit()
      }
    }
  }
}
