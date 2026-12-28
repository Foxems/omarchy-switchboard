import QtQuick
import qs.Commons
import qs.Commons as Commons

// Shows how far a view has scrolled, a little stronger while it moves.
Rectangle {
  required property Flickable of
  visible: of.contentHeight > of.height + 1
  width: Math.max(2, Style.space(3))
  radius: width / 2
  height: of.visibleArea.heightRatio * of.height
  y: of.visibleArea.yPosition * of.height
  color: Util.alpha(Commons.Color.menu.text, of.moving ? 0.5 : 0.22)
  Behavior on color { ColorAnimation { duration: Style.duration(140); easing.type: Easing.OutCubic } }
}
