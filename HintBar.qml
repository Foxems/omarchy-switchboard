import QtQuick
import qs.Commons
import qs.Commons as Commons

// Draws "Enter open  ·  Esc back" with its keys as keycaps. Hints that do not
// fit are left out whole.
Item {
  id: bar
  property string text: ""
  implicitHeight: Style.space(20)
  Accessible.role: Accessible.StaticText
  Accessible.name: text
  Row {
    id: hints
    height: parent.height
    spacing: Style.space(14)
    Repeater {
      model: bar.text ? bar.text.split("  ·  ") : []
      Row {
        id: hint
        required property string modelData
        readonly property var parts: /^((?:Ctrl|Shift|Enter|Esc|F1)(?:\+[^\s]+)?)(?:\s+(.*))?$/.exec(modelData)
        height: hints.height
        spacing: Style.space(6)
        opacity: x + width <= bar.width ? 1 : 0
        Rectangle {
          visible: !!hint.parts
          anchors.verticalCenter: parent.verticalCenter
          width: cap.implicitWidth + Style.space(10)
          height: Style.space(18)
          radius: Style.cornerRadius
          color: Util.alpha(Commons.Color.menu.text, 0.08)
          Label {
            id: cap
            anchors.centerIn: parent
            text: hint.parts ? hint.parts[1] : ""
            font.pixelSize: Style.font.caption
            opacity: 0.9
          }
        }
        Label {
          anchors.verticalCenter: parent.verticalCenter
          text: hint.parts ? hint.parts[2] || "" : hint.modelData
          width: Math.min(implicitWidth, bar.width)
          font.pixelSize: Style.font.bodySmall
          quiet: true
        }
      }
    }
  }
}
