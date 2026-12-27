import QtQuick
import QtQuick.Layouts
import Quickshell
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
  signal dismiss()
  signal tasksRequested(string filter)

  readonly property var ink: Commons.Color.menu
  readonly property Item root: board
  readonly property int gap: Style.space(12)
  readonly property string query: search.text.trim()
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
  // Only the keyboard selection uses the accent. Hover is a faint tint.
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

  function focusSearch() { search.forceActiveFocus() }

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
    search.text = prefix
    search.cursorPosition = prefix.length
    focusSearch()
  }

  function openSection(name) {
    // Plain search text carries over, so "notes" becomes "@notes".
    const text = query && !section && !calculating && !help ? query : ""
    if (name !== section) arrive.restart()
    cursor = 0
    if (name === "pins" || name === "all") {
      showAll = name === "all"
      filterBy("")
    } else if (name === "places") filterBy("~")
    else filterBy((name === "windows" ? "@" : ">") + text)
  }

  function cycleSection(step) {
    const from = sections.indexOf(section)
    openSection(sections[from < 0 ? 0 : (from + step + sections.length) % sections.length])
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

  // Menus open at the pointer, or beside the selection for the keyboard.
  function showPage(page, at, above) {
    if (at) {
      menu.at = at
      menu.above = !!above
    }
    ctrlHeld = false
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
    else if (parents[menuPage]) { showPage(parents[menuPage]); return }
    else if (menuPage === "confirmPower" && !query) { showPage("power"); return }
    else if (menuPage) closeActions()
    else if (search.text) search.clear()
    else if (showAll) { showAll = false; cursor = 0 }
    else { dismiss(); return }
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

  // Number keys by position too, since the Czech top row types letters.
  function digit(event) {
    if (event.key >= Qt.Key_1 && event.key <= Qt.Key_9) return event.key - Qt.Key_0
    const code = event.nativeScanCode - 9
    return code >= 1 && code <= 9 ? code : 0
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
  border.width: 1
  border.color: Util.alpha(ink.text, 0.18)
  MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

  Loader {
    active: board.configuring
    anchors.fill: parent
    anchors.margins: board.gap * 2
    focus: active
    sourceComponent: PreferencesPage {
      strings: tr
      store: board.dock.preferences
      version: board.dock.runningVersion || ""
      onDone: board.back()
      onRestartRequested: board.run(["omarchy", "restart", "shell"])
    }
  }
  Keys.onEscapePressed: back()
  Keys.onPressed: event => {
    if (configuring || menuPage) return
    if (event.key === Qt.Key_F1) filterBy("?")
    else if (event.key === Qt.Key_L && event.modifiers === Qt.ControlModifier) {
      focusSearch()
      search.selectAll()
    } else if ((event.modifiers & Qt.ControlModifier) && (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab)) {
      cycleSection(event.key === Qt.Key_Backtab || (event.modifiers & Qt.ShiftModifier) ? -1 : 1)
    } else return
    event.accepted = true
  }
  ColumnLayout {
    visible: !board.configuring
    anchors.fill: parent
    anchors.margins: board.gap * 2
    spacing: board.gap
    Rectangle {
      Layout.fillWidth: true
      implicitHeight: Style.space(46)
      radius: Style.cornerRadius
      color: Util.alpha(board.ink.text, 0.06)
      Label {
        id: lens
        anchors.left: parent.left
        anchors.leftMargin: board.gap
        anchors.verticalCenter: parent.verticalCenter
        text: "\u{F002}"
        font.family: Style.font.family
        opacity: 0.8
      }
      TextInput {
        id: search
        anchors.left: lens.right
        anchors.right: clearButton.visible ? clearButton.left : parent.right
        anchors.margins: board.gap
        anchors.verticalCenter: parent.verticalCenter
        font.family: Style.font.menuFamily
        font.pixelSize: Style.font.title
        color: board.ink.text
        selectionColor: board.ink.selectedBackground
        selectedTextColor: board.ink.selectedText
        maximumLength: 2048
        selectByMouse: true
        clip: true
        focus: true
        Accessible.name: tr.t("search")
        Label {
          visible: !search.text && !search.preeditText
          width: parent.width
          text: tr.t("search")
          quiet: true
          font: search.font
        }
        onAccepted: {
          if (board.calculating) board.copyAnswer()
          else board.activate(board.current, false)
        }
        onActiveFocusChanged: if (!activeFocus) board.ctrlHeld = false
        Keys.onReleased: event => {
          if (event.key === Qt.Key_Control) board.ctrlHeld = false
        }
        Keys.onPressed: event => {
          const key = Util.readingKey(event)
          const entry = board.current?.entry || board.current?.app
          const ctrl = event.modifiers & Qt.ControlModifier
          const shift = event.modifiers & Qt.ShiftModifier
          const enter = key === Qt.Key_Return || key === Qt.Key_Enter
          const number = ctrl ? board.digit(event) : 0
          board.ctrlHeld = key === Qt.Key_Control || !!ctrl
          if (number) {
            if (!event.isAutoRepeat) board.activate(board.pins[number - 1 + (shift ? 9 : 0)], false)
          } else if (ctrl && key === Qt.Key_Z && board.undo) {
            board.undoUnpin()
          } else if (ctrl && enter && entry?.target && !entry.web) {
            if (!event.isAutoRepeat) places.open(entry, "editor")
          } else if (ctrl && shift && key === Qt.Key_C && entry?.target) {
            board.run(["wl-copy", "--", entry.target])
          } else if (ctrl && key === Qt.Key_Comma) {
            board.configuring = true
          } else if (ctrl && key === Qt.Key_R && board.pair) {
            board.exchange.refresh()
          } else if (shift && enter) {
            board.activate(board.current, true)
          } else if (entry && (key === Qt.Key_Menu || (key === Qt.Key_F10 && shift))) {
            board.openActions(entry)
          } else if (ctrl && key === Qt.Key_P && entry && board.menuPins?.ready) {
            if (!event.isAutoRepeat) board.togglePin(entry)
          } else if (ctrl && !board.browsing && (key === Qt.Key_Left || key === Qt.Key_Right)) {
            board.movePin(board.cursor, board.cursor + (key === Qt.Key_Left ? -1 : 1))
          } else if (key === Qt.Key_Up || key === Qt.Key_Down) {
            board.cursor = view.vertical(key === Qt.Key_Up ? -1 : 1)
          } else if (!text && key === Qt.Key_Left) board.cursor = Math.max(0, board.cursor - 1)
          else if (!text && key === Qt.Key_Right) board.cursor = Math.max(0, Math.min(board.results.length - 1, board.cursor + 1))
          else return
          event.accepted = true
        }
      }
      Action {
        id: clearButton
        visible: !!search.text
        anchors.right: parent.right
        anchors.rightMargin: Style.space(5)
        anchors.verticalCenter: parent.verticalCenter
        activeFocusOnTab: false
        compact: true
        label: tr.t("clear")
        glyph: "\u{F0156}"
        onTriggered: board.filterBy("")
      }
    }

    RowLayout {
      Layout.fillWidth: true
      spacing: Style.space(4)
      Repeater {
        model: board.sections
        Tab {
          required property string modelData
          Layout.fillWidth: true
          Layout.maximumWidth: implicitWidth
          Layout.preferredHeight: Style.space(34)
          label: tr.t(modelData)
          glyph: ({ pins: "\u{F0403}", all: "\u{F003B}", windows: "\u{F05B2}", actions: "\u{F0241}", places: "\u{F024B}" })[modelData]
          current: board.section === modelData
          onTriggered: board.openSection(modelData)
        }
      }
      Label {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        horizontalAlignment: Text.AlignRight
        quiet: true
        font.pixelSize: Style.font.bodySmall
        text: board.context ? tr.t(board.context) : ""
      }
    }

    Item {
      id: view
      Layout.fillWidth: true
      Layout.fillHeight: true
      readonly property bool listing: !!board.query && !board.calculating
      readonly property bool gridding: !board.query && board.browsing
      readonly property bool pinning: !board.query && !board.browsing
      readonly property Flickable scroller: listing ? list : gridding ? grid : pinned

      // Keep the selection in sight. A changed model jumps, arrow keys glide.
      function follow(jump) {
        if (pinning) {
          const slot = board.arrangement.slots[board.cursor]
          if (!slot) return
          const top = slot.row ? slot.y : 0
          const goal = Math.max(0, Math.min(top, Math.max(slot.y + board.tileHeight - pinned.height, pinned.contentY)))
          scrolling.stop()
          if (jump) pinned.contentY = goal
          else if (goal !== pinned.contentY) {
            scrolling.to = goal
            scrolling.start()
          }
          return
        }
        const target = listing ? list : grid
        target.currentIndex = board.results.length ? board.cursor : -1
        if (!jump) return
        if (board.cursor <= 0) target.positionViewAtBeginning()
        else target.positionViewAtIndex(board.cursor, listing ? ListView.Contain : GridView.Contain)
      }

      function vertical(step) {
        const count = board.results.length
        if (pinning) return Arrangement.vertical(board.arrangement.slots, board.cursor, step)
        const next = board.cursor + step * (listing ? 1 : board.pinColumns)
        if (next < 0) return board.cursor
        if (next < count) return next
        const lastRow = Math.floor((count - 1) / board.pinColumns) === Math.floor(board.cursor / board.pinColumns)
        return listing || lastRow ? board.cursor : count - 1
      }

      function anchor() {
        const item = pinning ? tiles.itemAt(board.cursor) : (listing ? list : grid).currentItem
        return item ? item.mapToItem(board, item.width * (listing ? 0.4 : 0.6), item.height * 0.6)
          : view.mapToItem(board, width / 2, 0)
      }

      NumberAnimation { id: arrive; target: view; property: "opacity"; from: 0.3; to: 1; duration: Style.duration(140); easing.type: Easing.OutCubic }

      Flickable {
        id: pinned
        anchors.fill: parent
        visible: view.pinning
        contentHeight: board.arrangement.height
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        property int dropIndex: -1
        readonly property real cellWidth: Math.floor(width / board.pinColumns)
        NumberAnimation { id: scrolling; target: pinned; property: "contentY"; duration: Style.duration(140); easing.type: Easing.OutCubic }

        function xOf(col) { return (Commons.I18n.rightToLeft ? board.pinColumns - 1 - col : col) * cellWidth }

        // The slot under a point. Past the end of a short row counts as its last tile.
        function slotAt(at) {
          const side = Math.floor(at.x / cellWidth)
          const col = Commons.I18n.rightToLeft ? board.pinColumns - 1 - side : side
          let found = -1
          board.arrangement.slots.forEach((slot, i) => {
            if (at.y >= slot.y && at.y < slot.y + board.tileHeight && slot.col <= col) found = i
          })
          return found
        }

        Repeater {
          model: board.arrangement.heads
          Heading {
            id: groupHead
            required property var modelData
            x: Commons.I18n.rightToLeft ? pinned.width - width : 0
            y: modelData.y
            width: Math.min(implicitWidth + Style.space(12), pinned.width)
            text: modelData.name
            quiet: !groupMouse.containsMouse
            Accessible.role: Accessible.Button
            Accessible.name: tr.t("renameGroup") + ": " + modelData.name
            MouseArea {
              id: groupMouse
              anchors.fill: parent
              hoverEnabled: true
              acceptedButtons: Qt.LeftButton | Qt.RightButton
              cursorShape: Qt.PointingHandCursor
              onClicked: board.editGroup("renameGroup", groupHead.modelData.name, groupHead.mapToItem(board, Style.space(8), groupHead.height))
            }
          }
        }
        Selection {
          id: mark
          readonly property var slot: board.arrangement.slots[board.cursor]
          visible: !!slot
          inset: Style.space(2)
          x: slot ? pinned.xOf(slot.col) : 0
          y: slot ? slot.y : 0
          width: pinned.cellWidth
          height: board.tileHeight
          Behavior on x { NumberAnimation { duration: Style.duration(110); easing.type: Easing.OutCubic } }
          Behavior on y { NumberAnimation { duration: Style.duration(110); easing.type: Easing.OutCubic } }
        }
        Repeater {
          id: tiles
          // Matching by pin keeps each tile alive, so a reorder can slide it.
          model: ScriptModel { values: board.pins; objectProp: "pid" }
          Tile {
            id: tile
            required property var modelData
            required property int index
            readonly property var slot: board.arrangement.slots[index]
            property bool placed: false
            Component.onCompleted: Qt.callLater(() => { placed = true })
            board: root
            row: modelData
            position: index
            width: pinned.cellWidth
            height: board.tileHeight
            x: slot ? pinned.xOf(slot.col) : 0
            y: slot ? slot.y : 0
            Behavior on x { enabled: tile.placed; NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }
            Behavior on y { enabled: tile.placed; NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }
            draggable: true
            selected: board.cursor === index
            dropTarget: pinned.dropIndex === index
            number: index < 9 ? String(index + 1) : index < 18 ? "⇧" + (index - 8) : ""
            onDragMoved: at => {
              const point = mapToItem(pinned.contentItem, at.x, at.y)
              const spot = pinned.slotAt(point)
              pinned.dropIndex = spot === index ? -1 : spot
              const edge = point.y - pinned.contentY
              const nudge = edge < Style.space(20) ? -1 : edge > pinned.height - Style.space(20) ? 1 : 0
              pinned.contentY = Math.max(0, Math.min(pinned.contentHeight - pinned.height, pinned.contentY + nudge * Style.space(8)))
            }
            onDropped: {
              const target = pinned.dropIndex
              pinned.dropIndex = -1
              board.movePin(index, target)
            }
            onDragCanceled: pinned.dropIndex = -1
          }
        }
      }

      GridView {
        id: grid
        anchors.fill: parent
        visible: view.gridding
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: view.gridding ? board.results : []
        cellWidth: Math.floor(width / board.pinColumns)
        cellHeight: board.tileHeight
        highlight: Selection { inset: Style.space(2) }
        highlightMoveDuration: Style.duration(110)
        delegate: Tile {
          required property var modelData
          required property int index
          board: root
          row: modelData
          position: index
          selected: GridView.isCurrentItem
          width: grid.cellWidth
          height: grid.cellHeight
        }
      }

      ListView {
        id: list
        anchors.fill: parent
        visible: view.listing
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: view.listing ? board.results : []
        highlight: Selection { headroom: list.currentItem?.headroom || 0 }
        highlightMoveDuration: Style.duration(90)
        highlightMoveVelocity: -1
        highlightResizeDuration: 0
        delegate: ResultRow {
          required property var modelData
          required property int index
          width: list.width
          // Rows of one kind share a heading. Open windows have none.
          heading: modelData.kind && modelData.kind !== board.results[index - 1]?.kind ? tr.t(modelData.kind) : ""
          board: root
          row: modelData
        }
      }

      Rectangle {
        readonly property Flickable of: view.scroller
        visible: !board.calculating && of.contentHeight > of.height + 1
        anchors.right: parent.right
        anchors.rightMargin: -Style.space(9)
        width: Math.max(2, Style.space(3))
        radius: width / 2
        height: of.visibleArea.heightRatio * of.height
        y: of.visibleArea.yPosition * of.height
        color: Util.alpha(board.ink.text, of.moving ? 0.45 : 0.25)
      }
      Column {
        anchors.centerIn: parent
        width: parent.width
        spacing: Style.space(8)
        visible: !board.calculating && !board.results.length
        Label {
          anchors.horizontalCenter: parent.horizontalCenter
          text: board.windowsOnly ? "\u{F05B2}" : "\u{F0349}"
          font.family: Style.font.family
          font.pixelSize: Style.space(36)
          opacity: 0.35
        }
        Label {
          anchors.horizontalCenter: parent.horizontalCenter
          text: tr.t(board.windowsOnly ? "noWindows" : "empty")
        }
        Label {
          anchors.horizontalCenter: parent.horizontalCenter
          visible: !board.windowsOnly
          text: tr.t("emptyHelp")
          font.pixelSize: Style.font.bodySmall
          quiet: true
        }
      }
      ColumnLayout {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        visible: board.calculating
        spacing: Style.space(6)
        Rectangle {
          Layout.fillWidth: true
          implicitHeight: Style.space(68)
          radius: Style.cornerRadius
          color: board.answer ? Util.alpha(board.ink.text, 0.09) : board.hoverFill
          border.width: board.answer ? 1 : 0
          border.color: Commons.Color.accent
          Accessible.role: board.answer ? Accessible.Button : Accessible.StaticText
          Accessible.name: result.text
          Accessible.onPressAction: board.copyAnswer()
          RowLayout {
            anchors.fill: parent
            anchors.leftMargin: board.gap
            anchors.rightMargin: board.gap
            spacing: board.gap
            Rectangle {
              visible: !!board.answer?.swatch
              implicitWidth: Style.space(44)
              implicitHeight: Style.space(44)
              radius: Style.cornerRadius
              color: board.answer?.swatch || "transparent"
              border.width: 1
              border.color: Util.alpha(board.ink.text, 0.35)
            }
            Label {
              id: result
              Layout.fillWidth: true
              text: board.answerText()
              fontSizeMode: Text.HorizontalFit
              minimumPixelSize: Style.font.body
              font.pixelSize: board.answer ? Style.font.display : Style.font.title
            }
            Label {
              visible: !!board.answer
              text: ""
              opacity: 0.7
              font.family: Style.font.family
              font.pixelSize: Style.font.heading
            }
          }
          MouseArea {
            anchors.fill: parent
            enabled: board.answer !== null
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: board.copyAnswer()
          }
        }
        Repeater {
          model: board.answer?.alternatives || []
          Action {
            required property string modelData
            Layout.fillWidth: true
            leading: true
            label: modelData
            glyph: ""
            onTriggered: board.run(["wl-copy", "--", modelData])
          }
        }
        Label {
          Layout.fillWidth: true
          Layout.topMargin: Style.space(4)
          visible: !!board.pair && !!board.answer
          quiet: true
          font.pixelSize: Style.font.bodySmall
          text: !visible ? "" : board.pair.terms ? tr.t("rateTotal").arg(board.exchange.table.date)
            : tr.t("rateLine").arg(board.pair.from).arg(Commons.I18n.formatNumber(board.answer.rate))
              .arg(board.pair.to).arg(board.exchange.table.date)
        }
        Label {
          Layout.fillWidth: true
          visible: !!board.pair && (!!board.exchange?.errorKey || board.oldRates)
          text: visible ? tr.t(board.exchange?.errorKey || "oldRates") : ""
          wrapMode: Text.Wrap
        }
        RowLayout {
          Layout.topMargin: Style.space(4)
          visible: !!board.pair
          Action {
            enabled: !!board.exchange && !board.exchange.busy
            label: tr.t(board.exchange?.busy ? "fetching" : "refreshRates")
            filled: true
            onTriggered: board.exchange.refresh()
          }
          Action {
            visible: !!board.pair && !board.pair.terms
            label: tr.t("reverse")
            filled: true
            onTriggered: board.filterBy(board.pair.amount + " " + board.pair.to + " to " + board.pair.from)
          }
        }
      }
    }

    Rectangle {
      Layout.fillWidth: true
      implicitHeight: 1
      color: Util.alpha(board.ink.text, 0.12)
    }
    RowLayout {
      Layout.fillWidth: true
      spacing: Style.space(4)
      HintBar {
        Layout.fillWidth: true
        visible: !notice.visible
        // Icon buttons name themselves here while hovered or focused.
        text: helpButton.active ? "F1 " + tr.t("examples") : preferencesButton.active ? "Ctrl+, " + tr.t("preferences")
          : powerButton.active ? tr.t("power") : board.tileHint || tr.t(board.hint)
      }
      Label {
        id: notice
        Layout.fillWidth: true
        visible: !!text
        font.pixelSize: Style.font.bodySmall
        text: board.problem || (board.undo ? tr.t("unpinned").arg(board.undo.title) : "")
      }
      Action {
        visible: !!board.undo && !board.problem
        label: tr.t("undo") + "  Ctrl+Z"
        glyph: "\u{F054C}"
        filled: true
        activeFocusOnTab: false
        onTriggered: board.undoUnpin()
      }
      Action {
        id: helpButton
        label: tr.t("examples")
        glyph: "\u{F128}"
        compact: true
        onTriggered: board.filterBy("?")
      }
      Action {
        id: preferencesButton
        label: tr.t("preferences")
        glyph: "\u{F1DE}"
        compact: true
        visible: !!board.options
        onTriggered: board.configuring = true
      }
      Action {
        id: powerButton
        label: tr.t("power")
        glyph: "\u{F011}"
        compact: true
        selected: board.menuPage === "power"
        onTriggered: board.showPage("power", mapToItem(board, width, -Style.space(6)), true)
      }
    }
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
