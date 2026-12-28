import QtQuick
import qs.Commons
import qs.Commons as Commons

Rectangle {
  id: action
  required property string label
  property string glyph: ""
  property bool filled: false
  property bool selected: false
  // compact shows only the glyph; leading aligns the content like a list row.
  property bool compact: false
  property bool leading: false
  // Glyph motion while hovered: degrees to turn, or pixels to lean.
  property real turn: 0
  property real lean: 0
  readonly property bool active: activeFocus || hit.containsMouse
  readonly property var ink: Commons.Color.menu
  signal triggered()
  opacity: enabled ? 1 : 0.45
  implicitWidth: compact ? implicitHeight : caption.implicitWidth + Style.space(glyph ? 50 : 24)
  implicitHeight: Style.space(36)
  radius: Style.cornerRadius
  activeFocusOnTab: true
  Accessible.role: Accessible.Button
  Accessible.name: label
  Accessible.onPressAction: triggered()
  color: selected ? Util.alpha(Commons.Color.accent, active ? 0.24 : 0.16)
    : Util.alpha(ink.text, hit.pressed ? 0.18 : active ? 0.1 : filled ? 0.055 : 0)
  border.width: activeFocus ? 1 : 0
  border.color: Commons.Color.accent
  Behavior on color { ColorAnimation { duration: Style.duration(100); easing.type: Easing.OutCubic } }
  Keys.onReturnPressed: event => { if (!event.isAutoRepeat) triggered() }
  Keys.onEnterPressed: event => { if (!event.isAutoRepeat) triggered() }
  Keys.onSpacePressed: event => { if (!event.isAutoRepeat) triggered() }
  Row {
    x: !action.leading ? (parent.width - width) / 2
      : Commons.I18n.rightToLeft ? parent.width - width - Style.space(12) : Style.space(12)
    anchors.verticalCenter: parent.verticalCenter
    spacing: Style.space(8)
    scale: hit.pressed ? 0.95 : 1
    Behavior on scale { NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }
    Label {
      visible: !!action.glyph
      text: action.glyph
      font.family: Style.font.family
      font.pixelSize: Style.font.heading
      color: action.ink.text
      anchors.verticalCenter: parent.verticalCenter
      rotation: action.active ? action.turn : 0
      transform: Translate {
        x: action.active ? action.lean : 0
        Behavior on x { NumberAnimation { duration: Style.duration(160); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }
      }
      Behavior on rotation { NumberAnimation { duration: Style.duration(260); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }
    }
    Label {
      id: caption
      visible: !action.compact
      text: action.label
      width: Math.min(implicitWidth, Math.max(0, action.width - Style.space(action.glyph ? 34 : 12)))
      anchors.verticalCenter: parent.verticalCenter
    }
  }
  MouseArea {
    id: hit
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: action.triggered()
  }
}
