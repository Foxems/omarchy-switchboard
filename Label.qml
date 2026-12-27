import QtQuick
import qs.Commons as Commons
import "Contrast.js" as Contrast

Text {
  // Secondary text, dimmed as far as the theme's contrast allows.
  property bool quiet: false
  property color backdrop: Commons.Color.menu.background
  readonly property real quietOpacity: Contrast.quiet(Commons.Color.menu.text, backdrop)
  opacity: quiet ? quietOpacity : 1
  textFormat: Text.PlainText
  font.family: Commons.Style.font.menuFamily
  font.pixelSize: Commons.Style.font.subtitle
  color: Commons.Color.menu.text
  elide: Text.ElideRight
}
