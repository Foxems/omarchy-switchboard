import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Commons
import qs.Commons as Commons
import "Calculator.js" as Calculator

Rectangle {
  id: board
  required property var library
  required property var dock
  signal dismiss()

  readonly property var ink: Commons.Color.menu
  readonly property int gap: Style.space(12)
  readonly property string query: search.text.trim()
  readonly property var answer: Calculator.calculate(query)
  readonly property bool calculating: answer !== null || query.startsWith("=")
  readonly property bool browsing: showAll || query !== "" || !pins.length
  property bool showAll: false
  property bool power: false
  property string pending: ""
  property var catalog: []
  property var matches: []
  function refresh() {
    catalog = library ? library.sortedEntries("") : []
    refreshSearch()
  }
  function refreshSearch() {
    matches = library && query && !calculating ? library.sortedEntries(query) : []
  }
  onLibraryChanged: refresh()
  onQueryChanged: refreshSearch()
  readonly property var pins: {
    if (!dock) return []
    const byId = new Map(catalog.map(row => [row.entry.id, row]))
    return dock.pinnedKeys.map(id => byId.get(id)).filter(Boolean)
  }
  readonly property var results: {
    if (!library || calculating || power) return []
    if (!query) return browsing ? catalog : pins
    return matches
  }
  Connections {
    target: board.library
    function onAppsChanged() { board.refresh() }
  }
  Translations { id: tr; directory: decodeURIComponent(Qt.resolvedUrl("i18n").toString()) }

  function focusSearch() { search.forceActiveFocus() }

  function run(argv) {
    Util.execArgv(argv)
    dismiss()
  }

  function launch(entry) {
    library.launch(entry.id, library.entryName(entry))
    dismiss()
  }

  function back() {
    if (pending) pending = ""
    else if (power) power = false
    else if (search.text) search.clear()
    else if (showAll) showAll = false
    else dismiss()
  }

  function copyAnswer() {
    if (answer !== null) run(["wl-copy", "--", String(answer)])
  }

  implicitWidth: Style.space(516)
  implicitHeight: Style.space(506)
  color: ink.background
  radius: Style.cornerRadius
  border.width: Math.max(1, Style.space(2))
  border.color: ink.border
  MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

  component Label: Text {
    textFormat: Text.PlainText
    font.family: Style.font.menuFamily
    font.pixelSize: Style.font.subtitle
    color: board.ink.text
    elide: Text.ElideRight
  }

  component Action: Rectangle {
    id: action
    required property string label
    property string glyph: ""
    property bool filled: false
    signal triggered()
    implicitWidth: caption.implicitWidth + board.gap * 2 + (glyph ? Style.space(26) : 0)
    implicitHeight: Style.space(36)
    radius: Style.cornerRadius
    activeFocusOnTab: visible
    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.onPressAction: triggered()
    color: activeFocus || hit.containsMouse ? board.ink.selectedBackground
      : filled ? Util.alpha(board.ink.text, 0.055) : "transparent"
    border.width: activeFocus ? 1 : 0
    border.color: board.ink.border
    Keys.onReturnPressed: triggered()
    Keys.onEnterPressed: triggered()
    Keys.onSpacePressed: triggered()
    Row {
      id: face
      anchors.centerIn: parent
      spacing: Style.space(8)
      Label {
        visible: action.glyph !== ""
        text: action.glyph
        font.family: Style.font.family
        font.pixelSize: Style.font.heading
        color: board.ink.selectedText
        anchors.verticalCenter: parent.verticalCenter
      }
      Label {
        id: caption
        text: action.label
        width: Math.min(implicitWidth, Math.max(0, action.width - (action.glyph ? Style.space(34) : board.gap)))
        anchors.verticalCenter: parent.verticalCenter
      }
    }
    MouseArea {
      id: hit
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: action.triggered()
    }
  }

  Keys.onEscapePressed: back()
  ColumnLayout {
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
        maximumLength: 128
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
          if (board.calculating) board.copyAnswer()
          else if (grid.currentIndex >= 0 && board.results[grid.currentIndex])
            board.launch(board.results[grid.currentIndex].entry)
        }
        Keys.onPressed: event => {
          const key = Util.readingKey(event)
          if (event.modifiers & Qt.ControlModifier && key === Qt.Key_P && grid.currentItem && board.dock) {
            grid.currentItem.togglePin()
          } else if (key === Qt.Key_Up) grid.moveCurrentIndexUp()
          else if (key === Qt.Key_Down) grid.moveCurrentIndexDown()
          else if (!text && key === Qt.Key_Left) grid.currentIndex = Math.max(0, grid.currentIndex - 1)
          else if (!text && key === Qt.Key_Right) grid.currentIndex = Math.min(grid.count - 1, grid.currentIndex + 1)
          else return
          event.accepted = true
        }
      }
    }

    RowLayout {
      Layout.fillWidth: true
      Label {
        Layout.fillWidth: true
        font.bold: true
        font.pixelSize: Style.font.title
        text: board.power ? tr.t("power") : board.calculating ? tr.t("calc")
          : board.query ? tr.t("results") : tr.t(board.browsing ? "all" : "pins")
      }
      Action {
        visible: board.power || board.query || board.pins.length > 0
        label: board.power || board.browsing ? tr.t("back") : tr.t("all")
        glyph: board.power || board.browsing ? (Commons.I18n.rightToLeft ? "" : "") : ""
        onTriggered: {
          if (board.power || board.browsing) board.back()
          else board.showAll = true
          board.focusSearch()
        }
      }
    }

    Item {
      Layout.fillWidth: true
      Layout.fillHeight: true
      GridView {
        id: grid
        function resetSelection() {
          currentIndex = count ? 0 : -1
          positionViewAtBeginning()
        }
        onModelChanged: Qt.callLater(resetSelection)
        anchors.fill: parent
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: board.results
        readonly property int columns: board.query ? 1 : Math.max(1, Math.floor(width / Style.space(108)))
        cellWidth: Math.floor(width / columns)
        cellHeight: Style.space(board.query ? 48 : 90)
        delegate: Rectangle {
          id: tile
          required property var modelData
          required property int index
          readonly property var entry: modelData.entry
          readonly property bool selected: GridView.isCurrentItem || mouse.containsMouse
          readonly property bool pinned: !!board.dock && board.dock.isPinned(entry.id)
          function togglePin() {
            if (board.dock) board.dock.setPinned(entry.id, !pinned)
          }
          width: grid.cellWidth
          height: grid.cellHeight
          radius: Style.cornerRadius
          color: selected ? board.ink.selectedBackground : "transparent"
          Image {
            id: icon
            width: Style.space(board.query ? 28 : 38)
            height: width
            x: board.query ? (Commons.I18n.rightToLeft ? parent.width - width - board.gap : board.gap) : (parent.width - width) / 2
            y: board.query ? (parent.height - height) / 2 : board.gap
            sourceSize: Qt.size(width * 2, height * 2)
            fillMode: Image.PreserveAspectFit
            source: board.library ? board.library.iconSource(tile.entry.icon) : ""
          }
          Label {
            x: board.query ? (Commons.I18n.rightToLeft ? Style.space(36) : icon.width + board.gap * 2) : Style.space(4)
            y: board.query ? (parent.height - height) / 2 : icon.y + icon.height + Style.space(8)
            width: parent.width - (board.query ? icon.width + board.gap * 2 + Style.space(36) : Style.space(8))
            horizontalAlignment: board.query ? Text.AlignLeft : Text.AlignHCenter
            text: board.library ? board.library.entryName(tile.entry) : ""
            color: tile.selected ? board.ink.selectedText : board.ink.text
          }
          Label {
            visible: board.browsing && tile.pinned
            anchors.right: parent.right
            anchors.margins: Style.space(8)
            anchors.top: parent.top
            text: ""
            color: board.ink.selectedText
            font.family: Style.font.family
          }
          MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: event => {
              if (event.button === Qt.RightButton) tile.togglePin()
              else board.launch(tile.entry)
            }
          }
        }
      }
      Rectangle {
        visible: grid.contentHeight > grid.height
        anchors.right: parent.right
        width: Math.max(2, Style.space(3))
        height: grid.visibleArea.heightRatio * grid.height
        y: grid.visibleArea.yPosition * grid.height
        color: Util.alpha(board.ink.text, 0.38)
      }
      Label {
        anchors.centerIn: parent
        visible: !board.power && !board.calculating && !grid.count
        text: tr.t("empty")
      }
      ColumnLayout {
        anchors.centerIn: parent
        visible: !board.power && board.calculating
        spacing: board.gap
        Label {
          Layout.alignment: Qt.AlignHCenter
          text: board.answer === null ? tr.t("invalid") : Commons.I18n.formatNumber(board.answer)
          font.pixelSize: Style.font.display
          color: board.ink.selectedText
        }
        Action {
          visible: board.answer !== null
          Layout.alignment: Qt.AlignHCenter
          label: tr.t("copy")
          glyph: ""
          filled: true
          onTriggered: board.copyAnswer()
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
              else board.pending = modelData[0]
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
          Action { label: tr.t("cancel"); onTriggered: board.pending = "" }
          Action {
            label: board.pending ? tr.t(board.pending) : ""
            filled: true
            onTriggered: board.run(["omarchy-system", board.pending])
          }
        }
      }
    }

    Label {
      visible: !board.power && !board.calculating && board.height >= Style.space(440)
      Layout.fillWidth: true
      opacity: 0.65
      font.pixelSize: Style.font.bodySmall
      text: tr.t("hint")
    }
    RowLayout {
      visible: !board.power && board.height >= Style.space(400)
      Layout.fillWidth: true
      spacing: board.gap
      Repeater {
        model: [
          ["settings", "", ["omarchy-menu", "summon", "setup"]],
          ["themes", "", ["omarchy-launch-browser", "https://themes.omarchy.org/"]],
          ["plugins", "", ["omarchy-launch-browser", "https://plugins.omarchy.org/"]]
        ]
        Action {
          required property var modelData
          Layout.fillWidth: true
          Layout.preferredWidth: 1
          label: tr.t(modelData[0])
          glyph: modelData[1]
          filled: true
          onTriggered: board.run(modelData[2])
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
      Action {
        Layout.maximumWidth: board.width * 0.46
        label: Quickshell.env("USER") || tr.t("home")
        glyph: ""
        onTriggered: board.run(["xdg-open", Quickshell.env("HOME")])
      }
      Item { Layout.fillWidth: true }
      Action {
        label: tr.t("power")
        glyph: ""
        onTriggered: {
          board.pending = ""
          board.power = !board.power
          board.focusSearch()
        }
      }
    }
  }
}
