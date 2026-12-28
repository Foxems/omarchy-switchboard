import QtQuick
import qs.Commons
import qs.Commons as Commons

// One app, folder or website in the pinned and All apps grids.
Item {
  id: tile
  required property var board
  required property var row
  required property int position
  property bool draggable: false
  property bool dropTarget: false
  property string number: ""
  readonly property var entry: row.entry
  readonly property string title: row.title || (entry && board.library ? board.library.entryName(entry) : "")
  readonly property string spaces: board.options?.indicators && entry && !entry.target ? board.whereabouts(entry.id) : ""
  readonly property int windows: spaces ? Math.min(3, board.windowCount(entry.id)) : 0
  readonly property alias dragging: mouse.moving
  signal dragMoved(point at)
  signal dropped()
  signal dragCanceled()

  z: dragging || settle.running ? 2 : 0
  Accessible.role: Accessible.ListItem
  Accessible.name: title
  Accessible.onPressAction: board.activate(row, false)

  Rectangle {
    anchors.fill: parent
    anchors.margins: Style.space(2)
    radius: Style.cornerRadius
    opacity: tile.dropTarget || (mouse.containsMouse && !mouse.moving) ? 1 : 0
    visible: opacity > 0
    color: tile.board.hoverFill
    border.width: tile.dropTarget ? Math.max(1, Style.space(2)) : 0
    border.color: Commons.Color.accent
    Behavior on opacity { NumberAnimation { duration: Style.duration(100); easing.type: Easing.OutCubic } }
  }
  Item {
    id: face
    width: parent.width
    height: parent.height
    scale: mouse.moving ? 1.06 : 1
    opacity: mouse.moving ? 0.85 : 1
    Behavior on scale { NumberAnimation { duration: Style.duration(100); easing.type: Easing.OutCubic } }
    // A dropped tile travels from the pointer to its slot.
    ParallelAnimation {
      id: settle
      NumberAnimation { target: face; property: "x"; to: 0; duration: Style.duration(180); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
      NumberAnimation { target: face; property: "y"; to: 0; duration: Style.duration(180); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
    }
    Image {
      id: icon
      width: Style.space(48)
      height: width
      anchors.horizontalCenter: parent.horizontalCenter
      y: Style.space(16)
      sourceSize: Qt.size(width * 2, height * 2)
      fillMode: Image.PreserveAspectFit
      // The icon gives under a press. Its name and dots hold still.
      scale: mouse.pressed && !mouse.moving ? 0.88 : 1
      Behavior on scale { NumberAnimation { duration: Style.duration(140); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }
      source: tile.board.library && tile.entry && !tile.entry.target ? tile.board.library.iconSource(tile.entry.icon) : ""
      Label {
        visible: !!tile.entry?.target
        anchors.centerIn: parent
        font.family: Style.font.family
        font.pixelSize: Style.space(38)
        text: tile.row.glyph || ""
      }
    }
    Label {
      id: caption
      anchors.top: icon.bottom
      anchors.topMargin: Style.space(7)
      x: Style.space(6)
      width: parent.width - x * 2
      horizontalAlignment: Text.AlignHCenter
      font.pixelSize: Style.font.body
      text: tile.title
    }
    // A dot for each open window. Hollow dots mean every window is minimized.
    Row {
      anchors.horizontalCenter: parent.horizontalCenter
      anchors.top: caption.bottom
      anchors.topMargin: Style.space(5)
      spacing: Style.space(4)
      Repeater {
        model: tile.windows
        Rectangle {
          readonly property bool minimized: tile.spaces === "–"
          width: Style.space(5)
          height: width
          radius: width / 2
          color: minimized ? "transparent" : Util.alpha(tile.board.ink.text, 0.6)
          border.width: minimized ? 1 : 0
          border.color: Util.alpha(tile.board.ink.text, 0.6)
        }
      }
    }
    Rectangle {
      x: Style.space(8)
      y: Style.space(8)
      width: Math.max(height, keycap.implicitWidth + Style.space(8))
      height: keycap.implicitHeight + Style.space(4)
      radius: Style.cornerRadius
      color: tile.board.raised
      border.width: 1
      border.color: Util.alpha(tile.board.ink.text, 0.3)
      opacity: tile.number && tile.board.ctrlHeld ? 1 : 0
      scale: 0.9 + 0.1 * opacity
      visible: opacity > 0
      Behavior on opacity { NumberAnimation { duration: Style.duration(90); easing.type: Easing.OutCubic } }
      Label {
        id: keycap
        anchors.centerIn: parent
        text: tile.number
        font.pixelSize: Style.font.bodySmall
      }
    }
  }
  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    preventStealing: tile.draggable
    cursorShape: moving ? Qt.ClosedHandCursor : Qt.PointingHandCursor
    property point start
    property bool moving: false
    property bool dragged: false
    onContainsMouseChanged: {
      if (containsMouse) tile.board.hovered = tile
      else if (tile.board.hovered === tile) tile.board.hovered = null
    }
    onPressed: event => {
      settle.stop()
      start = Qt.point(event.x, event.y)
      dragged = false
    }
    onPositionChanged: event => {
      if (!tile.draggable || !(pressedButtons & Qt.LeftButton)) return
      if (!moving && Math.hypot(event.x - start.x, event.y - start.y) < Qt.styleHints.startDragDistance) return
      moving = dragged = true
      face.x = event.x - start.x
      face.y = event.y - start.y
      tile.dragMoved(Qt.point(event.x, event.y))
    }
    onCanceled: finish(false)
    onReleased: if (moving) finish(true)
    function finish(drop) {
      moving = false
      if (drop) tile.dropped()
      else tile.dragCanceled()
      settle.restart()
    }
    onClicked: event => {
      if (dragged) return
      if (event.button === Qt.RightButton) tile.board.openActions(tile.entry, mapToItem(tile.board, event.x, event.y))
      else tile.board.activate(tile.row, event.modifiers & Qt.ShiftModifier)
    }
  }
}
