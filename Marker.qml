import QtQuick
import qs.Commons
import qs.Commons as Commons

// The short accent line that says "you are here", under tabs and beside rows.
Rectangle {
  property bool flat: false
  width: flat ? Style.space(24) : Style.space(3)
  height: flat ? Style.space(2) : Style.space(18)
  radius: Math.min(width, height) / 2
  color: Commons.Color.accent
}
