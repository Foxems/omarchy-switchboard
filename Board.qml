import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons
import "Calculator.js" as Calculator
import "Currency.js" as Currency
import "Places.js" as Paths
import "Arrangement.js" as Arrangement
import "Search.js" as Search

Rectangle {
  id: board
  required property var library
  required property var dock
  // Out of the way at once, for anything that opened something else.
  signal dismiss()
  // Nothing was chosen, so there is time to fade.
  signal leave()
  signal tasksRequested(string filter)

  readonly property var ink: Commons.Color.menu
  // Lets children with a board property of their own refer to this one.
  readonly property Item self: board
  property alias strings: tr
  property alias places: places
  readonly property int gap: Style.space(12)
  readonly property string query: search.input.text.trim()
  readonly property var exchange: dock?.exchange
  readonly property var options: dock?.preferences?.values
  readonly property bool hasTaskline: {
    const revision = Commons.IpcRegistry.revision
    return !!Commons.IpcRegistry.handlerFor("foxems.taskline")
  }
  readonly property bool hasReel: {
    const revision = Commons.IpcRegistry.revision
    return !!Commons.IpcRegistry.handlerFor("foxems.wallpaper-reel")
  }
  readonly property var pair: Currency.parse(query, options?.currency || "CZK")
  readonly property bool oldRates: !!pair && !!exchange?.table && Currency.stale(exchange.table.date, Date.now())
  readonly property string missingFolder: places.missing
  readonly property var answer: pair ? Currency.convert(pair, exchange?.table) : Calculator.solve(query)
  readonly property bool calculating: !!pair || answer !== null || query.startsWith("=")
  readonly property bool windowsOnly: query.startsWith("@")
  readonly property bool actionsOnly: query.startsWith(">")
  readonly property bool help: query.startsWith("?")
  readonly property bool placesOnly: query === "~"
  readonly property var destination: Paths.fromInput(query, places.home)
  readonly property bool shortcutMode: placesOnly || !!destination
  // The accent marks where you are. Hover is a faint tint.
  readonly property color hoverFill: Util.alpha(ink.text, 0.05)
  // Opaque, so menus stay readable over tiles in translucent themes.
  readonly property color raised: Qt.tint(Qt.rgba(ink.background.r, ink.background.g, ink.background.b, 1), Util.alpha(ink.text, 0.07))
  readonly property string section: calculating || help ? "" : windowsOnly ? "windows" : actionsOnly ? "actions"
    : shortcutMode ? "places" : query ? "" : browsing ? "all" : "pins"
  readonly property var sections: (pins.length ? ["pins"] : []).concat(["all", "windows", "actions", "places"])
  readonly property string context: pair ? "currency" : calculating ? "calc" : help ? "examples" : section ? "" : "results"
  readonly property string problem: places.missing ? tr.t("missing").arg(places.missing) : menuPins?.failed ? tr.t("pinError") : ""
  readonly property string hint: menuPage ? (editing ? "editHint" : "menuHint") : pair ? (answer ? "currencyHint" : "refreshHint")
    : calculating ? (answer ? "calcHint" : "clearHint")
    : help ? "exampleHint" : section === "places" ? "placeHint" : section === "windows" ? "windowHint"
    : section === "actions" ? "actionHint" : section === "pins" ? "hint" : section === "all" ? "allHint" : "resultHint"
  // Spells out the shortcut number and open windows of the tile under the pointer.
  readonly property string tileHint: {
    const tile = hovered
    if (!tile || query || menuPage) return ""
    const parts = []
    if (!browsing && tile.position < 18) parts.push((tile.position < 9 ? "Ctrl+" : "Ctrl+Shift+") + (tile.position % 9 + 1))
    if (tile.spaces) parts.push(tile.spaces === "–" ? tr.t("minimized") : tr.t("openOn").arg(tile.spaces.replace(/ /g, ", ")))
    return parts.length ? parts.concat(tr.t("more")).join("  ·  ") : ""
  }
  readonly property bool browsing: showAll || query !== "" || !pins.length
  property bool showAll: false
  property bool configuring: false
  property bool ctrlHeld: false
  property Item hovered: null
  // The selected row in whichever view is showing.
  property int cursor: 0
  // The open menu page: app, native, groups, remove, rename, newGroup,
  // renameGroup, power or confirmPower.
  property string menuPage: ""
  readonly property bool editing: ["rename", "newGroup", "renameGroup"].includes(menuPage)
  property var contextEntry: null
  property string groupName: ""
  property string pending: ""
  property var undo: null
  readonly property var menuPins: dock ? dock.menuPins : null
  property var catalog: []
  property var matches: []
  // Watching this derived text, not query, means the mode flags are never stale here.
  readonly property string appQuery: calculating || windowsOnly || actionsOnly || help || shortcutMode ? "" : query
  onAppQueryChanged: refreshMatches()
  function refreshMatches() { matches = library && appQuery ? library.sortedEntries(appQuery) : [] }
  function refresh() {
    catalog = library ? library.sortedEntries("") : []
    refreshMatches()
  }
  onLibraryChanged: refresh()
  onQueryChanged: {
    places.missing = ""
    cursor = 0
  }
  readonly property var byId: new Map(catalog.map(row => [row.entry.id, row]))
  readonly property var pins: menuPins ? menuPins.keys.map((id, i) => {
    const row = byId.get(id) || Paths.fromPin(id, menuPins.records[i].name)
    return row ? { pid: id, entry: row.entry, title: row.title || "", glyph: row.glyph || "", group: menuPins.records[i].group || "" } : null
  }).filter(Boolean) : []
  readonly property var results: {
    if (!library || calculating) return []
    if (!query) return browsing ? catalog : pins
    if (placesOnly) return places.rows
    if (destination) return [destination]
    if (help) return Search.examples(query, key => tr.t(key))
    const results = Search.search(query, matches, dock?.items || [], byId, key => tr.t(key), hasTaskline, hasReel)
    if (windowsOnly || actionsOnly) return results
    const filter = Search.normalize(query)
    const saved = pins.filter(row => row.entry.target && Search.normalize(row.title + " " + row.entry.target).includes(filter))
      .map(row => Object.assign({ kind: "pins" }, row))
    // Guesses are only useful while nothing else matches.
    return saved.concat(saved.length ? results.filter(row => row.kind !== "guess") : results)
  }
  readonly property var current: results[cursor]
  onResultsChanged: Qt.callLater(settle)
  onCursorChanged: view.follow()
  function settle() {
    cursor = Math.max(0, Math.min(cursor, results.length - 1))
    view.follow(true)
  }
  Connections {
    target: board.library
    function onAppsChanged() {
      board.closeActions()
      board.refresh()
    }
    function onRemovalNeedsTerminal() { board.dismiss() }
  }
  Translations { id: tr; directory: decodeURIComponent(Qt.resolvedUrl("i18n").toString()) }
  Places {
    id: places
    browsing: board.placesOnly
    strings: tr
    onLaunch: argv => board.run(argv)
  }
  Timer {
    id: undoTimer
    interval: 6000
    onTriggered: board.undo = null
  }

  function focusSearch() { search.input.forceActiveFocus() }

  function run(argv) {
    if (argv[0] === "omarchy-shell" && argv[3] === "foxems.taskline") {
      const handler = Commons.IpcRegistry.handlerFor("foxems.taskline")
      if (handler && typeof handler.embeddedVersion === "function" && handler.embeddedVersion() === 1) {
        tasksRequested(Search.taskFilter(query))
        return
      }
    }
    Util.execArgv(argv)
    dismiss()
  }

  function launch(entry) {
    if (entry.target) {
      places.open(entry)
      return
    }
    library.launch(entry.id, library.entryName(entry))
    dismiss()
  }

  // A running app comes forward. Asking for a new window always launches it.
  function openApp(entry, newWindow) {
    const win = newWindow || entry.target ? null : dock.clickWindow(dock.itemsByKey[entry.id])
    if (!win) {
      launch(entry)
      return
    }
    dock.bringForward(win)
    dismiss()
  }

  function activate(row, newWindow) {
    if (!row) return
    if (row.example) filterBy(row.example)
    else if (row.entry?.target) places.open(row.entry, newWindow ? "terminal" : "files")
    else if (row.power) confirmPower(row.power)
    else if (row.command) run(row.command)
    else if (row.win) {
      if (newWindow && row.app) launch(row.app)
      else if (row.win.toplevel) {
        dock.bringForward(row.win)
        dismiss()
      }
    } else openApp(row.entry, newWindow)
  }

  function filterBy(prefix) {
    search.input.text = prefix
    search.input.cursorPosition = prefix.length
    focusSearch()
  }

  function openSection(name) {
    // Plain search text carries over, so "notes" becomes "@notes".
    const text = query && !section && !calculating && !help ? query : ""
    const step = sections.indexOf(name) - sections.indexOf(section)
    if (step) arrive.play(Math.sign(step) * Style.space(20), 0)
    tabs.sliding = true
    cursor = 0
    if (name === "pins" || name === "all") {
      showAll = name === "all"
      filterBy("")
    } else if (name === "places") filterBy("~")
    else filterBy((name === "windows" ? "@" : ">") + text)
    tabs.sliding = false
  }

  function cycleSection(step) {
    const from = sections.indexOf(section)
    openSection(sections[from < 0 ? 0 : (from + step + sections.length) % sections.length])
  }

  function moveCursor(step) { cursor = Math.max(0, Math.min(results.length - 1, cursor + step)) }

  function moveRow(step) {
    if (query) moveCursor(step)
    else if (browsing) cursor = Arrangement.gridVertical(results.length, pinColumns, cursor, step)
    else cursor = Arrangement.vertical(arrangement.slots, cursor, step)
  }

  function windowCount(id) { return dock?.itemsByKey?.[id]?.windows?.length || 0 }

  // Workspaces holding an app's windows, or a dash when all are minimized.
  function whereabouts(id) {
    const windows = dock?.itemsByKey?.[id]?.windows || []
    const spaces = Array.from(new Set(windows.filter(win => !win.minimized && win.workspaceId >= 1)
      .map(win => win.workspaceId))).sort((a, b) => a - b)
    if (!spaces.length) return windows.length ? "–" : ""
    return spaces.slice(0, 3).map(id => Commons.I18n.formatNumber(id)).join(" ") + (spaces.length > 3 ? "…" : "")
  }

  function detailFor(row) {
    if (row.detail) return row.detail
    if (row.win) return row.win.minimized ? tr.t("minimized") : tr.t("workspace").arg(Commons.I18n.formatNumber(row.win.workspaceId))
    if (row.command || row.power || !row.entry) return ""
    if (row.entry.target) return tr.t(row.entry.web ? "website" : "folder")
    const spaces = whereabouts(row.entry.id)
    return !spaces ? "" : spaces === "–" ? tr.t("minimized") : tr.t("openOn").arg(spaces.replace(/ /g, ", "))
  }

  // Menus open at the pointer, or beside the selection for the keyboard. With no
  // place given, the open menu turns to another page.
  function showPage(page, at, above, returning) {
    if (at) {
      menu.at = at
      menu.above = !!above
    }
    ctrlHeld = false
    if (!at) menu.turn(returning ? -1 : 1)
    menuPage = page
    menu.cursor = editing ? -1 : 0
    menu.begin()
  }

  function openActions(entry, at) {
    places.missing = ""
    contextEntry = entry
    showPage("app", at || view.anchor())
    if (at) menu.cursor = -1
  }

  function closeActions() {
    menuPage = ""
    pending = ""
    contextEntry = null
    focusSearch()
  }

  function renameShortcut() {
    menu.input.text = pins.find(row => row.pid === contextEntry.id)?.title || contextEntry.name
    showPage("rename")
  }

  function editGroup(page, name, at) {
    groupName = name
    menu.input.text = name
    showPage(page, at)
  }

  function saveEdit(text) {
    if (menuPage === "rename") menuPins.rename(contextEntry.id, text)
    else if (menuPage === "newGroup") { if (text.trim()) menuPins.setGroup(contextEntry.id, text) }
    else menuPins.renameGroup(groupName, text)
    closeActions()
  }

  function showDesktopActions() { showPage("native") }

  function confirmPower(name) {
    pending = name
    showPage("confirmPower", menuPage ? null : view.anchor())
  }

  function togglePin(entry) {
    const records = menuPins.records
    const pinned = menuPins.keys.includes(entry.id)
    const title = pins.find(row => row.pid === entry.id)?.title || library.entryName(entry) || entry.name
    menuPins.toggle(entry.id)
    undo = pinned ? { title, records } : null
    if (pinned) undoTimer.restart()
  }

  function undoUnpin() {
    if (!undo) return
    menuPins.save(undo.records)
    undo = null
  }

  function movePin(from, to) {
    if (browsing || !pins[from] || !pins[to] || from === to) return
    const id = pins[from].pid
    menuPins.move(id, pins[to].pid)
    cursor = Math.max(0, pins.findIndex(row => row.pid === id))
  }

  function back() {
    const parents = { native: "app", groups: "app", remove: "app", rename: "app", newGroup: "groups" }
    if (configuring) configuring = false
    else if (parents[menuPage]) { showPage(parents[menuPage], null, false, true); return }
    else if (menuPage === "confirmPower" && !query) { showPage("power", null, false, true); return }
    else if (menuPage) closeActions()
    else if (search.input.text) search.input.clear()
    else if (showAll) { showAll = false; cursor = 0 }
    else { leave(); return }
    focusSearch()
  }

  function copyAnswer() {
    if (answer !== null) run(["wl-copy", "--", String(answer.value)])
  }

  function answerText() {
    if (!answer) return tr.t(!pair ? "invalid" : exchange?.table ? "unavailable" : "needRates")
    if (typeof answer.value === "string") return answer.value
    return Commons.I18n.formatNumber(answer.value, answer.decimals) + (answer.symbol ? " " + answer.symbol : "")
  }

  readonly property var menuRows: {
    const cancel = { label: tr.t("cancel"), glyph: "\u{F0156}", run: () => back() }
    if (menuPage === "power") return [["lock", "\u{F023}"], ["logout", "\u{F0343}"], ["reboot", "\u{F0709}"], ["shutdown", "\u{F0425}"]]
      .map(([key, glyph]) => ({ label: tr.t(key), glyph, gap: key === "logout",
        run: () => key === "lock" ? run(["omarchy-system-lock"]) : confirmPower(key) }))
    if (menuPage === "confirmPower") return [cancel, { label: tr.t(pending), glyph: "\u{F0425}", danger: true,
      run: () => run(["omarchy-system", pending]) }]
    if (menuPage === "renameGroup") return [{ label: tr.t("save"), glyph: "\u{F012C}", run: () => saveEdit(menu.input.text) }]
    const entry = contextEntry
    if (!entry || !menuPage) return []
    if (editing) return [{ label: tr.t("save"), glyph: "\u{F012C}", run: () => saveEdit(menu.input.text) }]
    if (menuPage === "remove") return [cancel, { label: tr.t("removeNow"), glyph: "\u{F0A7A}", danger: true, run: () => {
      library.remove(entry.id, library.entryName(entry))
      closeActions()
    } }]
    if (menuPage === "groups") {
      const now = menuPins.groupOf(entry.id)
      const pick = (label, group) => ({ label, glyph: "\u{F0256}", checked: now === group, run: () => {
        menuPins.setGroup(entry.id, group)
        closeActions()
      } })
      return menuPins.groups.map(name => pick(name, name)).concat(menuPins.groups.length ? [pick(tr.t("noGroup"), "")] : [],
        [{ label: tr.t("newGroup"), glyph: "\u{F0415}", gap: menuPins.groups.length > 0, run: () => editGroup("newGroup", "") }])
    }
    const native = entry.target ? [] : Array.from(entry.actions || []).filter(action => action && action.name && typeof action.execute === "function")
      .map(action => ({ label: action.name, glyph: "\u{F0142}", run: () => { action.execute(); dismiss() } }))
    if (menuPage === "native") return native

    const rows = [{ label: tr.t("open"), glyph: "\u{F03CC}", hint: "Enter", run: () => openApp(entry, false) }]
    const pinned = !!menuPins?.keys.includes(entry.id)
    if (entry.target) {
      if (!entry.web) {
        const openIn = mode => () => { closeActions(); places.open(entry, mode) }
        rows.push({ label: tr.t("terminalHere"), glyph: "\u{F018D}", run: openIn("terminal") },
          { label: tr.t("editorHere"), glyph: "\u{F0174}", run: openIn("editor") })
      }
      rows.push({ label: tr.t(entry.web ? "copyUrl" : "copyPath"), glyph: "\u{F018F}", run: () => run(["wl-copy", "--", entry.target]) })
    } else {
      // Browsers and editors often publish this action themselves.
      const same = native.some(row => [Search.normalize(tr.t("newWindow")), "new window"].includes(Search.normalize(row.label)))
      if (windowCount(entry.id) && !same) rows.push({ label: tr.t("newWindow"), glyph: "\u{F0415}", run: () => launch(entry) })
      if (native.length > 3) rows.push({ label: tr.t("nativeActions"), glyph: "\u{F0241}", more: true, run: () => showPage("native") })
      else if (native.length) {
        native[0].gap = true
        rows.push(...native)
      }
    }
    if (menuPins?.ready) rows.push({ label: tr.t(pinned ? "unpinMenu" : "pinMenu"), glyph: pinned ? "\u{F0404}" : "\u{F0403}", gap: true,
      hint: "Ctrl+P", run: () => { togglePin(entry); closeActions() } })
    if (pinned) rows.push({ label: tr.t("moveGroup"), glyph: "\u{F0256}", more: true, run: () => showPage("groups") })
    if (pinned && entry.target) rows.push({ label: tr.t("rename"), glyph: "\u{F0CB6}", run: () => renameShortcut() })
    if (!entry.target) {
      const docked = !!dock?.isPinned(entry.id)
      rows.push({ label: tr.t(docked ? "unpinDock" : "pinDock"), glyph: "\u{F10A9}", run: () => {
        dock.setPinned(entry.id, !docked)
        closeActions()
      } }, { label: tr.t("remove"), glyph: "\u{F0A7A}", gap: true, danger: true, run: () => showPage("remove") })
    }
    return rows
  }

  // Keep the panel stable while switching between pins, search and actions.
  readonly property int preferredColumns: options?.columns || 4
  readonly property int pinColumns: Math.max(1, Math.min(preferredColumns, Math.floor((width - gap * 4) / Style.space(112))))
  readonly property int tileHeight: Style.space(112)
  readonly property var arrangement: Arrangement.arrange(Arrangement.groups(pins), pinColumns, tileHeight, Style.space(28))
  implicitWidth: Style.space(608 + (preferredColumns - 4) * 122)
  implicitHeight: Style.space(224) + Math.max(tileHeight * 2, Math.min(tileHeight * 4 + Style.space(56), arrangement.height))
  color: ink.background
  radius: Style.cornerRadius
  // The same frame as the other panels.
  border.width: Math.max(1, Style.space(2))
  border.color: Commons.Color.popups.border
  MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

  // Preferences come in from the far side, and the board returns from the near one.
  onConfiguringChanged: {
    if (configuring) preferencesArrive.play(gap * 2, 0)
    else mainArrive.play(-gap * 2, 0)
  }
  Arrive { id: preferencesArrive; view: preferences; faintest: 0.3 }
  Arrive { id: mainArrive; view: main; faintest: 0.3 }
  Arrive { id: arrive; view: view; faintest: 0.3 }

  Keys.onEscapePressed: back()
  Keys.onPressed: event => {
    if (configuring || menuPage) return
    if (event.key === Qt.Key_F1) filterBy("?")
    else if (event.key === Qt.Key_L && event.modifiers === Qt.ControlModifier) {
      focusSearch()
      search.input.selectAll()
    } else if ((event.modifiers & Qt.ControlModifier) && (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab)) {
      cycleSection(event.key === Qt.Key_Backtab || (event.modifiers & Qt.ShiftModifier) ? -1 : 1)
    } else return
    event.accepted = true
  }

  Loader {
    id: preferences
    active: board.configuring
    anchors.fill: parent
    anchors.margins: board.gap * 2
    transform: preferencesArrive.shift
    focus: active
    sourceComponent: PreferencesPage {
      strings: tr
      store: board.dock.preferences
      version: board.dock.runningVersion || ""
      onDone: board.back()
      onClosed: board.leave()
      onRestartRequested: board.run(["omarchy", "restart", "shell"])
    }
  }
  ColumnLayout {
    id: main
    visible: !board.configuring
    anchors.fill: parent
    anchors.margins: board.gap * 2
    transform: mainArrive.shift
    spacing: board.gap
    SearchField { id: search; Layout.fillWidth: true; board: board.self }
    TabStrip { id: tabs; Layout.fillWidth: true; board: board.self }
    Results {
      id: view
      Layout.fillWidth: true
      Layout.fillHeight: true
      transform: arrive.shift
      board: board.self
    }
    Rectangle {
      Layout.fillWidth: true
      implicitHeight: 1
      color: Util.alpha(board.ink.text, 0.12)
    }
    Footer { Layout.fillWidth: true; board: board.self }
  }

  Flyout {
    id: menu
    anchors.fill: parent
    opened: !!board.menuPage
    fill: board.raised
    rows: board.menuRows
    editing: board.editing
    title: board.menuPage === "groups" ? tr.t("moveGroup") : board.menuPage === "newGroup" ? tr.t("groupName")
      : ["rename", "renameGroup", "power"].includes(board.menuPage) ? tr.t(board.menuPage)
      : board.menuPage === "confirmPower" ? tr.t(board.pending || "power")
      : board.contextEntry?.target ? board.contextEntry.name : board.contextEntry ? board.library.entryName(board.contextEntry) : ""
    note: board.menuPage === "confirmPower" ? tr.t("confirm") : board.menuPage === "remove" ? tr.t("removeConfirm")
      : ["app", "rename"].includes(board.menuPage) && board.contextEntry?.target ? board.contextEntry.target : ""
    onDismissed: board.closeActions()
    onBack: board.back()
    onAccepted: text => board.saveEdit(text)
  }
}
