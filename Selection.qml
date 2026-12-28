import QtQuick
import qs.Commons
import qs.Commons as Commons

// The keyboard selection: outlined around a tile, a marked bar along a row.
Item {
  id: selection
  property bool row: false
  property int inset: 0
  property int headroom: 0
  Rectangle {
    anchors.fill: parent
    anchors.margins: selection.inset
    anchors.topMargin: selection.inset + selection.headroom
    radius: Style.cornerRadius
    color: Util.alpha(Commons.Color.accent, 0.13)
    border.width: selection.row ? 0 : 1
    border.color: Commons.Color.accent
    Marker {
      visible: selection.row
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
    }
  }
}
