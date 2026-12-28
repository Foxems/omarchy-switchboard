import QtQuick
import QtQuick.Effects
import qs.Commons
import qs.Commons as Commons
import "Contrast.js" as Contrast

// A small menu beside whatever opened it. The board supplies the rows for each
// page: { label, glyph, hint, danger, gap, checked, more, run }.
FocusScope {
  id: flyout
  property bool opened: false
  property string title: ""
  property string note: ""
  property var rows: []
  property bool editing: false
  property alias input: input
  property point at
  // Menus opened from the footer grow upwards.
  property bool above: false
  property color fill
  property int cursor: -1
  // Some themes have a red too close to their background to read as text.
  readonly property color warning: Qt.tint(Commons.Color.urgent, Util.alpha(ink.text, Contrast.share(Commons.Color.urgent, ink.text, fill)))
  readonly property var ink: Commons.Color.menu
  signal dismissed()
  signal back()
  signal accepted(string text)

  visible: opened
  function select(index) { cursor = index }
  function step(by) {
    if (!rows.length) return
    cursor = cursor < 0 ? (by > 0 ? 0 : rows.length - 1) : (cursor + by + rows.length) % rows.length
    const item = list.itemAt(cursor)
    if (!item) return
    if (item.y < scroll.contentY) scroll.contentY = item.y
    else if (item.y + item.height > scroll.contentY + scroll.height) scroll.contentY = item.y + item.height - scroll.height
  }
  function begin() {
    if (editing) {
      input.forceActiveFocus()
      input.selectAll()
    } else keys.forceActiveFocus()
  }
  // Call before changing the page. The panel grows or shrinks to fit the new one.
  // Deeper pages come from the far side, and earlier ones return from the near one.
  function turn(direction) { if (opened) pageArrive.play(direction * Style.space(16), 0) }
  onOpenedChanged: if (opened) appear.play(0, Style.space(above ? 8 : -8))
  Arrive { id: appear; view: sheet }
  Arrive { id: pageArrive; view: body; faintest: 0.3 }

  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.AllButtons
    onClicked: flyout.dismissed()
    onWheel: event => event.accepted = true
  }
  // The panel and its shadow move as one.
  Item {
    id: sheet
    anchors.fill: parent
    transform: appear.shift
    RectangularShadow {
      anchors.fill: panel
      radius: panel.radius
      blur: Style.space(24)
      offset.y: Style.space(6)
      color: Qt.rgba(0, 0, 0, 0.45)
    }
    Rectangle {
      id: panel
      readonly property int room: Style.space(8)
      width: Math.min(flyout.width - room * 2, Style.space(296))
      height: Math.min(flyout.height - room * 2, body.implicitHeight + Style.space(12))
      x: Math.max(room, Math.min(flyout.width - width - room, Commons.I18n.rightToLeft ? flyout.at.x - width : flyout.at.x))
      y: Math.max(room, Math.min(flyout.height - height - room, flyout.above ? flyout.at.y - height : flyout.at.y))
      radius: Style.cornerRadius
      color: flyout.fill
      border.width: 1
      border.color: Util.alpha(flyout.ink.text, 0.2)
      clip: resizing.running
      Behavior on height {
        enabled: pageArrive.running
        NumberAnimation { id: resizing; duration: Style.duration(180); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
      }
      MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
      Item {
        id: keys
        Keys.onPressed: event => {
          const key = Util.readingKey(event)
          const row = flyout.rows[flyout.cursor]
          if (key === Qt.Key_Down || key === Qt.Key_Tab) flyout.step(1)
          else if (key === Qt.Key_Up || key === Qt.Key_Backtab) flyout.step(-1)
          else if (key === Qt.Key_Left) flyout.back()
          else if (key === Qt.Key_Right) { if (row?.more) row.run() }
          else if (key === Qt.Key_Return || key === Qt.Key_Enter || key === Qt.Key_Space) {
            if (row && !event.isAutoRepeat) row.run()
          } else return
          event.accepted = true
        }
      }
      Column {
        id: body
        x: Style.space(6)
        y: Style.space(6)
        width: parent.width - x * 2
        transform: pageArrive.shift
        Label {
          visible: !!flyout.title
          width: parent.width
          leftPadding: Style.space(10)
          rightPadding: Style.space(10)
          topPadding: Style.space(6)
          bottomPadding: note.visible ? 0 : Style.space(6)
          horizontalAlignment: Text.AlignLeft
          font.bold: true
          font.pixelSize: Style.font.body
          text: flyout.title
        }
        Label {
          id: note
          visible: !!flyout.note
          width: parent.width
          leftPadding: Style.space(10)
          rightPadding: Style.space(10)
          topPadding: Style.space(3)
          bottomPadding: Style.space(8)
          horizontalAlignment: Text.AlignLeft
          font.pixelSize: Style.font.bodySmall
          quiet: true
          backdrop: flyout.fill
          wrapMode: Text.WrapAtWordBoundaryOrAnywhere
          maximumLineCount: 3
          text: flyout.note
        }
        Rectangle {
          visible: flyout.editing
          width: parent.width
          height: Style.space(36)
          radius: Style.cornerRadius
          color: Util.alpha(flyout.ink.text, 0.06)
          border.width: 1
          border.color: Commons.Color.accent
          TextInput {
            id: input
            anchors.fill: parent
            anchors.leftMargin: Style.space(10)
            anchors.rightMargin: Style.space(10)
            verticalAlignment: TextInput.AlignVCenter
            color: flyout.ink.text
            selectionColor: flyout.ink.selectedBackground
            selectedTextColor: flyout.ink.selectedText
            font.family: Style.font.menuFamily
            font.pixelSize: Style.font.body
            clip: true
            selectByMouse: true
            maximumLength: 64
            Accessible.name: flyout.title
            onAccepted: flyout.accepted(text)
          }
        }
        Flickable {
          id: scroll
          width: parent.width
          height: Math.min(contentHeight, flyout.height - Style.space(28) - y)
          contentHeight: rowsColumn.implicitHeight
          boundsBehavior: Flickable.StopAtBounds
          clip: contentHeight > height
          Column {
            id: rowsColumn
            width: parent.width
            Repeater {
              id: list
              model: flyout.opened ? flyout.rows : []
              Item {
                id: option
                required property var modelData
                required property int index
                readonly property color tone: modelData.danger ? flyout.warning : flyout.ink.text
                width: rowsColumn.width
                height: Style.space(34) + (modelData.gap ? Style.space(9) : 0)
                Accessible.role: Accessible.MenuItem
                Accessible.name: modelData.label
                Accessible.onPressAction: modelData.run()
                Rectangle {
                  visible: !!option.modelData.gap
                  y: Style.space(4)
                  width: parent.width
                  height: 1
                  color: Util.alpha(flyout.ink.text, 0.14)
                }
                Rectangle {
                  anchors.left: parent.left
                  anchors.right: parent.right
                  anchors.bottom: parent.bottom
                  height: Style.space(34)
                  radius: Style.cornerRadius
                  color: Util.alpha(option.tone, flyout.cursor !== option.index ? 0 : hit.pressed ? 0.2 : 0.12)
                  Behavior on color { ColorAnimation { duration: Style.duration(80); easing.type: Easing.OutCubic } }
                  Label {
                    id: glyph
                    anchors.left: parent.left
                    anchors.leftMargin: Style.space(10)
                    anchors.verticalCenter: parent.verticalCenter
                    width: Style.space(20)
                    horizontalAlignment: Text.AlignHCenter
                    font.family: Style.font.family
                    font.pixelSize: Style.font.subtitle
                    color: option.tone
                    opacity: 0.85
                    text: option.modelData.glyph || ""
                  }
                  Label {
                    anchors.left: glyph.right
                    anchors.leftMargin: Style.space(10)
                    anchors.right: hint.left
                    anchors.rightMargin: Style.space(6)
                    anchors.verticalCenter: parent.verticalCenter
                    horizontalAlignment: Text.AlignLeft
                    font.pixelSize: Style.font.body
                    color: option.tone
                    text: option.modelData.label
                  }
                  Label {
                    id: hint
                    anchors.right: parent.right
                    anchors.rightMargin: Style.space(10)
                    anchors.verticalCenter: parent.verticalCenter
                    font.pixelSize: Style.font.bodySmall
                    quiet: true
                    backdrop: flyout.fill
                    text: option.modelData.more ? (Commons.I18n.rightToLeft ? "‹" : "›")
                      : option.modelData.checked ? "✓" : option.modelData.hint || ""
                  }
                  MouseArea {
                    id: hit
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPositionChanged: flyout.cursor = option.index
                    onEntered: flyout.cursor = option.index
                    onClicked: option.modelData.run()
                  }
                }
              }
            }
          }
        }
      }
    }
  }
}
