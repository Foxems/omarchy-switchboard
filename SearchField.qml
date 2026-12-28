import QtQuick
import qs.Commons
import qs.Commons as Commons

// The search input and every shortcut that works while typing in it.
Rectangle {
  id: field
  required property var board
  property alias input: input
  readonly property var ink: Commons.Color.menu
  implicitHeight: Style.space(46)
  radius: Style.cornerRadius
  color: Util.alpha(ink.text, 0.05)
  border.width: 1
  border.color: Util.alpha(ink.text, 0.12)

  // Number keys by position too, since the Czech top row types letters.
  function digit(event) {
    if (event.key >= Qt.Key_1 && event.key <= Qt.Key_9) return event.key - Qt.Key_0
    const code = event.nativeScanCode - 9
    return code >= 1 && code <= 9 ? code : 0
  }

  // Underlined while it takes typing. Menus hand the keyboard back, so they keep it.
  Rectangle {
    anchors.bottom: parent.bottom
    anchors.horizontalCenter: parent.horizontalCenter
    width: input.activeFocus || field.board.menuPage ? parent.width : 0
    height: Style.space(2)
    color: Commons.Color.accent
    Behavior on width { NumberAnimation { duration: Style.duration(180); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }
  }
  Label {
    id: lens
    anchors.left: parent.left
    anchors.leftMargin: Style.space(14)
    anchors.verticalCenter: parent.verticalCenter
    width: Style.space(18)
    horizontalAlignment: Text.AlignHCenter
    font.family: Style.font.family
    opacity: 0.8
    text: field.board.pair ? "\uF0EC" : field.board.calculating ? "\uF1EC" : field.board.help ? "\uF128" : "\uF002"
  }
  TextInput {
    id: input
    anchors.left: lens.right
    anchors.right: clearButton.visible ? clearButton.left : parent.right
    anchors.margins: Style.space(12)
    anchors.verticalCenter: parent.verticalCenter
    font.family: Style.font.menuFamily
    font.pixelSize: Style.font.title
    color: field.ink.text
    selectionColor: field.ink.selectedBackground
    selectedTextColor: field.ink.selectedText
    maximumLength: 2048
    selectByMouse: true
    clip: true
    focus: true
    Accessible.name: placeholder.text
    Label {
      id: placeholder
      visible: !input.text && !input.preeditText
      width: parent.width
      text: field.board.strings.t("search")
      quiet: true
      font: input.font
    }
    onAccepted: {
      if (field.board.calculating) field.board.copyAnswer()
      else field.board.activate(field.board.current, false)
    }
    onActiveFocusChanged: if (!activeFocus) field.board.ctrlHeld = false
    Keys.onReleased: event => {
      if (event.key === Qt.Key_Control) field.board.ctrlHeld = false
    }
    Keys.onPressed: event => {
      const board = field.board
      const key = Util.readingKey(event)
      const entry = board.current?.entry || board.current?.app
      const ctrl = event.modifiers & Qt.ControlModifier
      const shift = event.modifiers & Qt.ShiftModifier
      const enter = key === Qt.Key_Return || key === Qt.Key_Enter
      const number = ctrl ? field.digit(event) : 0
      board.ctrlHeld = key === Qt.Key_Control || !!ctrl
      if (number) {
        if (!event.isAutoRepeat) board.activate(board.pins[number - 1 + (shift ? 9 : 0)], false)
      } else if (ctrl && key === Qt.Key_Z && board.undo) {
        board.undoUnpin()
      } else if (ctrl && enter && entry?.target && !entry.web) {
        if (!event.isAutoRepeat) board.places.open(entry, "editor")
      } else if (ctrl && shift && key === Qt.Key_C && entry?.target) {
        board.run(["wl-copy", "--", entry.target])
      } else if (ctrl && key === Qt.Key_Comma) {
        board.configuring = true
      } else if (ctrl && key === Qt.Key_R && board.pair) {
        board.exchange.refresh()
      } else if (shift && enter) {
        board.activate(board.current, true)
      } else if (entry && (key === Qt.Key_Menu || (key === Qt.Key_F10 && shift))) {
        board.openActions(entry)
      } else if (ctrl && key === Qt.Key_P && entry && board.menuPins?.ready) {
        if (!event.isAutoRepeat) board.togglePin(entry)
      } else if (ctrl && !board.browsing && (key === Qt.Key_Left || key === Qt.Key_Right)) {
        board.movePin(board.cursor, board.cursor + (key === Qt.Key_Left ? -1 : 1))
      } else if (key === Qt.Key_Up || key === Qt.Key_Down) {
        board.moveRow(key === Qt.Key_Up ? -1 : 1)
      } else if (!text && (key === Qt.Key_Left || key === Qt.Key_Right)) {
        board.moveCursor(key === Qt.Key_Left ? -1 : 1)
      } else return
      event.accepted = true
    }
  }
  Action {
    id: clearButton
    visible: !!input.text
    anchors.right: parent.right
    anchors.rightMargin: Style.space(5)
    anchors.verticalCenter: parent.verticalCenter
    activeFocusOnTab: false
    compact: true
    label: field.board.strings.t("clear")
    glyph: "\u{F0156}"
    onTriggered: field.board.filterBy("")
  }
}
