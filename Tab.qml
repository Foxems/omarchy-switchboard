import QtQuick
import qs.Commons
import qs.Commons as Commons

Item {
  id: tab
  required property string label
  property string shortcut: ""
  property bool current: false
  readonly property var ink: Commons.Color.menu
  signal triggered()
  implicitWidth: caption.implicitWidth + (shortcut ? key.implicitWidth + Style.space(6) : 0) + Style.space(20)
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
    anchors.bottomMargin: Style.space(4)
    radius: Style.cornerRadius
    color: hit.containsMouse || tab.activeFocus ? Util.alpha(tab.ink.text, 0.06) : "transparent"
    border.width: tab.activeFocus ? 1 : 0
    border.color: tab.ink.border
  }
  Row {
    anchors.centerIn: parent
    anchors.verticalCenterOffset: -Style.space(2)
    spacing: Style.space(6)
    Label {
      id: caption
      text: tab.label
      opacity: tab.current || hit.containsMouse || tab.activeFocus ? 1 : 0.7
      width: Math.min(implicitWidth, Math.max(0, tab.width - Style.space(12) - (key.visible ? key.width + Style.space(6) : 0)))
    }
    Label {
      id: key
      visible: !!tab.shortcut
      text: tab.shortcut
      opacity: 0.5
    }
  }
  Rectangle {
    visible: tab.current
    anchors.bottom: parent.bottom
    width: parent.width
    height: Math.max(2, Style.space(2))
    color: tab.ink.border
  }
  MouseArea {
    id: hit
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: tab.triggered()
  }
}
