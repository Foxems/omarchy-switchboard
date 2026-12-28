import QtQuick
import QtQuick.Layouts
import qs.Commons

// Key hints, or a notice with its undo, beside the three board-wide buttons.
RowLayout {
  id: footer
  required property var board
  readonly property var strings: board.strings
  readonly property string notice: board.problem || (board.undo ? strings.t("unpinned").arg(board.undo.title) : "")
  spacing: Style.space(4)
  onNoticeChanged: if (notice) arrive.play(0, Style.space(8))

  HintBar {
    Layout.fillWidth: true
    visible: !footer.notice
    // Icon buttons name themselves here while hovered or focused.
    text: helpButton.active ? "F1 " + footer.strings.t("examples")
      : preferencesButton.active ? "Ctrl+, " + footer.strings.t("preferences")
      : powerButton.active ? footer.strings.t("power")
      : footer.board.tileHint || footer.strings.t(footer.board.hint)
  }
  RowLayout {
    id: message
    Layout.fillWidth: true
    visible: !!footer.notice
    transform: arrive.shift
    Arrive { id: arrive; view: message }
    Label {
      Layout.fillWidth: true
      font.pixelSize: Style.font.bodySmall
      text: footer.notice
    }
    Action {
      visible: !!footer.board.undo && !footer.board.problem
      label: footer.strings.t("undo") + "  Ctrl+Z"
      glyph: "\u{F054C}"
      filled: true
      activeFocusOnTab: false
      onTriggered: footer.board.undoUnpin()
    }
  }
  Action {
    id: helpButton
    label: footer.strings.t("examples")
    glyph: "\uF128"
    compact: true
    onTriggered: footer.board.filterBy("?")
  }
  Action {
    id: preferencesButton
    label: footer.strings.t("preferences")
    glyph: "\u{F0493}"
    turn: 60
    compact: true
    visible: !!footer.board.options
    onTriggered: footer.board.configuring = true
  }
  Action {
    id: powerButton
    label: footer.strings.t("power")
    glyph: "\uF011"
    compact: true
    selected: footer.board.menuPage === "power"
    onTriggered: footer.board.showPage("power", mapToItem(footer.board, width, -Style.space(6)), true)
  }
}
