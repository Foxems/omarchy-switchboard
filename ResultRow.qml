import QtQuick
import qs.Commons
import qs.Commons as Commons

// One line in search results, Windows, Actions, Places and examples.
Item {
  id: line
  required property var board
  required property var row
  readonly property var entry: row.entry || row.app
  readonly property string title: row.title || (entry && board.library ? board.library.entryName(entry) : "")
  readonly property bool symbol: !entry || !!entry.target
  property string heading: ""
  readonly property int headroom: heading ? Style.space(28) : 0
  height: Style.space(44) + headroom
  Accessible.role: Accessible.ListItem
  Accessible.name: title
  Accessible.onPressAction: board.activate(row, false)

  Heading {
    visible: !!line.heading
    width: parent.width
    text: line.heading
  }
  Item {
    id: content
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    height: Style.space(44)
    Rectangle {
      anchors.fill: parent
      radius: Style.cornerRadius
      color: line.board.hoverFill
      opacity: mouse.containsMouse ? 1 : 0
      visible: opacity > 0
      Behavior on opacity { NumberAnimation { duration: Style.duration(100); easing.type: Easing.OutCubic } }
    }
    Item {
      id: icon
      anchors.left: parent.left
      anchors.leftMargin: Style.space(12)
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(28)
      height: width
      scale: mouse.pressed ? 0.88 : 1
      Behavior on scale { NumberAnimation { duration: Style.duration(140); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }
      Image {
        anchors.fill: parent
        visible: !line.symbol
        sourceSize: Qt.size(width * 2, height * 2)
        fillMode: Image.PreserveAspectFit
        source: line.board.library && !line.symbol ? line.board.library.iconSource(line.entry.icon) : ""
      }
      Label {
        visible: line.symbol
        anchors.centerIn: parent
        font.family: Style.font.family
        font.pixelSize: Style.font.heading
        text: line.row.glyph || ""
      }
    }
    Label {
      anchors.left: icon.right
      anchors.leftMargin: Style.space(12)
      anchors.right: detail.left
      anchors.rightMargin: Style.space(12)
      anchors.verticalCenter: parent.verticalCenter
      horizontalAlignment: Text.AlignLeft
      text: line.title
    }
    Label {
      id: detail
      anchors.right: parent.right
      anchors.rightMargin: Style.space(12)
      anchors.verticalCenter: parent.verticalCenter
      width: Math.min(implicitWidth, line.width * 0.45)
      font.pixelSize: Style.font.bodySmall
      quiet: true
      text: line.board.detailFor(line.row)
    }
    MouseArea {
      id: mouse
      anchors.fill: parent
      hoverEnabled: true
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      cursorShape: Qt.PointingHandCursor
      onClicked: event => {
        if (event.button === Qt.LeftButton) line.board.activate(line.row, event.modifiers & Qt.ShiftModifier)
        else if (line.entry) line.board.openActions(line.entry, mapToItem(line.board, event.x, event.y))
      }
    }
  }
}
