import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons

// Pinned tiles under their group headings. Tiles can be dragged to reorder.
Flickable {
  id: pinned
  required property var board
  property int dropIndex: -1
  // Tiles slide once the grid has been laid out, never into their first place.
  property bool settled: false
  readonly property real cellWidth: Math.floor(width / board.pinColumns)
  contentHeight: board.arrangement.height
  boundsBehavior: Flickable.StopAtBounds
  clip: true
  Component.onCompleted: Qt.callLater(() => { settled = true })

  NumberAnimation { id: scrolling; target: pinned; property: "contentY"; duration: Style.duration(140); easing.type: Easing.OutCubic }

  // Keep the selection in sight. A changed model jumps, arrow keys glide.
  function follow(jump) {
    const slot = board.arrangement.slots[board.cursor]
    if (!slot) return
    const top = slot.row ? slot.y : 0
    const goal = Math.max(0, Math.min(top, Math.max(slot.y + board.tileHeight - height, contentY)))
    scrolling.stop()
    if (jump) contentY = goal
    else if (goal !== contentY) {
      scrolling.to = goal
      scrolling.start()
    }
  }

  function itemAt(index) { return tiles.itemAt(index) }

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

  // Scrolls while a tile is held near the top or bottom edge.
  function nudge(y) {
    const edge = y - contentY
    const step = edge < Style.space(20) ? -1 : edge > height - Style.space(20) ? 1 : 0
    contentY = Math.max(0, Math.min(contentHeight - height, contentY + step * Style.space(8)))
  }

  Repeater {
    model: pinned.board.arrangement.heads
    Heading {
      id: groupHead
      required property var modelData
      y: modelData.y
      width: pinned.width
      text: modelData.name
      hot: groupMouse.containsMouse
      Accessible.role: Accessible.Button
      Accessible.name: pinned.board.strings.t("renameGroup") + ": " + modelData.name
      MouseArea {
        id: groupMouse
        anchors.left: parent.left
        width: groupHead.reach
        height: parent.height
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: pinned.board.editGroup("renameGroup", groupHead.modelData.name,
          mapToItem(pinned.board, 0, height))
      }
    }
  }
  Selection {
    readonly property var slot: pinned.board.arrangement.slots[pinned.board.cursor]
    visible: !!slot
    inset: Style.space(2)
    x: slot ? pinned.xOf(slot.col) : 0
    y: slot ? slot.y : 0
    width: pinned.cellWidth
    height: pinned.board.tileHeight
    Behavior on x { enabled: pinned.settled; NumberAnimation { duration: Style.duration(110); easing.type: Easing.OutCubic } }
    Behavior on y { enabled: pinned.settled; NumberAnimation { duration: Style.duration(110); easing.type: Easing.OutCubic } }
  }
  Repeater {
    id: tiles
    // Matching by pin keeps each tile alive, so a reorder can slide it.
    model: ScriptModel { values: pinned.board.pins; objectProp: "pid" }
    Tile {
      id: tile
      required property var modelData
      required property int index
      readonly property var slot: pinned.board.arrangement.slots[index]
      property bool placed: false
      Component.onCompleted: {
        // A pin brought back by undo fades into its old place.
        if (pinned.settled) arrive.play(0, Style.space(6))
        Qt.callLater(() => { placed = true })
      }
      Arrive { id: arrive; view: tile }
      transform: arrive.shift
      board: pinned.board
      row: modelData
      position: index
      width: pinned.cellWidth
      height: pinned.board.tileHeight
      x: slot ? pinned.xOf(slot.col) : 0
      y: slot ? slot.y : 0
      Behavior on x { enabled: tile.placed && pinned.settled; NumberAnimation { duration: Style.duration(180); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }
      Behavior on y { enabled: tile.placed && pinned.settled; NumberAnimation { duration: Style.duration(180); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }
      draggable: true
      dropTarget: pinned.dropIndex === index
      number: index < 9 ? String(index + 1) : index < 18 ? "⇧" + (index - 8) : ""
      onDragMoved: at => {
        const point = mapToItem(pinned.contentItem, at.x, at.y)
        const spot = pinned.slotAt(point)
        pinned.dropIndex = spot === index ? -1 : spot
        pinned.nudge(point.y)
      }
      onDropped: {
        const target = pinned.dropIndex
        pinned.dropIndex = -1
        pinned.board.movePin(index, target)
      }
      onDragCanceled: pinned.dropIndex = -1
    }
  }
}
