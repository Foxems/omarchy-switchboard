import QtQuick
import QtQuick.Layouts
import qs.Commons

// The views, with one accent mark that travels between them.
Item {
  id: strip
  required property var board
  // Set while a tab is being opened. Typing a prefix just moves the mark.
  property bool sliding: false
  readonly property Item target: tabs.count ? tabs.itemAt(board.sections.indexOf(board.section)) : null
  implicitHeight: Style.space(34)

  RowLayout {
    id: line
    anchors.fill: parent
    spacing: Style.space(4)
    Repeater {
      id: tabs
      model: strip.board.sections
      Tab {
        required property string modelData
        Layout.fillWidth: true
        Layout.maximumWidth: implicitWidth
        Layout.fillHeight: true
        label: strip.board.strings.t(modelData)
        glyph: ({ pins: "\u{F0403}", all: "\u{F003B}", windows: "\u{F05B2}", actions: "\u{F0241}", places: "\u{F024B}" })[modelData]
        current: strip.board.section === modelData
        onTriggered: strip.board.openSection(modelData)
      }
    }
    Label {
      Layout.fillWidth: true
      Layout.minimumWidth: 0
      horizontalAlignment: Text.AlignRight
      quiet: true
      font.pixelSize: Style.font.bodySmall
      text: strip.board.context ? strip.board.strings.t(strip.board.context) : ""
    }
  }
  Marker {
    flat: true
    visible: !!strip.target
    x: strip.target ? strip.target.x + (strip.target.width - width) / 2 : 0
    y: strip.height - height
    Behavior on x {
      enabled: strip.sliding
      NumberAnimation { duration: Style.duration(200); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
    }
  }
}
