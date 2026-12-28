import QtQuick
import qs.Commons
import qs.Commons as Commons

Item {
  id: tab
  required property string label
  property string glyph: ""
  property bool current: false
  readonly property bool hot: hit.containsMouse || activeFocus
  readonly property var ink: Commons.Color.menu
  signal triggered()
  implicitWidth: caption.implicitWidth + (glyph ? symbol.implicitWidth + Style.space(7) : 0) + Style.space(20)
  activeFocusOnTab: true
  Accessible.role: Accessible.PageTab
  Accessible.name: label
  Accessible.selected: current
  Accessible.onPressAction: triggered()
  Keys.onReturnPressed: event => { if (!event.isAutoRepeat) triggered() }
  Keys.onEnterPressed: event => { if (!event.isAutoRepeat) triggered() }
  Keys.onSpacePressed: event => { if (!event.isAutoRepeat) triggered() }
  Rectangle {
    anchors.fill: parent
    radius: Style.cornerRadius
    color: Util.alpha(tab.ink.text, hit.pressed ? 0.14 : tab.current ? 0.09 : tab.hot ? 0.06 : 0)
    border.width: tab.activeFocus ? 1 : 0
    border.color: Commons.Color.accent
    Behavior on color { ColorAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }
  }
  Row {
    anchors.centerIn: parent
    spacing: Style.space(7)
    opacity: tab.current || tab.hot ? 1 : caption.quietOpacity
    Label {
      id: symbol
      visible: !!tab.glyph
      anchors.verticalCenter: parent.verticalCenter
      text: tab.glyph
      font.family: Style.font.family
      color: tab.current ? Commons.Color.accent : tab.ink.text
      scale: hit.pressed ? 0.86 : 1
      Behavior on scale { NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }
    }
    Label {
      id: caption
      anchors.verticalCenter: parent.verticalCenter
      text: tab.label
      font.pixelSize: Style.font.body
      width: Math.min(implicitWidth, Math.max(0, tab.width - Style.space(12) - (symbol.visible ? symbol.width + Style.space(7) : 0)))
    }
  }
  MouseArea {
    id: hit
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: tab.triggered()
  }
}
