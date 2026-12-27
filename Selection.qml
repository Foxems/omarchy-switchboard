import QtQuick
import qs.Commons
import qs.Commons as Commons

// The keyboard selection. It is the only accent outline on the board.
Item {
  id: selection
  property int inset: 0
  property int headroom: 0
  Rectangle {
    anchors.fill: parent
    anchors.margins: selection.inset
    anchors.topMargin: selection.inset + selection.headroom
    radius: Style.cornerRadius
    color: Util.alpha(Commons.Color.menu.text, 0.08)
    border.width: Math.max(1, Style.space(1))
    border.color: Commons.Color.accent
  }
}
