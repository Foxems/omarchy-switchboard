import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons

// A calculator or currency result, ready to copy.
ColumnLayout {
  id: page
  required property var board
  readonly property var answer: board.answer
  readonly property var pair: board.pair
  readonly property var exchange: board.exchange
  readonly property var strings: board.strings
  readonly property var ink: Commons.Color.menu
  spacing: Style.space(6)

  Rectangle {
    Layout.fillWidth: true
    implicitHeight: Style.space(76)
    radius: Style.cornerRadius
    color: page.answer ? Util.alpha(Commons.Color.accent, hit.pressed ? 0.24 : hit.containsMouse ? 0.18 : 0.13)
      : page.board.hoverFill
    border.width: page.answer ? 1 : 0
    border.color: Commons.Color.accent
    Accessible.role: page.answer ? Accessible.Button : Accessible.StaticText
    Accessible.name: result.text
    Accessible.onPressAction: page.board.copyAnswer()
    Behavior on color { ColorAnimation { duration: Style.duration(100); easing.type: Easing.OutCubic } }
    RowLayout {
      anchors.fill: parent
      anchors.leftMargin: Style.space(16)
      anchors.rightMargin: Style.space(16)
      spacing: Style.space(14)
      Rectangle {
        visible: !!page.answer?.swatch
        implicitWidth: Style.space(44)
        implicitHeight: Style.space(44)
        radius: Style.cornerRadius
        color: page.answer?.swatch || "transparent"
        border.width: 1
        border.color: Util.alpha(page.ink.text, 0.35)
      }
      Label {
        id: result
        Layout.fillWidth: true
        text: page.board.answerText()
        fontSizeMode: Text.HorizontalFit
        minimumPixelSize: Style.font.body
        font.pixelSize: page.answer ? Style.font.display : Style.font.title
      }
      Label {
        visible: !!page.answer
        text: "\uF0C5"
        opacity: hit.containsMouse ? 1 : 0.7
        scale: hit.pressed ? 0.86 : 1
        font.family: Style.font.family
        font.pixelSize: Style.font.heading
        Behavior on scale { NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }
      }
    }
    MouseArea {
      id: hit
      anchors.fill: parent
      enabled: !!page.answer
      hoverEnabled: true
      cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
      onClicked: page.board.copyAnswer()
    }
  }
  Repeater {
    model: page.answer?.alternatives || []
    Action {
      required property string modelData
      Layout.fillWidth: true
      leading: true
      label: modelData
      glyph: "\uF0C5"
      onTriggered: page.board.run(["wl-copy", "--", modelData])
    }
  }
  Label {
    Layout.fillWidth: true
    Layout.topMargin: Style.space(4)
    visible: !!page.pair && !!page.answer
    quiet: true
    font.pixelSize: Style.font.bodySmall
    text: !visible ? "" : page.pair.terms ? page.strings.t("rateTotal").arg(page.exchange.table.date)
      : page.strings.t("rateLine").arg(page.pair.from).arg(Commons.I18n.formatNumber(page.answer.rate))
        .arg(page.pair.to).arg(page.exchange.table.date)
  }
  Label {
    Layout.fillWidth: true
    visible: !!page.pair && (!!page.exchange?.errorKey || page.board.oldRates)
    text: visible ? page.strings.t(page.exchange?.errorKey || "oldRates") : ""
    wrapMode: Text.Wrap
  }
  RowLayout {
    Layout.topMargin: Style.space(4)
    visible: !!page.pair
    Action {
      enabled: !!page.exchange && !page.exchange.busy
      label: page.strings.t(page.exchange?.busy ? "fetching" : "refreshRates")
      filled: true
      onTriggered: page.exchange.refresh()
    }
    Action {
      visible: !!page.pair && !page.pair.terms
      label: page.strings.t("reverse")
      filled: true
      onTriggered: page.board.filterBy(page.pair.amount + " " + page.pair.to + " to " + page.pair.from)
    }
  }
}
