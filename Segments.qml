import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons

// One choice out of a few, in a single frame.
Rectangle {
  id: strip
  property var labels: []
  property int current: -1
  readonly property var ink: Commons.Color.menu
  // The mark slides to a choice that was picked here and is simply there otherwise.
  property bool sliding: false
  readonly property Item target: cells.count > current ? cells.itemAt(current) : null
  signal picked(int index)

  function choose(index) {
    if (index === current) return
    sliding = true
    picked(index)
    sliding = false
  }

  implicitWidth: line.implicitWidth + 2
  implicitHeight: Style.space(30)
  radius: Style.cornerRadius
  color: "transparent"
  border.width: 1
  border.color: Util.alpha(ink.text, 0.18)

  Rectangle {
    visible: !!strip.target
    x: line.x + (strip.target?.x ?? 0)
    y: line.y
    width: strip.target?.width ?? 0
    height: line.height
    radius: Math.max(0, Style.cornerRadius - 1)
    color: Util.alpha(Commons.Color.accent, 0.16)
    Behavior on x {
      enabled: strip.sliding
      NumberAnimation { duration: Style.duration(180); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
    }
    Marker {
      flat: true
      anchors.bottom: parent.bottom
      anchors.horizontalCenter: parent.horizontalCenter
      width: Math.min(parent.width * 0.5, Style.space(24))
    }
  }
  RowLayout {
    id: line
    anchors.fill: parent
    anchors.margins: 1
    spacing: 0
    Repeater {
      id: cells
      model: strip.labels.length
      Rectangle {
        id: cell
        required property int index
        readonly property bool selected: index === strip.current
        Layout.fillWidth: true
        Layout.fillHeight: true
        implicitWidth: Math.max(Style.space(38), caption.implicitWidth + Style.space(20))
        radius: Math.max(0, Style.cornerRadius - 1)
        color: Util.alpha(strip.ink.text, hit.containsMouse && !selected ? 0.07 : 0)
        border.width: activeFocus ? 1 : 0
        border.color: Commons.Color.accent
        activeFocusOnTab: true
        Accessible.role: Accessible.RadioButton
        Accessible.name: caption.text
        Accessible.checked: selected
        Accessible.onPressAction: strip.choose(index)
        Keys.onReturnPressed: strip.choose(index)
        Keys.onEnterPressed: strip.choose(index)
        Keys.onSpacePressed: strip.choose(index)
        Behavior on color { ColorAnimation { duration: Style.duration(100); easing.type: Easing.OutCubic } }
        Label {
          id: caption
          anchors.centerIn: parent
          text: strip.labels[cell.index] ?? ""
          font.pixelSize: Style.font.body
          quiet: !cell.selected && !hit.containsMouse
        }
        MouseArea {
          id: hit
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: strip.choose(cell.index)
        }
      }
    }
  }
}
