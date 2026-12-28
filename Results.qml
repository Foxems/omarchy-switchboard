import QtQuick
import qs.Commons

// Whatever the search and tabs ask for: pinned tiles, every app, a list of
// results, or an answer. Only the one showing holds a model.
Item {
  id: view
  required property var board
  readonly property bool listing: !!board.query && !board.calculating
  readonly property bool gridding: !board.query && board.browsing
  readonly property bool pinning: !board.query && !board.browsing

  function follow(jump) {
    if (pinning) {
      pinned.follow(jump)
      return
    }
    const target = listing ? list : grid
    target.currentIndex = board.results.length ? board.cursor : -1
    if (!jump) return
    if (board.cursor <= 0) target.positionViewAtBeginning()
    else target.positionViewAtIndex(board.cursor, listing ? ListView.Contain : GridView.Contain)
  }

  // Where a menu for the selection opens.
  function anchor() {
    const item = pinning ? pinned.itemAt(board.cursor) : (listing ? list : grid).currentItem
    return item ? item.mapToItem(board, item.width * (listing ? 0.4 : 0.6), item.height * 0.6)
      : view.mapToItem(board, width / 2, 0)
  }

  PinGrid {
    id: pinned
    anchors.fill: parent
    visible: view.pinning
    board: view.board
  }
  GridView {
    id: grid
    anchors.fill: parent
    visible: view.gridding
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    model: view.gridding ? view.board.results : []
    cellWidth: Math.floor(width / view.board.pinColumns)
    cellHeight: view.board.tileHeight
    highlight: Selection { inset: Style.space(2) }
    highlightMoveDuration: Style.duration(110)
    delegate: Tile {
      required property var modelData
      required property int index
      board: view.board
      row: modelData
      position: index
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
    model: view.listing ? view.board.results : []
    highlight: Selection { row: true; headroom: list.currentItem?.headroom || 0 }
    highlightMoveDuration: Style.duration(90)
    highlightMoveVelocity: -1
    highlightResizeDuration: 0
    delegate: ResultRow {
      required property var modelData
      required property int index
      width: list.width
      // Rows of one kind share a heading. Open windows have none.
      heading: modelData.kind && modelData.kind !== view.board.results[index - 1]?.kind ? view.board.strings.t(modelData.kind) : ""
      board: view.board
      row: modelData
    }
  }
  ScrollMark {
    of: view.listing ? list : view.gridding ? grid : pinned
    visible: !view.board.calculating && of.contentHeight > of.height + 1
    anchors.right: parent.right
    anchors.rightMargin: -Style.space(10)
  }
  Column {
    anchors.centerIn: parent
    width: parent.width
    spacing: Style.space(8)
    visible: !view.board.calculating && !view.board.results.length
    Label {
      anchors.horizontalCenter: parent.horizontalCenter
      text: view.board.windowsOnly ? "\u{F05B2}" : "\u{F0349}"
      font.family: Style.font.family
      font.pixelSize: Style.space(36)
      opacity: 0.35
    }
    Label {
      anchors.horizontalCenter: parent.horizontalCenter
      text: view.board.strings.t(view.board.windowsOnly ? "noWindows" : "empty")
    }
    Label {
      anchors.horizontalCenter: parent.horizontalCenter
      visible: !view.board.windowsOnly
      text: view.board.strings.t("emptyHelp")
      font.pixelSize: Style.font.bodySmall
      quiet: true
    }
  }
  Loader {
    anchors.left: parent.left
    anchors.right: parent.right
    active: view.board.calculating
    sourceComponent: Answer { board: view.board }
  }
}
