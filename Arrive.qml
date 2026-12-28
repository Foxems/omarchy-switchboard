import QtQuick
import qs.Commons
import qs.Commons as Commons

// The one entrance every view shares: it fades in over its last few pixels of
// travel. Only opacity and a translation change, so no frame lays anything out.
// Use it as `transform: arrive.shift` and `arrive.play(x, y)`.
ParallelAnimation {
  id: arrive
  required property Item view
  // Views that replace one another start partly visible, so nothing blinks.
  property real faintest: 0
  readonly property Translate shift: Translate {}
  property real fromX: 0
  property real fromY: 0

  // A positive x comes from the reading direction's far side.
  function play(x, y) {
    fromX = Commons.I18n.rightToLeft ? -x : x
    fromY = y
    restart()
  }

  NumberAnimation { target: arrive.view; property: "opacity"; from: arrive.faintest; to: 1; duration: Style.duration(140); easing.type: Easing.OutCubic }
  NumberAnimation { target: arrive.shift; property: "x"; from: arrive.fromX; to: 0; duration: Style.duration(200); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
  NumberAnimation { target: arrive.shift; property: "y"; from: arrive.fromY; to: 0; duration: Style.duration(200); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
}
