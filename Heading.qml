import QtQuick
import qs.Commons

Label {
  height: visible ? Style.space(28) : 0
  verticalAlignment: Text.AlignVCenter
  horizontalAlignment: Text.AlignLeft
  leftPadding: Style.space(12)
  font.pixelSize: Style.font.bodySmall
  font.bold: true
  quiet: true
}
