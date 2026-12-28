import QtQuick
import qs.Commons
import qs.Commons as Commons

// A quiet caption with a rule that runs to the end of its row.
Item {
  id: heading
  property string text: ""
  property bool hot: false
  // The caption alone, for headings that can be clicked.
  readonly property real reach: caption.width + Style.space(10)
  implicitHeight: Style.space(28)
  Label {
    id: caption
    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    width: Math.min(implicitWidth, heading.width - Style.space(40))
    text: heading.text
    quiet: !heading.hot
    font.pixelSize: Style.font.bodySmall
    font.capitalization: Font.AllUppercase
    font.letterSpacing: Style.space(1)
  }
  Rectangle {
    anchors.left: caption.right
    anchors.leftMargin: Style.space(10)
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    height: 1
    color: Util.alpha(Commons.Color.menu.text, 0.12)
  }
}
