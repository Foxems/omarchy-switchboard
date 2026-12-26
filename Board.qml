import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Commons
import qs.Commons as Commons
import "Calculator.js" as Calculator
import "Currency.js" as Currency
import "Places.js" as Paths
import "Search.js" as Search

Rectangle {
  id: board
  required property var library
  required property var dock
  signal dismiss()
  signal tasksRequested(string filter)

  readonly property var ink: Commons.Color.menu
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
  // Keyboard selection is outlined, hover is only tinted, so the two never look alike.
  readonly property color hoverFill: Util.alpha(ink.text, 0.06)
  readonly property color selectedFill: Util.alpha(ink.text, 0.09)
  readonly property string section: power || calculating || help ? "" : windowsOnly ? "windows" : actionsOnly ? "actions"
    : shortcutMode ? "places" : query ? "" : browsing ? "all" : "pins"
  readonly property var sections: (pins.length ? ["pins"] : []).concat(["all", "windows", "actions", "places"])
  readonly property string context: power ? "power" : pair ? "currency" : calculating ? "calc" : help ? "examples"
    : section ? "" : "results"
  readonly property string problem: places.missing ? tr.t("missing").arg(places.missing) : menuPins?.failed ? tr.t("pinError") : ""
  readonly property string hint: power ? "powerHint" : pair ? (answer ? "currencyHint" : "refreshHint")
    : calculating ? (answer ? "calcHint" : "clearHint")
    : help ? "exampleHint" : section === "places" ? "placeHint" : section === "windows" ? "windowHint"
    : section === "actions" ? "actionHint" : section === "pins" ? "hint" : section === "all" ? "allHint" : "resultHint"
  // Spells out the shortcut number and workspace badge of the tile under the pointer.
  readonly property string tileHint: {
    const tile = grid.hovered
    if (!tile || query || power) return ""
    const parts = []
    if (!browsing && tile.index < 9) parts.push("Ctrl+" + (tile.index + 1))
    if (tile.spaces) parts.push(tile.spaces === "–" ? tr.t("minimized") : tr.t("openOn").arg(tile.spaces.replace(/ /g, ", ")))
    return parts.length ? parts.concat(tr.t("more")).join("  ·  ") : ""
  }
  readonly property bool browsing: showAll || query !== "" || !pins.length
  property bool showAll: false
  property bool configuring: false
  property bool power: false
  property string pending: ""
  property var contextEntry: null
  property bool renaming: false
  property bool desktopActions: false
  property bool confirmRemoval: false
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
  onQueryChanged: places.missing = ""
  readonly property var byId: new Map(catalog.map(row => [row.entry.id, row]))
  readonly property var pins: menuPins ? menuPins.keys.map((id, i) =>
    byId.get(id) || Paths.fromPin(id, menuPins.records[i].name)).filter(Boolean) : []
  readonly property var results: {
    if (!library || calculating || power) return []
    if (!query) return browsing ? catalog : pins
    if (placesOnly) return places.rows
    if (destination) return [destination]
    if (help) return Search.examples(query, key => tr.t(key))
    const results = Search.search(query, matches, dock?.items || [], byId, key => tr.t(key), hasTaskline, hasReel)
    if (windowsOnly || actionsOnly) return results
    const filter = Search.normalize(query)
    return pins.filter(row => row.entry.target && Search.normalize(row.title + " " + row.entry.target).includes(filter)).concat(results)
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

  function activate(row, newWindow) {
    if (!row) return
    if (row.example) filterBy(row.example)
    else if (row.entry?.target) places.open(row.entry, newWindow ? "terminal" : "files")
    else if (row.command) run(row.command)
    else if (row.win) {
      if (newWindow && row.app) launch(row.app)
      else if (row.win.toplevel) {
        dock.bringForward(row.win)
        dismiss()
      }
    } else launch(row.entry)
  }

  function filterBy(prefix) {
    search.text = prefix
    search.cursorPosition = prefix.length
    focusSearch()
  }

  function openSection(name) {
    // Plain search text carries over, so "notes" becomes "@notes".
    const text = query && !section && !calculating && !help && !power ? query : ""
    power = false
    pending = ""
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

  // Workspaces holding an app's windows, for the tile badge.
  function whereabouts(id) {
    const windows = dock?.itemsByKey?.[id]?.windows || []
    const spaces = Array.from(new Set(windows.filter(win => !win.minimized && win.workspaceId >= 1)
      .map(win => win.workspaceId))).sort((a, b) => a - b)
    if (!spaces.length) return windows.length ? "–" : ""
    return spaces.slice(0, 3).map(id => Commons.I18n.formatNumber(id)).join(" ") + (spaces.length > 3 ? "…" : "")
  }

  function openActions(entry) {
    places.missing = ""
    contextEntry = entry
    openButton.forceActiveFocus()
  }

  function closeActions() {
    renaming = false
    desktopActions = false
    confirmRemoval = false
    contextEntry = null
    focusSearch()
  }

  function renameShortcut() {
    const pin = pins.find(row => row.entry.id === contextEntry.id)
    nameInput.text = pin?.title || contextEntry.name
    renaming = true
    nameInput.forceActiveFocus()
    nameInput.selectAll()
  }

  function showDesktopActions() {
    desktopActions = true
    nativeList.currentIndex = 0
    nativeList.forceActiveFocus()
  }

  function saveName() {
    menuPins.rename(contextEntry.id, nameInput.text)
    closeActions()
  }

  function movePin(from, to) {
    if (browsing || !pins[from] || !pins[to] || from === to) return
    grid.nextSelection = to
    menuPins.move(pins[from].entry.id, pins[to].entry.id)
  }

  function back() {
    if (configuring) configuring = false
    else if (renaming || desktopActions || confirmRemoval) {
      renaming = false
      desktopActions = false
      confirmRemoval = false
      openButton.forceActiveFocus()
    } else if (contextEntry) closeActions()
    else if (pending) pending = ""
    else if (power) power = false
    else if (search.text) search.clear()
    else if (showAll) showAll = false
    else { dismiss(); return }
    if (!contextEntry) focusSearch()
  }

  function copyAnswer() {
    if (answer !== null) run(["wl-copy", "--", String(answer.value)])
  }

  function answerText() {
    if (!answer) return tr.t(!pair ? "invalid" : exchange?.table ? "unavailable" : "needRates")
    if (typeof answer.value === "string") return answer.value
    return Commons.I18n.formatNumber(answer.value, answer.decimals) + (answer.symbol ? " " + answer.symbol : "")
  }

  // Keep the panel stable while switching between pins, search and actions.
  readonly property int preferredColumns: options?.columns || 4
  readonly property int pinColumns: Math.max(1, Math.min(preferredColumns, Math.floor((width - gap * 4) / Style.space(120))))
  readonly property int pinRows: Math.max(2, Math.min(4, Math.ceil(pins.length / pinColumns)))
  readonly property int tileHeight: Style.space(100)
  implicitWidth: Style.space(608 + (preferredColumns - 4) * 122)
  implicitHeight: Style.space(440) + (pinRows - 2) * tileHeight
  color: ink.background
  radius: Style.cornerRadius
  border.width: Math.max(1, Style.space(2))
  border.color: ink.border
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
    if (configuring || contextEntry || power) return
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
    visible: !board.contextEntry && !board.configuring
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
        text: ""
        font.family: Style.font.family
        color: board.ink.selectedText
      }
      TextInput {
        id: search
        anchors.left: lens.right
        anchors.right: parent.right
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
          opacity: 0.65
          font: search.font
        }
        onTextEdited: {
          board.power = false
          board.pending = ""
        }
        onAccepted: {
          if (board.power) return
          if (board.calculating) board.copyAnswer()
          else board.activate(board.results[grid.currentIndex], false)
        }
        Keys.onPressed: event => {
          const key = Util.readingKey(event)
          const entry = grid.currentItem?.entry
          const ctrl = event.modifiers & Qt.ControlModifier
          const enter = key === Qt.Key_Return || key === Qt.Key_Enter
          if (board.power) return
          if (ctrl && key >= Qt.Key_1 && key <= Qt.Key_9) {
            if (!event.isAutoRepeat) board.activate(board.pins[key - Qt.Key_1], false)
          } else if (ctrl && enter && entry?.target && !entry.web) {
            if (!event.isAutoRepeat) places.open(entry, "editor")
          } else if (ctrl && (event.modifiers & Qt.ShiftModifier) && key === Qt.Key_C && entry?.target) {
            board.run(["wl-copy", "--", entry.target])
          } else if (ctrl && key === Qt.Key_Comma) {
            board.configuring = true
          } else if (ctrl && key === Qt.Key_R && board.pair && !board.power) {
            board.exchange.refresh()
          } else if ((event.modifiers & Qt.ShiftModifier) && enter) {
            board.activate(board.results[grid.currentIndex], true)
          } else if (entry && (key === Qt.Key_Menu || (key === Qt.Key_F10 && event.modifiers & Qt.ShiftModifier))) {
            board.openActions(entry)
          } else if (ctrl && key === Qt.Key_P && entry && board.menuPins) {
            if (!event.isAutoRepeat) board.menuPins.toggle(entry.id)
          } else if (ctrl && !board.browsing && (key === Qt.Key_Left || key === Qt.Key_Right)) {
            board.movePin(grid.currentIndex, grid.currentIndex + (key === Qt.Key_Left ? -1 : 1))
          } else if (key === Qt.Key_Up || key === Qt.Key_Down) {
            if (key === Qt.Key_Up) grid.moveCurrentIndexUp()
            else grid.moveCurrentIndexDown()
            grid.savedIndex = Math.max(0, grid.currentIndex)
          } else if (!text && key === Qt.Key_Left) grid.currentIndex = Math.max(0, grid.currentIndex - 1)
          else if (!text && key === Qt.Key_Right) grid.currentIndex = Math.min(grid.count - 1, grid.currentIndex + 1)
          else return
          event.accepted = true
        }
      }
    }

    Item {
      Layout.fillWidth: true
      implicitHeight: Style.space(36)
      Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: 1
        color: Util.alpha(board.ink.text, 0.16)
      }
      RowLayout {
        anchors.fill: parent
        spacing: 0
        Repeater {
          model: board.sections
          Tab {
            required property string modelData
            readonly property string prefix: ({ windows: "@", actions: ">", places: "~" })[modelData] || ""
            Layout.fillWidth: true
            Layout.maximumWidth: implicitWidth
            Layout.fillHeight: true
            label: tr.t(modelData)
            shortcut: board.width >= Style.space(560) ? prefix : ""
            current: board.section === modelData
            onTriggered: board.openSection(modelData)
          }
        }
        Label {
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          Layout.bottomMargin: Style.space(4)
          visible: board.width >= Style.space(560)
          horizontalAlignment: Text.AlignRight
          opacity: 0.7
          font.pixelSize: Style.font.bodySmall
          text: board.context ? tr.t(board.context) : ""
        }
      }
    }

    Item {
      Layout.fillWidth: true
      Layout.fillHeight: true
      GridView {
        id: grid
        property int nextSelection: -1
        property string previousQuery: ""
        property int savedIndex: 0
        property int dropIndex: -1
        property Item hovered: null
        function resetSelection() {
          // A live window title change can refresh the model between keystrokes.
          if (!board.query || previousQuery !== board.query) savedIndex = 0
          previousQuery = board.query
          const target = nextSelection >= 0 ? nextSelection : savedIndex
          currentIndex = Math.min(count - 1, target)
          nextSelection = -1
          if (currentIndex <= 0) positionViewAtBeginning()
          else positionViewAtIndex(currentIndex, GridView.Contain)
        }
        onModelChanged: Qt.callLater(resetSelection)
        anchors.fill: parent
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: board.results
        readonly property int columns: board.query ? 1 : board.pinColumns
        cellWidth: Math.floor(width / columns)
        readonly property int listRows: Math.max(1, Math.round(height / Style.space(46)))
        cellHeight: board.query ? Math.max(Style.space(40), Math.floor(height / listRows)) : board.tileHeight
        delegate: Rectangle {
          id: tile
          required property var modelData
          required property int index
          readonly property var entry: modelData.entry || modelData.app
          readonly property var win: modelData.win
          readonly property string title: modelData.title || (board.library && entry ? board.library.entryName(entry) : "")
          readonly property bool selected: GridView.isCurrentItem
          readonly property string spaces: !board.query && board.options?.indicators && entry && !entry.target
            ? board.whereabouts(entry.id) : ""
          readonly property bool pinned: !!entry && !!board.menuPins && board.menuPins.keys.includes(entry.id)
          width: grid.cellWidth
          height: grid.cellHeight
          radius: Style.cornerRadius
          border.color: board.ink.border
          border.width: grid.dropIndex === index ? 2 : selected ? 1 : 0
          opacity: mouse.moving && mouse.pressed ? 0.5 : 1
          color: selected ? board.selectedFill : mouse.containsMouse ? board.hoverFill : "transparent"
          Accessible.role: Accessible.ListItem
          Accessible.name: title
          Accessible.onPressAction: board.activate(modelData, false)
          Image {
            id: icon
            width: Style.space(board.query ? 28 : 38)
            height: width
            x: board.query ? (Commons.I18n.rightToLeft ? parent.width - width - board.gap : board.gap) : (parent.width - width) / 2
            y: board.query ? (parent.height - height) / 2 : Style.space(20)
            sourceSize: Qt.size(width * 2, height * 2)
            fillMode: Image.PreserveAspectFit
            source: board.library && tile.entry && !tile.entry.target ? board.library.iconSource(tile.entry.icon) : ""
            Label {
              visible: !tile.entry || !!tile.entry.target
              anchors.centerIn: parent
              font.family: Style.font.family
              font.pixelSize: board.query ? Style.font.heading : Style.font.displayLarge
              text: tile.modelData.glyph || ""
              color: board.ink.selectedText
            }
          }
          Label {
            x: board.query ? (Commons.I18n.rightToLeft ? detail.width + board.gap * 2 : icon.width + board.gap * 2) : Style.space(4)
            y: board.query ? (parent.height - height) / 2 : icon.y + icon.height + Style.space(8)
            width: parent.width - (board.query ? icon.width + detail.width + board.gap * 4 : Style.space(8))
            horizontalAlignment: board.query ? Text.AlignLeft : Text.AlignHCenter
            fontSizeMode: board.query ? Text.FixedSize : Text.HorizontalFit
            minimumPixelSize: Style.font.bodySmall
            text: tile.title
            color: board.ink.text
          }
          Label {
            id: detail
            visible: !!board.query && !board.actionsOnly
            anchors.right: parent.right
            anchors.rightMargin: board.gap
            anchors.verticalCenter: parent.verticalCenter
            font.pixelSize: Style.font.bodySmall
            opacity: 0.75
            text: !board.query || board.actionsOnly ? "" : tile.modelData.detail ? tile.modelData.detail : tile.win
              ? (tile.win.minimized ? tr.t("minimized") : tr.t("workspace").arg(Commons.I18n.formatNumber(tile.win.workspaceId)))
              : tile.modelData.command ? tr.t("action") : tile.pinned ? tr.t("pins")
              : tile.entry?.target ? tr.t(tile.entry.web ? "website" : "folder") : tr.t("app")
          }
          Label {
            readonly property bool jump: !board.browsing && tile.index < 9
            visible: !board.query && (jump || (board.browsing && tile.pinned))
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.margins: Style.space(8)
            opacity: 0.6
            text: jump ? Commons.I18n.formatNumber(tile.index + 1) : ""
            font.family: jump ? Style.font.menuFamily : Style.font.family
            font.pixelSize: Style.font.bodySmall
          }
          Rectangle {
            visible: !!tile.spaces
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Style.space(6)
            width: Math.max(height, badge.implicitWidth + Style.space(10))
            height: badge.implicitHeight + Style.space(3)
            radius: Style.cornerRadius
            color: Util.alpha(board.ink.text, 0.14)
            Label {
              id: badge
              anchors.centerIn: parent
              text: tile.spaces
              font.pixelSize: Style.font.bodySmall
            }
          }
          MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            onContainsMouseChanged: {
              if (containsMouse) grid.hovered = tile
              else if (grid.hovered === tile) grid.hovered = null
            }
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            property point start
            property bool moving: false
            preventStealing: !board.browsing
            cursorShape: moving && pressed ? Qt.ClosedHandCursor : Qt.PointingHandCursor
            onPressed: event => {
              start = Qt.point(event.x, event.y)
              moving = false
            }
            onPositionChanged: event => {
              if (board.browsing || !(pressedButtons & Qt.LeftButton)) return
              if (!moving && Math.hypot(event.x - start.x, event.y - start.y) < Qt.styleHints.startDragDistance) return
              moving = true
              const point = mapToItem(grid.contentItem, event.x, event.y)
              grid.dropIndex = grid.indexAt(point.x, point.y)
            }
            onCanceled: { moving = false; grid.dropIndex = -1 }
            onReleased: {
              const target = grid.dropIndex
              grid.dropIndex = -1
              if (moving) board.movePin(tile.index, target)
            }
            onClicked: event => {
              if (moving) return
              if (event.button === Qt.RightButton) {
                if (tile.entry) board.openActions(tile.entry)
              } else board.activate(tile.modelData, event.modifiers & Qt.ShiftModifier)
            }
          }
        }
      }
      Rectangle {
        visible: grid.contentHeight > grid.height
        anchors.right: parent.right
        anchors.rightMargin: -Style.space(8)
        width: Math.max(2, Style.space(3))
        height: grid.visibleArea.heightRatio * grid.height
        y: grid.visibleArea.yPosition * grid.height
        color: Util.alpha(board.ink.text, 0.38)
      }
      Label {
        anchors.centerIn: parent
        visible: !board.power && !board.calculating && !grid.count
        text: tr.t(board.windowsOnly ? "noWindows" : "empty")
      }
      ColumnLayout {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        visible: !board.power && board.calculating
        spacing: Style.space(6)
        Rectangle {
          Layout.fillWidth: true
          implicitHeight: Style.space(68)
          radius: Style.cornerRadius
          color: board.answer ? board.selectedFill : board.hoverFill
          border.width: board.answer ? 1 : 0
          border.color: board.ink.border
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
          opacity: 0.75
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
      ColumnLayout {
        anchors.centerIn: parent
        visible: board.power
        spacing: Style.space(6)
        Repeater {
          model: board.pending ? [] : [["lock", ""], ["logout", "󰍃"], ["reboot", "󰜉"], ["shutdown", ""]]
          Action {
            required property var modelData
            Layout.preferredWidth: Style.space(208)
            label: tr.t(modelData[0])
            glyph: modelData[1]
            filled: true
            onTriggered: {
              if (modelData[0] === "lock") board.run(["omarchy-system-lock"])
              else {
                board.pending = modelData[0]
                cancelPower.forceActiveFocus()
              }
            }
          }
        }
        Label {
          visible: !!board.pending
          Layout.alignment: Qt.AlignHCenter
          text: tr.t("confirm")
        }
        RowLayout {
          visible: !!board.pending
          Action {
            id: cancelPower
            label: tr.t("cancel")
            onTriggered: board.back()
          }
          Action {
            label: board.pending ? tr.t(board.pending) : ""
            filled: true
            onTriggered: board.run(["omarchy-system", board.pending])
          }
        }
      }
    }

    Rectangle {
      Layout.fillWidth: true
      implicitHeight: 1
      color: Util.alpha(board.ink.text, 0.16)
    }
    RowLayout {
      Layout.fillWidth: true
      spacing: Style.space(4)
      Label {
        Layout.fillWidth: true
        opacity: board.problem ? 1 : 0.7
        font.pixelSize: Style.font.bodySmall
        // Icon buttons name themselves here while hovered or focused.
        text: board.problem || (helpButton.active ? tr.t("examples") + "  ·  F1"
          : preferencesButton.active ? tr.t("preferences") + "  ·  Ctrl+,"
          : powerButton.active ? tr.t("power") : board.tileHint || tr.t(board.hint))
      }
      Action {
        id: helpButton
        label: tr.t("examples")
        glyph: ""
        compact: true
        onTriggered: {
          board.power = false
          board.pending = ""
          board.filterBy("?")
        }
      }
      Action {
        id: preferencesButton
        label: tr.t("preferences")
        glyph: ""
        compact: true
        visible: !!board.options
        onTriggered: board.configuring = true
      }
      Action {
        id: powerButton
        label: tr.t("power")
        glyph: ""
        compact: true
        selected: board.power
        onTriggered: {
          board.pending = ""
          board.power = !board.power
          board.focusSearch()
        }
      }
    }
  }

  ColumnLayout {
    anchors.centerIn: parent
    width: Math.min(parent.width - board.gap * 4, Style.space(312))
    spacing: Style.space(8)
    visible: !!board.contextEntry && !board.renaming && !board.desktopActions
    readonly property string appId: board.contextEntry?.id || ""
    readonly property bool shortcut: !!board.contextEntry?.target
    readonly property var nativeActions: !shortcut && board.contextEntry
      ? Array.from(board.contextEntry.actions || []).filter(action => action && action.name && typeof action.execute === "function") : []
    id: actions
    Label {
      Layout.fillWidth: true
      horizontalAlignment: Text.AlignHCenter
      font.pixelSize: Style.font.heading
      font.bold: true
      text: actions.shortcut ? board.contextEntry.name : board.contextEntry && board.library ? board.library.entryName(board.contextEntry) : ""
    }
    Label {
      Layout.fillWidth: true
      horizontalAlignment: Text.AlignHCenter
      opacity: 0.7
      text: places.missing ? tr.t("missing").arg(places.missing)
        : board.confirmRemoval ? tr.t("removeConfirm") : actions.shortcut ? board.contextEntry.target : actions.appId
      wrapMode: Text.Wrap
      maximumLineCount: 2
    }
    Action {
      id: openButton
      Layout.fillWidth: true
      visible: !board.confirmRemoval
      label: tr.t("open")
      filled: true
      onTriggered: board.launch(board.contextEntry)
    }
    Action {
      visible: !board.confirmRemoval && actions.nativeActions.length > 0
      Layout.fillWidth: true
      label: tr.t("nativeActions")
      filled: true
      onTriggered: board.showDesktopActions()
    }
    Action {
      Layout.fillWidth: true
      visible: !board.confirmRemoval
      enabled: !!board.menuPins?.ready
      label: tr.t(board.menuPins?.keys.includes(actions.appId) ? "unpinMenu" : "pinMenu")
      filled: true
      onTriggered: {
        board.menuPins.toggle(actions.appId)
        board.closeActions()
      }
    }
    Action {
      Layout.fillWidth: true
      visible: actions.shortcut && !!board.menuPins?.keys.includes(actions.appId)
      label: tr.t("rename")
      filled: true
      onTriggered: board.renameShortcut()
    }
    Action {
      Layout.fillWidth: true
      visible: actions.shortcut && !board.contextEntry?.web
      label: tr.t("terminalHere")
      filled: true
      onTriggered: places.open(board.contextEntry, "terminal")
    }
    Action {
      Layout.fillWidth: true
      visible: actions.shortcut && !board.contextEntry?.web
      label: tr.t("editorHere")
      filled: true
      onTriggered: places.open(board.contextEntry, "editor")
    }
    Action {
      Layout.fillWidth: true
      visible: actions.shortcut
      label: tr.t(board.contextEntry?.web ? "copyUrl" : "copyPath")
      filled: true
      onTriggered: board.run(["wl-copy", "--", board.contextEntry.target])
    }
    Action {
      Layout.fillWidth: true
      visible: !board.confirmRemoval && !actions.shortcut
      label: tr.t(board.dock?.isPinned(actions.appId) ? "unpinDock" : "pinDock")
      filled: true
      onTriggered: {
        board.dock.setPinned(actions.appId, !board.dock.isPinned(actions.appId))
        board.closeActions()
      }
    }
    Action {
      Layout.fillWidth: true
      visible: !actions.shortcut
      label: tr.t(board.confirmRemoval ? "removeNow" : "remove")
      filled: true
      onTriggered: {
        if (!board.confirmRemoval) {
          board.confirmRemoval = true
          cancelButton.forceActiveFocus()
          return
        }
        board.library.remove(actions.appId, board.library.entryName(board.contextEntry))
        board.closeActions()
      }
    }
    Action {
      id: cancelButton
      Layout.fillWidth: true
      label: tr.t("cancel")
      onTriggered: board.closeActions()
    }
  }

  ColumnLayout {
    visible: board.renaming
    width: Math.min(parent.width - board.gap * 4, Style.space(384))
    anchors.centerIn: parent
    spacing: board.gap
    Label { text: tr.t("rename"); font.bold: true }
    Rectangle {
      Layout.fillWidth: true
      implicitHeight: Style.space(44)
      color: Util.alpha(board.ink.text, 0.06)
      border.color: board.ink.border
      TextInput {
        id: nameInput
        anchors.fill: parent
        anchors.margins: board.gap
        color: board.ink.text
        font.family: Style.font.menuFamily
        font.pixelSize: Style.font.subtitle
        clip: true
        selectByMouse: true
        maximumLength: 64
        Accessible.name: tr.t("rename")
        onAccepted: board.saveName()
      }
    }
    Label {
      Layout.fillWidth: true
      opacity: 0.7
      text: board.contextEntry?.target || ""
      elide: Text.ElideMiddle
    }
    RowLayout {
      Layout.alignment: Qt.AlignRight
      Action { label: tr.t("cancel"); onTriggered: board.back() }
      Action { label: tr.t("save"); filled: true; onTriggered: board.saveName() }
    }
  }
  ColumnLayout {
    visible: board.desktopActions
    anchors.centerIn: parent
    width: Math.min(parent.width - board.gap * 4, Style.space(384))
    Label { text: tr.t("nativeActions"); font.bold: true }
    ListView {
      id: nativeList
      Layout.fillWidth: true
      Layout.preferredHeight: Math.min(contentHeight, board.height - Style.space(130))
      clip: true
      spacing: Style.space(4)
      model: board.desktopActions ? actions.nativeActions : []
      Keys.onReturnPressed: event => { if (!event.isAutoRepeat) currentItem?.triggered() }
      Keys.onEnterPressed: event => { if (!event.isAutoRepeat) currentItem?.triggered() }
      delegate: Action {
        required property var modelData
        width: nativeList.width
        selected: ListView.isCurrentItem
        label: modelData.name
        filled: true
        onTriggered: {
          modelData.execute()
          board.dismiss()
        }
      }
    }
    Action { label: tr.t("back"); onTriggered: board.back() }
  }
}
